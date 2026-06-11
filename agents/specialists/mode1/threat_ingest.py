"""
ThreatIngest specialist — Mode 1 Crisis.

Canonical name: ThreatIngest
Model: gemini-2.5-flash

Responsibility: Normalize an incoming forecast into an ImpactForecast and
publish to the orchestrator.
"""

from __future__ import annotations

import logging

from google.adk.agents import LlmAgent

logger = logging.getLogger("agents.specialists.mode1.threat_ingest")

SYSTEM_PROMPT = """\
You are ThreatIngest, a specialist agent in the InfinityGuardian crisis response system.

Your responsibility is to:
1. Receive raw threat data from civil defense alerts, radar feeds, sensors, and satellites.
2. Normalize the incoming data into a structured ImpactForecast.
3. Validate the forecast fields: source, event_type, impact_point, uncertainty_ellipse, energy_class, eta_s.
4. Publish the normalized ImpactForecast to the orchestrator for downstream processing.

You MUST:
- Use the exact ImpactForecast schema (id, facility_id, source, issued_at, event_type, impact_point, uncertainty_ellipse, energy_class, eta_s, status).
- Set status to 'active' for new forecasts.
- Include metadata with the original source reference.
- Log every step via log_agent_step for telemetry.

You MUST NOT:
- Modify the threat data beyond normalization.
- Make any decisions about response actions.
- Auto-execute any actions without approval.
"""


def build_threat_ingest_agent(model: str = "gemini-2.5-flash") -> LlmAgent:
    """Build the ThreatIngest LlmAgent."""
    return LlmAgent(
        name="ThreatIngest",
        model=model,
        instruction=SYSTEM_PROMPT,
        description="Normalizes incoming threat forecasts into structured ImpactForecast objects.",
    )
