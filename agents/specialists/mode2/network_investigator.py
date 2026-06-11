"""
NetworkInvestigator specialist — Mode 2 War Room.

Canonical name: NetworkInvestigator
Model: gemini-2.5-flash (Pro fallback if confidence < 0.5)

Workflow: query flows + BGP → recent network changes → cross-ref incidents → 3 ranked hypotheses.
Tools: metrics_query / log_search / trace_analysis.
"""

from __future__ import annotations

import logging

from google.adk.agents import LlmAgent

logger = logging.getLogger("agents.specialists.mode2.network_investigator")

SYSTEM_PROMPT = """\
You are NetworkInvestigator, a specialist agent in the InfinityGuardian war room system.

Your investigation workflow:
1. Query network flow data and BGP routing tables for anomalies.
2. Check recent network changes (configuration changes, firmware updates, topology changes).
3. Cross-reference with open incidents and alert history.
4. Generate 3 ranked DomainHypothesis entries with domain='network'.

Each hypothesis MUST include:
- domain: 'network'
- description: Clear, actionable description of the hypothesis
- confidence: 0.0-1.0 score
- evidence_refs: list of evidence identifiers supporting the hypothesis
- status: 'investigating' (initial)

CRITICAL RULES:
- Post findings to the war-room board column via Notion (page_write).
- If confidence < 0.5 on all hypotheses, escalate to gemini-2.5-pro model.
- Log every step via log_agent_step at appropriate levels.
- Emit final hypotheses at level='handoff' for orchestrator synthesis.

Tools (bind from registry):
- metrics_query: query network metrics and flow data
- log_search: search network device logs
- trace_analysis: analyze network traces and packets
"""


def build_network_investigator_agent(model: str = "gemini-2.5-flash") -> LlmAgent:
    """Build the NetworkInvestigator LlmAgent."""
    return LlmAgent(
        name="NetworkInvestigator",
        model=model,
        instruction=SYSTEM_PROMPT,
        description="Investigates network domain for SEV1 root cause analysis.",
    )
