"""
ADK Runner — optional live LlmAgent execution for war room investigators.

Gated by ADK_LLM_EXECUTION (default false). Falls back to stub path when disabled,
on timeout, or when ADK_LLM_FALLBACK_STUB=true and execution fails.
"""

from __future__ import annotations

import asyncio
import json
import logging
import re
from typing import Any, Callable

from agents.core.mcp_runtime import invoke_capability
from agents.core.schemas import DomainHypothesis, RunPayload
from agents.tools.mcp_loader import LoadedMCPRegistry, capabilities_for_domain

logger = logging.getLogger("agents.core.adk_runner")

DOMAIN_AGENTS: dict[str, tuple[str, str]] = {
    "network": ("NetworkInvestigator", "gemini-2.5-flash"),
    "app": ("AppInvestigator", "gemini-2.5-pro"),
    "infra": ("InfraInvestigator", "gemini-2.5-pro"),
}


def _build_investigator_instruction(
    domain: str,
    agent_name: str,
    payload: RunPayload,
    mcp_results: list[dict[str, Any]],
) -> str:
    params = payload.parameters or {}
    knowledge = params.get("knowledge_context") or ""
    citations = params.get("citations") or []
    prompt = params.get("prompt") or ""

    citation_text = ""
    if isinstance(citations, list) and citations:
        citation_text = "\n".join(
            f"- {c.get('label', c.get('sourceId', 'source'))}"
            for c in citations
            if isinstance(c, dict)
        )

    mcp_text = json.dumps(mcp_results, default=str)[:4000]

    return f"""You are {agent_name} investigating the {domain} domain for run {payload.run_id[:8]}.

Operator prompt: {prompt}

Knowledge corpus:
{knowledge[:6000] if isinstance(knowledge, str) else ''}

Citations:
{citation_text or '(none)'}

MCP tool results:
{mcp_text}

Return a JSON object only:
{{"description":"string","confidence":0.0-1.0,"evidence_refs":["string"],"status":"supported"|"investigating"}}
"""


def _parse_hypothesis_json(text: str, domain: str) -> DomainHypothesis | None:
    if not text:
        return None
    match = re.search(r"\{[\s\S]*\}", text)
    if not match:
        return None
    try:
        data = json.loads(match.group())
    except json.JSONDecodeError:
        return None
    if not isinstance(data, dict):
        return None
    status_raw = str(data.get("status") or "supported")
    status = (
        status_raw
        if status_raw in ("investigating", "supported", "refuted", "inconclusive")
        else "supported"
    )
    return DomainHypothesis(
        domain=domain,  # type: ignore[arg-type]
        description=str(data.get("description") or f"{domain} investigation complete"),
        confidence=float(data.get("confidence") or 0.75),
        evidence_refs=[str(x) for x in (data.get("evidence_refs") or [])],
        status=status,
    )


async def _invoke_domain_mcp_tools(
    run_id: str,
    domain: str,
    mcp_registry: LoadedMCPRegistry | None,
    log_step: Callable[..., Any],
) -> list[dict[str, Any]]:
    results: list[dict[str, Any]] = []
    if mcp_registry is None:
        return results

    for capability in capabilities_for_domain(domain):
        await log_step(
            agent=DOMAIN_AGENTS.get(domain, ("Investigator", ""))[0],
            level="tool_call",
            message=f"MCP {capability}",
            metadata={"tool_name": capability, "domain": domain, "execution_mode": "live"},
        )
        mcp_result = await invoke_capability(mcp_registry, capability, {"run_id": run_id})
        await log_step(
            agent=DOMAIN_AGENTS.get(domain, ("Investigator", ""))[0],
            level="tool_result",
            message=f"MCP {capability} complete",
            metadata={
                "tool_name": capability,
                "domain": domain,
                "mcp_result": mcp_result,
                "execution_mode": "live",
            },
        )
        results.append({"capability": capability, "result": mcp_result})
    return results


async def _run_llm_agent(
    agent_name: str,
    model: str,
    instruction: str,
    user_message: str,
    timeout_s: int,
) -> str | None:
    try:
        from google.adk.agents import LlmAgent
        from google.adk.runners import Runner
        from google.adk.sessions import InMemorySessionService
        from google.genai import types
    except ImportError as exc:
        logger.warning("ADK Runner unavailable: %s", exc)
        return None

    try:
        agent = LlmAgent(name=agent_name, model=model, instruction=instruction)
        session_service = InMemorySessionService()
        runner = Runner(agent=agent, app_name="infinityguardian", session_service=session_service)

        session = await session_service.create_session(
            app_name="infinityguardian",
            user_id="runtime",
        )

        content = types.Content(role="user", parts=[types.Part(text=user_message)])
        final_text: str | None = None

        async def _consume():
            nonlocal final_text
            async for event in runner.run_async(
                user_id="runtime",
                session_id=session.id,
                new_message=content,
            ):
                is_final = getattr(event, "is_final_response", None)
                if callable(is_final) and is_final():
                    if event.content and event.content.parts:
                        final_text = "".join(
                            p.text for p in event.content.parts if getattr(p, "text", None)
                        )
                elif event.content and event.content.parts:
                    chunk = "".join(
                        p.text for p in event.content.parts if getattr(p, "text", None)
                    )
                    if chunk:
                        final_text = (final_text or "") + chunk

        await asyncio.wait_for(_consume(), timeout=timeout_s)
        return final_text
    except Exception as exc:
        logger.warning("Live ADK run failed for %s: %s", agent_name, exc)
        return None


async def run_investigator_live(
    *,
    run_id: str,
    domain: str,
    payload: RunPayload,
    mcp_registry: LoadedMCPRegistry | None,
    default_model: str,
    timeout_s: int,
    log_step: Callable[..., Any],
) -> DomainHypothesis | None:
    """
    Run a single investigator via ADK Runner + domain MCP subset.
    Returns None on failure (caller should fall back to stub).
    """
    agent_name, domain_model = DOMAIN_AGENTS.get(domain, (f"{domain.title()}Investigator", default_model))
    model = domain_model or default_model

    await log_step(
        agent=agent_name,
        level="info",
        message=f"{agent_name} live investigation started for domain: {domain}",
        metadata={"domain": domain, "execution_mode": "live"},
    )

    mcp_results = await _invoke_domain_mcp_tools(run_id, domain, mcp_registry, log_step)

    instruction = _build_investigator_instruction(domain, agent_name, payload, mcp_results)
    user_message = (
        f"Investigate {domain} domain for run {run_id}. "
        "Produce one DomainHypothesis JSON from the MCP results and knowledge corpus."
    )

    response_text = await _run_llm_agent(
        agent_name=agent_name,
        model=model,
        instruction=instruction,
        user_message=user_message,
        timeout_s=timeout_s,
    )

    hypothesis = _parse_hypothesis_json(response_text or "", domain)
    if hypothesis is None:
        return None

    await log_step(
        agent=agent_name,
        level="handoff",
        message=f"{agent_name} hypothesis: {hypothesis.description}",
        metadata={
            "domain": domain,
            "confidence": hypothesis.confidence,
            "hypothesis_id": hypothesis.id,
            "hypotheses": [hypothesis.model_dump()],
            "execution_mode": "live",
            "evidence": [
                {
                    "source": capabilities_for_domain(domain)[0],
                    "snippet": hypothesis.description,
                    "confidence": hypothesis.confidence,
                },
            ],
        },
    )
    return hypothesis
