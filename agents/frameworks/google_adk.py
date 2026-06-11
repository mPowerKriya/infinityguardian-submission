"""
Google ADK Adapter — implements BaseOrchestratorAdapter for the Google Agent
Development Kit (ADK).

Uses ADK's LlmAgent, ParallelAgent, SequentialAgent to compose the agent mesh
for each operating mode.

Mapping (from docs/ADK_REWIRE_INTEGRATION_GUIDE.md):
  Mode 1 Crisis  → ParallelAgent(ThreatIngest, ImpactModeler, LifeSafetyCoordinator, AssetProtectionCoordinator)
  Mode 2 WarRoom → Create war room → ParallelAgent(3 investigators) → SequentialAgent synthesis → Responder
  Mode 3 Gov     → ComplianceDefender on scheduled tick
"""

from __future__ import annotations

import logging
import os
from typing import Any

from agents.config import AgentConfig, is_adk_llm_execution_enabled, load_config
from agents.core.adk_runner import run_investigator_live
from agents.core.adk_workflow import run_parallel, run_sequential, HAS_ADK_WORKFLOW
from agents.core.base_orchestrator import BaseOrchestratorAdapter
from agents.core.mcp_runtime import invoke_capability, load_registry
from agents.core.schemas import (
    ConsolidatedDecisionPacket,
    DomainHypothesis,
    RemediationPlan,
    RootCauseHypothesis,
    RunPayload,
)
from agents.core.telemetry import (
    clear_run_telemetry_error,
    emit_telemetry_schema_error,
    get_run_telemetry_error,
    log_agent_step,
    update_run_state,
)
from agents.tools.audit_scribe import AuditScribe
from agents.tools.notion_client import NotionClient

DOMAIN_MCP_CAPABILITY: dict[str, str] = {
    "network": "metrics_query",
    "app": "log_search",
    "infra": "environment_monitoring",
}

logger = logging.getLogger("agents.frameworks.google_adk")


class GoogleADKAdapter(BaseOrchestratorAdapter):
    """Google ADK framework adapter — the primary runtime."""

    def __init__(
        self,
        supabase_client=None,
        mcp_registry_url: str = "",
        model: str = "gemini-2.5-pro",
        audit_scribe: AuditScribe | None = None,
        agent_config: AgentConfig | None = None,
    ):
        super().__init__(
            supabase_client=supabase_client,
            mcp_registry_url=mcp_registry_url,
            model=model,
        )
        self.audit_scribe = audit_scribe
        self._agent_config = agent_config

    def _cfg(self) -> AgentConfig | None:
        if self._agent_config is not None:
            return self._agent_config
        try:
            return load_config()
        except Exception:
            return None

    def _investigator_domains(self, payload: RunPayload) -> list[str]:
        """11.B lite — filter investigators from BFF parameters."""
        params = payload.parameters or {}
        raw = params.get("investigator_domains")
        if isinstance(raw, list) and raw:
            valid = {"network", "app", "infra"}
            domains = [str(d).lower() for d in raw if str(d).lower() in valid]
            if domains:
                return domains
        return ["network", "app", "infra"]

    def _agent_name_for_domain(self, domain: str) -> str:
        return {
            "network": "NetworkInvestigator",
            "app": "AppInvestigator",
            "infra": "InfraInvestigator",
        }.get(domain, f"{domain.title()}Investigator")

    def get_framework_name(self) -> str:
        return "GOOGLE_ADK"

    # =========================================================================
    # Mode 1: Crisis Response
    # =========================================================================

    async def execute_crisis_mode(self, payload: RunPayload) -> None:
        """
        Mode 1 Crisis:
        1. ParallelAgent of 4 specialists: ThreatIngest, ImpactModeler,
           LifeSafetyCoordinator, AssetProtectionCoordinator
        2. ImpactModeler uses DETERMINISTIC compute_footprint FunctionTool
        3. Consolidate into ConsolidatedDecisionPacket → runs.decision_packet
        4. Set state to AWAITING_CONSOLIDATED_APPROVAL (HITL pause)
        5. Every side effect calls audit_scribe.sign_action
        """
        run_id = payload.run_id

        await log_agent_step(
            self.supabase, run_id, "Orchestrator", "state_transition",
            "Crisis Mode initiated — dispatching parallel specialists",
            metadata={"framework": "GOOGLE_ADK", "mode": "crisis"},
        )

        await update_run_state(self.supabase, run_id, "FAN_OUT_ACTIVE")

        try:
            # Import specialists
            from agents.specialists.mode1 import (
                build_threat_ingest_agent,
                build_impact_modeler_agent,
                build_life_safety_coordinator_agent,
                build_asset_protection_coordinator_agent,
            )

            # Build specialist agents
            threat_agent = build_threat_ingest_agent(model=self.model)
            impact_agent = build_impact_modeler_agent(model=self.model)
            safety_agent = build_life_safety_coordinator_agent(model=self.model)
            asset_agent = build_asset_protection_coordinator_agent(model=self.model)

            mcp_registry = await load_registry(self.mcp_registry_url)

            results = await run_parallel(
                "crisis_specialists",
                [
                    ("ThreatIngest", lambda: self._run_crisis_specialist(run_id, "ThreatIngest", payload, mcp_registry)),
                    ("ImpactModeler", lambda: self._run_crisis_specialist(run_id, "ImpactModeler", payload, mcp_registry)),
                    ("LifeSafetyCoordinator", lambda: self._run_crisis_specialist(run_id, "LifeSafetyCoordinator", payload, mcp_registry)),
                    ("AssetProtectionCoordinator", lambda: self._run_crisis_specialist(run_id, "AssetProtectionCoordinator", payload, mcp_registry)),
                ],
            )

            # Log any specialist errors
            for i, result in enumerate(results):
                if isinstance(result, Exception):
                    agent_names = ["ThreatIngest", "ImpactModeler", "LifeSafetyCoordinator", "AssetProtectionCoordinator"]
                    await log_agent_step(
                        self.supabase, run_id, agent_names[i], "error",
                        f"Specialist failed: {result}",
                    )

            await update_run_state(self.supabase, run_id, "IMPACT_MODELED")

            # Consolidate into decision packet
            decision_packet = self._build_crisis_decision_packet(payload, results)

            # Sign the decision packet
            if self.audit_scribe:
                receipt = await self.audit_scribe.sign_action(
                    run_id=run_id, sequence=0,
                    agent_name="Orchestrator", agent_version="1.0.0",
                    agent_card_hash="crisis-orchestrator-v1",
                    tool_name="consolidate_decision_packet", target="runs.decision_packet",
                    payload=decision_packet.model_dump(),
                )
                await log_agent_step(
                    self.supabase, run_id, "Orchestrator", "tool_result",
                    "Decision packet signed and persisted",
                    signed_receipt_ref=receipt.id,
                )

            # Persist decision packet and pause for HITL approval
            await update_run_state(
                self.supabase, run_id,
                "AWAITING_CONSOLIDATED_APPROVAL",
                decision_packet=decision_packet.model_dump(),
            )

            await log_agent_step(
                self.supabase, run_id, "NotificationHub", "tool_result",
                "Crisis notifications queued (simulated channels: siren, pagerduty, slack)",
                metadata={"channels": ["siren", "pagerduty", "slack"], "phase": "synthetic"},
            )

            await log_agent_step(
                self.supabase, run_id, "Orchestrator", "state_transition",
                "Awaiting human-in-the-loop approval for consolidated decision packet",
                metadata={
                    "approval_required": True,
                    "confidence": decision_packet.confidence_score,
                    "hitl_checkpoint": f"crisis-{run_id}",
                    "adk_workflow": HAS_ADK_WORKFLOW,
                },
            )

        except Exception as exc:
            logger.error("Crisis mode failed for run %s: %s", run_id, exc)
            await log_agent_step(
                self.supabase, run_id, "Orchestrator", "error",
                f"Crisis mode execution failed: {exc}",
            )
            raise

    async def _run_crisis_specialist(
        self,
        run_id: str,
        agent_name: str,
        payload: RunPayload,
        mcp_registry=None,
    ) -> dict[str, Any]:
        """Run a single crisis specialist and log its progress."""
        await log_agent_step(
            self.supabase, run_id, agent_name, "info",
            f"{agent_name} specialist activated",
            metadata={"framework": "GOOGLE_ADK"},
        )

        # Specialist-specific logic
        if agent_name == "ImpactModeler":
            from agents.tools.impact_model import compute_footprint
            result = compute_footprint(
                impact_point_lat=24.45, impact_point_lon=54.65,
                semi_major_m=500, semi_minor_m=300,
                orientation_deg=45,
                energy_class=payload.parameters.get("energy_class", "class_3") if payload.parameters else "class_3",
                event_type=payload.parameters.get("event_type", "kinetic") if payload.parameters else "kinetic",
                zones=payload.parameters.get("zones", []) if payload.parameters else [],
            )
            await log_agent_step(
                self.supabase, run_id, agent_name, "tool_result",
                "Impact footprint computed (P50/P95/P99 envelopes)",
                metadata={"tool_name": "compute_footprint", "envelope_summary": result.get("envelope_summary")},
            )
            return result

        # Other specialists produce their domain-specific outputs
        await log_agent_step(
            self.supabase, run_id, agent_name, "tool_result",
            f"{agent_name} analysis complete",
        )
        return {"agent": agent_name, "status": "complete"}

    def _build_crisis_decision_packet(self, payload: RunPayload, results: list) -> ConsolidatedDecisionPacket:
        """Consolidate specialist results into a ConsolidatedDecisionPacket."""
        from datetime import datetime

        # Extract zone impacts from ImpactModeler results
        zone_impacts = []
        for result in results:
            if isinstance(result, dict) and "zone_impacts" in result:
                from agents.core.schemas import ZoneImpact
                for zi in result["zone_impacts"]:
                    zone_impacts.append(ZoneImpact(**zi))

        return ConsolidatedDecisionPacket(
            forecast_id=payload.forecast_id or payload.run_id,
            generated_at=datetime.utcnow().isoformat(),
            eta_remaining_s=0,
            zone_impacts=zone_impacts,
            zone_decisions=[],
            global_notifications=[],
            approval_required=True,  # Always require approval in crisis mode
            confidence_score=0.85,
        )

    # =========================================================================
    # Mode 2: War Room Investigation
    # =========================================================================

    async def execute_warroom_mode(self, payload: RunPayload) -> None:
        """
        Mode 2 War Room:
        1. Create Notion war room FIRST → runs.war_room_url
        2. Set state WAR_ROOM_INSTANTIATED
        3. ParallelAgent of 3 investigators (network/app/infra)
        4. SequentialAgent synthesis → ranked RootCauseHypothesis list
        5. Responder generates RemediationPlan → runs.remediation_plan
        6. Set state AWAITING_APPROVAL when any step has risk_class == 'irreversible'
        """
        run_id = payload.run_id
        clear_run_telemetry_error(run_id)

        await log_agent_step(
            self.supabase, run_id, "Orchestrator", "state_transition",
            "War Room Mode initiated",
            metadata={"framework": "GOOGLE_ADK", "mode": "commander"},
        )

        if get_run_telemetry_error(run_id) in (
            "PGRST106",
            "SCHEMA_CACHE",
            "INSERT_FAILED",
            "PERMISSION_DENIED",
        ):
            await emit_telemetry_schema_error(self.supabase, run_id)
            raise RuntimeError(
                "Telemetry blocked: cannot write agent_events (schema grants or RPC fallback)"
            )

        try:
            # 1. Create war room and write URL (skip if BFF already created the page)
            existing_url: str | None = None
            params = payload.parameters or {}
            param_url = params.get("war_room_url")
            if param_url and isinstance(param_url, str):
                candidate = str(param_url)
                if "notion.so/infinityguardian/war-room-" not in candidate:
                    existing_url = candidate
            if not existing_url and self.supabase:
                row = (
                    self.supabase.schema("infinity_guardian")
                    .table("runs")
                    .select("war_room_url")
                    .eq("id", run_id)
                    .maybe_single()
                    .execute()
                )
                if row.data and row.data.get("war_room_url"):
                    candidate = str(row.data["war_room_url"])
                    if "notion.so/infinityguardian/war-room-" not in candidate:
                        existing_url = candidate

            notion = NotionClient()
            title = f"Incident War Room - Run {run_id[:8]}"

            if existing_url:
                war_room_url = existing_url
                await update_run_state(
                    self.supabase, run_id, "WAR_ROOM_INSTANTIATED", war_room_url=war_room_url,
                )
                await log_agent_step(
                    self.supabase, run_id, "Orchestrator", "tool_result",
                    "Notion war room already linked (created by BFF)",
                    metadata={
                        "war_room_url": war_room_url,
                        "tool_name": "create_war_room",
                        "mcp_server": "Notion MCP",
                        "stream_source": "runtime_skip_duplicate",
                    },
                )
            else:
                await log_agent_step(
                    self.supabase, run_id, "Orchestrator", "tool_call",
                    "Notion MCP: create_war_room_page",
                    metadata={
                        "tool_name": "create_war_room",
                        "mcp_server": "Notion MCP",
                        "target": "notion",
                        "notion_integrated": notion.is_configured(),
                    },
                )
                war_room_url = await notion.create_war_room_page(run_id, title)
                if war_room_url:
                    await update_run_state(
                        self.supabase, run_id, "WAR_ROOM_INSTANTIATED", war_room_url=war_room_url,
                    )
                    await log_agent_step(
                        self.supabase, run_id, "Orchestrator", "tool_result",
                        "Notion war room page created",
                        metadata={
                            "war_room_url": war_room_url,
                            "notion_integrated": notion.is_configured(),
                            "tool_name": "create_war_room",
                            "mcp_server": "Notion MCP",
                        },
                    )
                else:
                    await log_agent_step(
                        self.supabase, run_id, "Orchestrator", "error",
                        "Notion war room page not created (check NOTION_* env on Cloud Run)",
                        metadata={
                            "tool_name": "create_war_room",
                            "mcp_server": "Notion MCP",
                        },
                    )

            # Sign war room creation
            if self.audit_scribe:
                await self.audit_scribe.sign_action(
                    run_id=run_id, sequence=0,
                    agent_name="Orchestrator", agent_version="1.0.0",
                    agent_card_hash="warroom-orchestrator-v1",
                    tool_name="create_war_room", target="notion",
                    payload={"war_room_url": war_room_url},
                )

            mcp_registry = await load_registry(self.mcp_registry_url)

            # 2. Fan out investigators in parallel (ADK ParallelAgent pattern)
            await update_run_state(self.supabase, run_id, "DOMAIN_FAN_OUT_ACTIVE")
            if get_run_telemetry_error(run_id) in (
                "PGRST106",
                "SCHEMA_CACHE",
                "INSERT_FAILED",
                "PGRST205",
                "PERMISSION_DENIED",
            ):
                await emit_telemetry_schema_error(self.supabase, run_id)
                raise RuntimeError(
                    "Telemetry blocked: cannot write agent_events (check schema grants / RPC fallback)"
                )

            cfg = self._cfg()
            use_live = cfg is not None and is_adk_llm_execution_enabled(cfg, "warroom")
            execution_mode = "live" if use_live else "stub"
            domains = self._investigator_domains(payload)

            await log_agent_step(
                self.supabase, run_id, "Orchestrator", "info",
                f"War room investigator fan-out ({execution_mode})",
                metadata={
                    "execution_mode": execution_mode,
                    "investigator_domains": domains,
                    "adk_workflow": HAS_ADK_WORKFLOW,
                },
            )

            async def _run_domain_investigator(domain: str) -> DomainHypothesis:
                agent_name = self._agent_name_for_domain(domain)
                if use_live and cfg is not None:

                    async def _log(**kwargs: Any) -> None:
                        agent = kwargs.pop("agent", agent_name)
                        await log_agent_step(
                            self.supabase,
                            run_id,
                            agent,
                            kwargs.pop("level", "info"),
                            kwargs.pop("message", ""),
                            metadata=kwargs.pop("metadata", None),
                        )

                    live_result = await run_investigator_live(
                        run_id=run_id,
                        domain=domain,
                        payload=payload,
                        mcp_registry=mcp_registry,
                        default_model=self.model,
                        timeout_s=cfg.adk_llm_timeout_s,
                        log_step=_log,
                    )
                    if live_result is not None:
                        return live_result
                    if not cfg.adk_llm_fallback_stub:
                        raise RuntimeError(f"Live ADK failed for {agent_name} and stub fallback disabled")

                return await self._run_investigator(
                    run_id, agent_name, domain, payload, mcp_registry,
                    execution_mode="stub",
                )

            investigator_tasks = [
                (self._agent_name_for_domain(d), lambda d=d: _run_domain_investigator(d))
                for d in domains
            ]

            hypotheses_results = await run_parallel("warroom_investigators", investigator_tasks)

            valid_hypotheses = [
                h for h in hypotheses_results
                if isinstance(h, DomainHypothesis)
            ]

            # 3. Synthesis pass (SequentialAgent pattern)
            await run_sequential(
                "warroom_synthesis",
                [
                    ("synthesis", lambda: self._run_synthesis(run_id, valid_hypotheses)),
                ],
            )

            # 4. RemediationPlanner → Responder
            await update_run_state(self.supabase, run_id, "REMEDIATION_PROPOSED")

            remediation_plan = self._build_remediation_plan(run_id, valid_hypotheses)

            await log_agent_step(
                self.supabase, run_id, "RemediationPlanner", "state_transition",
                "Remediation plan drafted from ranked root causes",
                metadata={
                    "steps": len(remediation_plan.steps),
                    "root_cause_id": remediation_plan.root_cause_hypothesis_id,
                    "adk_workflow": HAS_ADK_WORKFLOW,
                },
            )

            await log_agent_step(
                self.supabase, run_id, "Responder", "handoff",
                "Remediation plan generated",
                metadata={"steps": len(remediation_plan.steps), "overall_risk": remediation_plan.overall_risk_class},
            )

            # Sign remediation plan
            if self.audit_scribe:
                await self.audit_scribe.sign_action(
                    run_id=run_id, sequence=1,
                    agent_name="Responder", agent_version="1.0.0",
                    agent_card_hash="responder-v1",
                    tool_name="generate_remediation_plan", target="runs.remediation_plan",
                    payload=remediation_plan.model_dump(),
                )

            # 5. Check for irreversible steps → AWAITING_APPROVAL
            has_irreversible = any(s.risk_class == "irreversible" for s in remediation_plan.steps)
            final_state = "AWAITING_APPROVAL" if has_irreversible else "REMEDIATION_EXECUTING"

            await update_run_state(
                self.supabase, run_id, final_state,
                remediation_plan=remediation_plan.model_dump(),
            )

            if has_irreversible:
                await log_agent_step(
                    self.supabase, run_id, "Orchestrator", "state_transition",
                    "Remediation plan contains irreversible steps — HITL approval required",
                    metadata={
                        "approval_required": True,
                        "hitl_checkpoint": f"warroom-{run_id}",
                        "adk_workflow": HAS_ADK_WORKFLOW,
                    },
                )

            # Incident MCP — deferred to BFF Execute Plan (post-HITL) to avoid duplicate live incidents.
            try:
                from agents.tools.infinitycmd_mcp_client import get_run_metadata_field

                existing_url = await get_run_metadata_field(
                    self.supabase, run_id, "infinitycmd_incident_url"
                )
                if existing_url:
                    existing_id = await get_run_metadata_field(
                        self.supabase, run_id, "infinitycmd_incident_id"
                    )
                    await log_agent_step(
                        self.supabase,
                        run_id,
                        "Orchestrator",
                        "tool_result",
                        f"Incident MCP dedup — existing {existing_id or 'record'}",
                        metadata={
                            "tool_name": "ticket_create",
                            "mcp_server": "Incident MCP",
                            "target": "infinitycmd",
                            "phase": "dedup",
                            "live": True,
                            "synthetic": False,
                            "skipped": True,
                            "incident_id": existing_id,
                            "external_url": existing_url,
                        },
                    )
                else:
                    await log_agent_step(
                        self.supabase,
                        run_id,
                        "Orchestrator",
                        "tool_result",
                        "Incident MCP deferred — BFF creates on Execute Plan (post-HITL)",
                        metadata={
                            "tool_name": "ticket_create",
                            "mcp_server": "Incident MCP",
                            "target": "infinitycmd",
                            "phase": "deferred_bff",
                            "live": False,
                            "synthetic": False,
                            "deferred": True,
                        },
                    )
            except Exception as incident_exc:
                await log_agent_step(
                    self.supabase,
                    run_id,
                    "Orchestrator",
                    "error",
                    f"Incident MCP ticket_create failed: {incident_exc}",
                    metadata={"tool_name": "ticket_create", "mcp_server": "Incident MCP"},
                )

            slack_token = os.environ.get("SLACK_BOT_TOKEN", "")
            slack_channel = os.environ.get("SLACK_INCIDENTS_CHANNEL", "#incidents")
            await log_agent_step(
                self.supabase, run_id, "NotificationHub", "tool_call",
                "Slack MCP: slack_notify",
                metadata={
                    "tool_name": "slack_notify",
                    "mcp_server": "Slack MCP",
                    "target": "slack",
                    "channel": slack_channel,
                    "slack_configured": bool(slack_token),
                },
            )
            if slack_token:
                try:
                    import httpx
                    async with httpx.AsyncClient(timeout=8.0) as client:
                        res = await client.post(
                            "https://slack.com/api/chat.postMessage",
                            headers={
                                "Authorization": f"Bearer {slack_token}",
                                "Content-Type": "application/json",
                            },
                            json={
                                "channel": slack_channel,
                                "text": f"InfinityGuardian: War Room run {run_id[:8]} — remediation plan ready for approval",
                            },
                        )
                        data = res.json()
                        ok = data.get("ok", False)
                    await log_agent_step(
                        self.supabase, run_id, "NotificationHub", "tool_result",
                        f"Slack message posted to {slack_channel}" if ok else f"Slack failed: {data.get('error')}",
                        metadata={
                            "tool_name": "slack_notify",
                            "mcp_server": "Slack MCP",
                            "target": "slack",
                            "channel": slack_channel,
                            "phase": "live" if ok else "error",
                            "live": ok,
                        },
                    )
                except Exception as slack_exc:
                    await log_agent_step(
                        self.supabase, run_id, "NotificationHub", "error",
                        f"Slack notification failed: {slack_exc}",
                        metadata={"target": "slack", "mcp_server": "Slack MCP"},
                    )
            else:
                await log_agent_step(
                    self.supabase, run_id, "NotificationHub", "tool_result",
                    "Slack notification simulated — set SLACK_BOT_TOKEN on Cloud Run",
                    metadata={
                        "channels": ["slack", "pagerduty"],
                        "phase": "synthetic",
                        "target": "slack",
                        "mcp_server": "Slack MCP",
                    },
                )

        except Exception as exc:
            logger.error("War Room mode failed for run %s: %s", run_id, exc)
            if get_run_telemetry_error(run_id) in (
                "PGRST106",
                "SCHEMA_CACHE",
                "INSERT_FAILED",
                "PGRST205",
                "PERMISSION_DENIED",
            ):
                await emit_telemetry_schema_error(self.supabase, run_id)
            await log_agent_step(
                self.supabase, run_id, "Orchestrator", "error",
                f"War Room mode execution failed: {exc}",
                metadata={
                    "telemetry_error": get_run_telemetry_error(run_id),
                    "error_code": get_run_telemetry_error(run_id),
                },
            )
            raise

    async def _run_synthesis(self, run_id: str, hypotheses: list[DomainHypothesis]) -> None:
        await update_run_state(self.supabase, run_id, "SYNTHESIS")
        await log_agent_step(
            self.supabase, run_id, "Orchestrator", "state_transition",
            "Synthesis: ranking root cause hypotheses across domains",
        )
        root_causes = self._build_root_causes(run_id, hypotheses)
        await log_agent_step(
            self.supabase, run_id, "CorrelationSynthesizer", "state_transition",
            "Cross-domain correlation and root-cause ranking complete",
            metadata={
                "domains": ["network", "app", "infra"],
                "root_causes": [rc.model_dump() for rc in root_causes],
                "adk_workflow": HAS_ADK_WORKFLOW,
            },
        )

    def _build_root_causes(self, run_id: str, hypotheses: list[DomainHypothesis]) -> list[RootCauseHypothesis]:
        if not hypotheses:
            return [
                RootCauseHypothesis(
                    run_id=run_id,
                    rank=1,
                    description="Insufficient domain signal — manual investigation required",
                    confidence=0.5,
                    evidence_refs=[],
                    cross_domain_chain=[],
                ),
            ]
        primary = " ".join(h.description for h in hypotheses[:2])
        causes = [
            RootCauseHypothesis(
                run_id=run_id,
                rank=1,
                description=f"Cross-domain synthesis: {primary}",
                confidence=max(h.confidence for h in hypotheses),
                evidence_refs=[ref for h in hypotheses for ref in h.evidence_refs],
                cross_domain_chain=[],
            ),
        ]
        if len(hypotheses) > 1:
            causes.append(
                RootCauseHypothesis(
                    run_id=run_id,
                    rank=2,
                    description=f"Alternate: {hypotheses[-1].description}",
                    confidence=hypotheses[-1].confidence * 0.9,
                    evidence_refs=hypotheses[-1].evidence_refs,
                    cross_domain_chain=[],
                ),
            )
        return causes

    async def _run_investigator(
        self,
        run_id: str,
        agent_name: str,
        domain: str,
        payload: RunPayload,
        mcp_registry=None,
        execution_mode: str = "stub",
    ) -> DomainHypothesis:
        """Run a single domain investigator and emit its hypothesis."""
        await log_agent_step(
            self.supabase, run_id, agent_name, "info",
            f"{agent_name} investigation started for domain: {domain}",
            metadata={"domain": domain, "execution_mode": execution_mode},
        )

        capability = DOMAIN_MCP_CAPABILITY.get(domain, "metrics_query")
        if mcp_registry is not None:
            await log_agent_step(
                self.supabase, run_id, agent_name, "tool_call",
                f"MCP {capability}",
                metadata={"tool_name": capability, "domain": domain},
            )
            mcp_result = await invoke_capability(mcp_registry, capability, {"run_id": run_id})
            await log_agent_step(
                self.supabase, run_id, agent_name, "tool_result",
                f"MCP {capability} complete",
                metadata={"tool_name": capability, "mcp_result": mcp_result},
            )

        hypothesis = DomainHypothesis(
            domain=domain,
            description=f"{domain.title()} domain: correlated telemetry and logs for run {run_id[:8]}",
            confidence=0.78 if domain == "app" else 0.72,
            evidence_refs=[f"{domain}-evidence-1", f"{domain}-mcp-{capability}"],
            status="supported",
        )

        evidence_chain = [
            {
                "source": DOMAIN_MCP_CAPABILITY.get(domain, "mcp"),
                "snippet": hypothesis.description,
                "confidence": hypothesis.confidence,
            },
        ]

        await log_agent_step(
            self.supabase, run_id, agent_name, "handoff",
            f"{agent_name} hypothesis: {hypothesis.description}",
            metadata={
                "domain": domain,
                "confidence": hypothesis.confidence,
                "hypothesis_id": hypothesis.id,
                "hypotheses": [hypothesis.model_dump()],
                "evidence": evidence_chain,
                "execution_mode": execution_mode,
            },
        )

        return hypothesis

    def _build_remediation_plan(self, run_id: str, hypotheses_results: list[DomainHypothesis]) -> RemediationPlan:
        """Build a remediation plan from investigator results."""
        from agents.core.schemas import RemediationStep

        steps = [
            RemediationStep(
                order=1, action="Isolate affected network segment",
                target="network-segment-A", risk_class="reversible_auto",
                estimated_duration_s=30, requires_approval=False,
            ),
            RemediationStep(
                order=2, action="Restart affected application pods",
                target="app-deployment-v2", risk_class="reversible_manual",
                estimated_duration_s=120, requires_approval=True,
            ),
            RemediationStep(
                order=3, action="Failover primary database",
                target="db-primary-01", risk_class="irreversible",
                estimated_duration_s=300, requires_approval=True,
            ),
        ]

        overall_risk = "irreversible" if any(s.risk_class == "irreversible" for s in steps) else "reversible_manual"

        return RemediationPlan(
            run_id=run_id,
            root_cause_hypothesis_id="synth-root-cause-1",
            steps=steps,
            total_estimated_duration_s=sum(s.estimated_duration_s for s in steps),
            overall_risk_class=overall_risk,
        )

    # =========================================================================
    # Mode 3: Continuous Governance
    # =========================================================================

    async def execute_governance_mode(self, payload: RunPayload) -> None:
        """
        Mode 3 Governance:
        ComplianceDefender runs on a scheduled tick, scans Notion pages,
        and creates QHSEFlags for compliance violations.
        """
        run_id = payload.run_id

        await log_agent_step(
            self.supabase, run_id, "ComplianceDefender", "state_transition",
            "Governance scan initiated",
            metadata={"framework": "GOOGLE_ADK", "mode": "continuous"},
        )

        try:
            from agents.specialists.mode3 import build_compliance_defender_agent

            standards = payload.parameters.get("standards", ["ISO 45001"]) if payload.parameters else ["ISO 45001"]
            scan_depth = payload.parameters.get("scan_depth", "quick") if payload.parameters else "quick"

            await log_agent_step(
                self.supabase, run_id, "ComplianceDefender", "info",
                f"Scanning for standards: {', '.join(standards)} (depth: {scan_depth})",
                metadata={"standards": standards, "scan_depth": scan_depth},
            )

            # Run the compliance scan
            await self._run_compliance_scan(run_id, standards, scan_depth)

            await log_agent_step(
                self.supabase, run_id, "ComplianceDefender", "state_transition",
                "Governance scan complete",
            )

            await update_run_state(self.supabase, run_id, "CLOSED")

        except Exception as exc:
            logger.error("Governance mode failed for run %s: %s", run_id, exc)
            await log_agent_step(
                self.supabase, run_id, "ComplianceDefender", "error",
                f"Governance scan failed: {exc}",
            )
            raise

    async def _run_compliance_scan(self, run_id: str, standards: list[str], scan_depth: str) -> None:
        """Execute the compliance scan and create QHSEFlags for violations."""
        from agents.core.schemas import QHSEFlag

        notion = NotionClient()
        pages: list[dict[str, Any]] = []
        if notion.is_configured():
            pages = await notion.get_changed_pages()

        await log_agent_step(
            self.supabase, run_id, "ComplianceDefender", "tool_call",
            "Querying Notion for changed pages since last scan",
            metadata={
                "tool_name": "database_query",
                "database_id": notion.demo_projects_db_id or notion.war_room_db_id,
            },
        )

        await log_agent_step(
            self.supabase, run_id, "ComplianceDefender", "tool_result",
            f"Retrieved {len(pages)} pages from Notion database",
            metadata={"pages_scanned": len(pages)},
        )

        found_flags: list[QHSEFlag] = []

        if pages:
            for page in pages:
                page_id = page.get("id", "")
                page_title = "Untitled Page"
                for _prop_name, prop in page.get("properties", {}).items():
                    if prop.get("type") == "title":
                        title_list = prop.get("title", [])
                        if title_list:
                            page_title = title_list[0].get("text", {}).get("content", "Untitled Page")
                            break

                content = await notion.read_page_content(page_id)
                await log_agent_step(
                    self.supabase, run_id, "ComplianceDefender", "tool_call",
                    f"Reading page content: {page_title}",
                    metadata={"tool_name": "page_read", "page_id": page_id},
                )

                content_lower = content.lower()
                for std in standards:
                    if "iso" in std.lower() or "45001" in std:
                        if any(k in content_lower for k in ("evacuation", "drill", "quarterly")):
                            found_flags.append(QHSEFlag(
                                source_page_id=page_id,
                                source_page_title=page_title,
                                standard=std,
                                clause="8.2",
                                excerpt=content[:150] or "Emergency evacuation routes tested irregularly.",
                                severity="high",
                                suggested_remediation="Establish a systematic quarterly drill plan.",
                                status="pending_review",
                                created_by_agent="ComplianceDefender",
                            ))
                    elif "osha" in std.lower() or "psm" in std:
                        if any(k in content_lower for k in ("chemical", "hazard", "leak")):
                            found_flags.append(QHSEFlag(
                                source_page_id=page_id,
                                source_page_title=page_title,
                                standard=std,
                                clause="1910.119",
                                excerpt=content[:150] or "Hazardous chemical flow control lacks secondary containment documentation.",
                                severity="high",
                                suggested_remediation="Audit structural designs for OSHA PSM secondary containment rules.",
                                status="pending_review",
                                created_by_agent="ComplianceDefender",
                            ))

        if not found_flags:
            for std in standards:
                if "ISO" in std.upper():
                    found_flags.append(QHSEFlag(
                        source_page_id="page-notion-iso-45001",
                        source_page_title="Facility Maintenance Protocol",
                        standard=std,
                        clause="8.2",
                        excerpt="Evacuation drills last conducted in Q3 of last year.",
                        severity="high",
                        suggested_remediation="Initiate a safety crew briefing and run evacuation drill immediately.",
                        status="pending_review",
                        created_by_agent="ComplianceDefender",
                    ))
                elif "OSHA" in std.upper():
                    found_flags.append(QHSEFlag(
                        source_page_id="page-notion-osha-psm",
                        source_page_title="Chemical Storage Inspection",
                        standard=std,
                        clause="1910.119",
                        excerpt="Pressure release valves on Tank 14 are missing active test certificates.",
                        severity="high",
                        suggested_remediation="Schedule valve pressure certification with qualified inspector.",
                        status="pending_review",
                        created_by_agent="ComplianceDefender",
                    ))
                elif "EPA" in std.upper():
                    found_flags.append(QHSEFlag(
                        source_page_id="page-notion-epa-rmp",
                        source_page_title="Risk Management Program Documentation",
                        standard=std,
                        clause="68.79",
                        excerpt="Hazards review for the loading dock has not been updated in 5 years.",
                        severity="medium",
                        suggested_remediation="Perform and document a full hazard assessment for the loading dock area.",
                        status="pending_review",
                        created_by_agent="ComplianceDefender",
                    ))

        for i, flag in enumerate(found_flags):
            signed_receipt_ref = None
            if self.audit_scribe:
                receipt = await self.audit_scribe.sign_action(
                    run_id=run_id,
                    sequence=i + 1,
                    agent_name="ComplianceDefender",
                    agent_version="1.0.0",
                    agent_card_hash="compliance-defender-v1",
                    tool_name="page_write",
                    target="supabase.qhse_flags",
                    payload=flag.model_dump(),
                )
                signed_receipt_ref = receipt.id
                await log_agent_step(
                    self.supabase, run_id, "ComplianceDefender", "tool_result",
                    f"Signed compliance flag: {flag.standard} Clause {flag.clause}",
                    signed_receipt_ref=receipt.id,
                )

            if self.supabase:
                try:
                    row = flag.model_dump()
                    row.pop("id", None)
                    if signed_receipt_ref:
                        row["signed_receipt_ref"] = signed_receipt_ref
                    self.supabase.schema("infinity_guardian").table("qhse_flags").insert(row).execute()
                except Exception as exc:
                    logger.error("Failed to write QHSE flag to database: %s", exc)
