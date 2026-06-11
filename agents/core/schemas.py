"""
Pydantic v2 models mirroring lib/types.ts exactly.

Every model here serializes to the column/JSONB shapes the Next.js app and
Supabase schema already expect. Field names and unions match the TypeScript
definitions — NOT earlier draft docs where they diverge.

Removed/renamed vs. earlier drafts (do NOT create these):
  - ImpactFootprint → use ConsolidatedDecisionPacket
  - DomainHypothesisSet → use list[DomainHypothesis]
  - RiskFlag → use QHSEFlag
"""

from __future__ import annotations

import uuid
from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, Field, model_validator


# =============================================================================
# ENUMS (as Literal unions — matches TypeScript union types)
# =============================================================================

OperatingMode = Literal["crisis", "commander", "continuous"]

EventType = Literal["kinetic", "dispersion", "thermal", "inundation", "meteorological", "anomaly"]

ThreatSource = Literal["civil_defense_alert", "radar_feed", "sensor", "satellite", "meteorological"]

SeverityTier = Literal["fatality", "severe_injury", "structural_damage"]

InvestigationDomain = Literal["network", "app", "infra"]

RemediationRiskClass = Literal["reversible_auto", "reversible_manual", "irreversible"]

FlagSeverity = Literal["low", "medium", "high", "critical"]

FlagStatus = Literal["open", "acknowledged", "in_progress", "resolved", "dismissed"]

# The AgentEventLevel vocabulary the app uses (NOT the narrow DB enum which
# only has info/warning/error/critical/debug — Phase 6 reconciles this).
AgentEventLevel = Literal["info", "tool_call", "tool_result", "state_transition", "handoff", "error"]

FacilitySkin = Literal["petrochemical", "datacenter", "power_substation"]

UserRole = Literal["admin", "approver", "viewer", "operator"]

IntegrationType = Literal["mcp_server", "data_source", "notification", "external_api"]

IncidentSeverity = Literal["SEV1", "SEV2", "SEV3", "SEV4"]

IncidentStatus = Literal["open", "investigating", "mitigating", "resolved", "closed"]

# Mode 1 State Machine
Mode1State = Literal[
    "INCOMING_EVENT_RECEIVED",
    "IMPACT_MODELED",
    "FAN_OUT_ACTIVE",
    "AWAITING_CONSOLIDATED_APPROVAL",
    "RESPONSE_EXECUTING",
    "IMPACT_OCCURRED",
    "POST_EVENT_ASSESSMENT",
    "POST_EVENT_RECOVERY_PLANNING",
    "CLOSED",
]

# Mode 2 State Machine
Mode2State = Literal[
    "SEV1_RECEIVED",
    "WAR_ROOM_INSTANTIATED",
    "DOMAIN_FAN_OUT_ACTIVE",
    "SYNTHESIS",
    "REMEDIATION_PROPOSED",
    "AWAITING_APPROVAL",
    "REMEDIATION_EXECUTING",
    "POSTMORTEM_DRAFTING",
    "CLOSED",
]

RunState = Mode1State | Mode2State

# Dispatch mode — the UPPERCASE values the BFF sends to POST /api/v1/agent/run
DispatchMode = Literal["CRISIS", "WARROOM", "GOVERNANCE"]

# Agent framework identifiers — matches lib/agent-engine/types.ts AgentFramework
AgentFramework = Literal["GOOGLE_ADK", "LANGGRAPH", "OPENAI_AGENTS_SDK", "CLAUDE_AGENT_SDK"]


# =============================================================================
# GEOMETRY TYPES
# =============================================================================


class GeoPoint(BaseModel):
    lat: float
    lon: float
    alt_m: float | None = None
    zone_id: str | None = None


class UncertaintyEllipse(BaseModel):
    semi_major_m: float
    semi_minor_m: float
    orientation_deg: float


# =============================================================================
# MODE 1: CRISIS RESPONSE TYPES
# =============================================================================


class ImpactForecast(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    facility_id: str | None = None
    source: ThreatSource
    issued_at: str
    event_type: EventType
    impact_point: GeoPoint
    uncertainty_ellipse: UncertaintyEllipse
    energy_class: str
    eta_s: int
    status: Literal["active", "expired", "superseded"] = "active"
    metadata: dict[str, Any] | None = None
    created_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())


class ZoneImpact(BaseModel):
    zone_id: str
    zone_name: str
    p_fatality: float
    p_severe_injury: float
    p_structural_damage: float
    occupant_count: int
    critical_assets: list[str]


class PersonAction(BaseModel):
    occupant_id: str
    occupant_name: str
    action: Literal["evacuate", "shelter_in_place", "relocate"]
    from_zone: str
    to_zone: str | None = None
    route_description: str | None = None
    priority: Literal["immediate", "high", "normal"]
    mobility_consideration: str | None = None


class AssetAction(BaseModel):
    asset_id: str
    asset_name: str
    action: Literal["isolate", "shutdown", "transfer_load", "alert", "monitor"]
    reason: str
    estimated_impact: str | None = None


class ZoneDecision(BaseModel):
    zone_id: str
    zone_name: str
    overall_action: Literal["evacuate", "shelter_in_place", "partial_evacuate"]
    person_actions: list[PersonAction]
    asset_actions: list[AssetAction]
    notification_channels: list[str]
    reasoning: str


class NotificationAction(BaseModel):
    channel: Literal["siren", "pa_system", "sms", "slack", "pagerduty", "email"]
    target: str
    message: str
    priority: Literal["critical", "high", "normal"]


class ConsolidatedDecisionPacket(BaseModel):
    """Persisted to runs.decision_packet (JSONB)."""

    forecast_id: str
    generated_at: str
    eta_remaining_s: float
    zone_impacts: list[ZoneImpact]
    zone_decisions: list[ZoneDecision]
    global_notifications: list[NotificationAction]
    approval_required: bool
    confidence_score: float


# =============================================================================
# MODE 2: WAR ROOM INVESTIGATION TYPES
# =============================================================================


class DomainHypothesis(BaseModel):
    """Individual hypothesis — used as list[DomainHypothesis], NOT a "Set"."""

    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    domain: InvestigationDomain
    description: str
    confidence: float
    evidence_refs: list[str]
    status: Literal["investigating", "supported", "refuted", "inconclusive"] = "investigating"


class CrossDomainLink(BaseModel):
    from_domain: InvestigationDomain
    from_event_id: str
    to_domain: InvestigationDomain
    to_event_id: str
    correlation_type: Literal["temporal", "causal", "spatial"]
    confidence: float
    description: str


class RootCauseHypothesis(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    run_id: str
    rank: int
    description: str
    confidence: float
    evidence_refs: list[str]
    cross_domain_chain: list[CrossDomainLink]
    created_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())


class RemediationStep(BaseModel):
    """
    Each step carries risk_class. Irreversibility is determined by
    risk_class == 'irreversible', NOT an is_irreversible boolean.
    """

    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    order: int
    action: str
    target: str
    risk_class: RemediationRiskClass
    estimated_duration_s: int
    rollback_procedure: str | None = None
    requires_approval: bool

    @model_validator(mode="after")
    def irreversible_requires_approval(self) -> "RemediationStep":
        """Irreversible steps MUST require approval — safety invariant."""
        if self.risk_class == "irreversible" and not self.requires_approval:
            self.requires_approval = True
        return self


class RemediationPlan(BaseModel):
    """Persisted to runs.remediation_plan (JSONB)."""

    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    run_id: str
    root_cause_hypothesis_id: str
    steps: list[RemediationStep]
    total_estimated_duration_s: int
    overall_risk_class: RemediationRiskClass
    approval_status: Literal["pending", "approved", "rejected"] = "pending"
    approved_by: str | None = None
    approved_at: str | None = None


# =============================================================================
# MODE 3: CONTINUOUS GOVERNANCE TYPES
# =============================================================================


class QHSEFlag(BaseModel):
    """
    Persisted to infinity_guardian.qhse_flags.
    severity ∈ qhse_severity; status ∈ qhse_status.
    ComplianceDefender creates flags with status='open' (NOT 'pending_review').
    """

    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    source_page_id: str
    source_page_title: str
    standard: str
    clause: str
    excerpt: str
    severity: FlagSeverity
    suggested_remediation: str
    status: FlagStatus = "open"
    owner: str | None = None
    created_by_agent: str
    signed_receipt_ref: str | None = None
    dismiss_reason: str | None = None
    created_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())
    updated_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())


class SignedReceipt(BaseModel):
    """
    FLAT structure — matches the signed_receipts table columns exactly.
    No nested agent/action objects.
    """

    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    run_id: str | None = None
    sequence: int
    ts: str = Field(default_factory=lambda: datetime.utcnow().isoformat())
    agent_name: str
    agent_version: str
    agent_card_hash: str
    action_tool_name: str
    action_target: str
    action_payload_digest: str
    approver_user_id: str | None = None
    approver_approved_at: str | None = None
    key_version: str
    signature: str
    prior_digest: str | None = None
    created_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())


# =============================================================================
# RUN & AGENT EVENT TYPES
# =============================================================================


class EmittedAgentEvent(BaseModel):
    """
    Matches the EmittedAgentEvent interface in lib/agent-engine/types.ts.
    Written to infinity_guardian.agent_events. Column is `agent` NOT `agent_name`.
    No tool_name/tool_input/tool_output columns — fold into metadata.
    """

    run_id: str
    agent: str
    level: AgentEventLevel
    message: str
    metadata: dict[str, Any] | None = None
    signed_receipt_ref: str | None = None


class AgentEvent(EmittedAgentEvent):
    """Full agent event row (includes DB-generated fields)."""

    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    ts: str = Field(default_factory=lambda: datetime.utcnow().isoformat())
    created_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())


# =============================================================================
# DISPATCH / RUNTIME TYPES
# =============================================================================


class RunPayload(BaseModel):
    """
    Uniform input contract every adapter accepts.
    Matches lib/agent-engine/types.ts RunPayload.
    """

    run_id: str
    mode: OperatingMode
    scenario_id: str | None = None
    facility_id: str | None = None
    forecast_id: str | None = None
    model: str | None = None
    parameters: dict[str, Any] | None = None


class RunRequest(BaseModel):
    """
    Inbound dispatch body — exactly what base-adapter.ts sends to
    POST /api/v1/agent/run. Mode is UPPERCASE.
    """

    run_id: str
    mode: DispatchMode
    framework: str
    model: str | None = None
    scenario_id: str | None = None
    facility_id: str | None = None
    forecast_id: str | None = None
    parameters: dict[str, Any] = Field(default_factory=dict)

    def to_run_payload(self) -> RunPayload:
        """Convert the dispatch request to the internal RunPayload."""
        mode_map: dict[str, OperatingMode] = {
            "CRISIS": "crisis",
            "WARROOM": "commander",
            "GOVERNANCE": "continuous",
        }
        return RunPayload(
            run_id=self.run_id,
            mode=mode_map[self.mode],
            scenario_id=self.scenario_id,
            facility_id=self.facility_id,
            forecast_id=self.forecast_id,
            model=self.model,
            parameters=self.parameters,
        )


# =============================================================================
# AGENT MESH TYPES (Google ADK / A2A)
# =============================================================================


class AgentCard(BaseModel):
    name: str
    version: str
    description: str
    capabilities: list[str]
    tools: list[str]
    input_schema: dict[str, Any]
    output_schema: dict[str, Any]


class A2AMessage(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    from_agent: str
    to_agent: str
    message_type: Literal["request", "response", "handoff", "broadcast"]
    payload: dict[str, Any]
    correlation_id: str | None = None
    timestamp: str = Field(default_factory=lambda: datetime.utcnow().isoformat())


class MCPToolCall(BaseModel):
    server: str
    tool: str
    arguments: dict[str, Any]
    result: dict[str, Any] | None = None
    error: str | None = None
    duration_ms: int | None = None


# =============================================================================
# ORCHESTRATOR CONFIG
# =============================================================================


class OrchestratorConfig(BaseModel):
    """Matches the system_orchestrator_config table (Phase 6.1 creates it)."""

    active_framework: AgentFramework = "GOOGLE_ADK"
    model: str = "gemini-2.5-pro"
    updated_at: str = Field(default_factory=lambda: datetime.utcnow().isoformat())
    updated_by: str | None = None
