"""
ImpactModeler specialist — Mode 1 Crisis.

Canonical name: ImpactModeler
Model: gemini-2.5-pro

Responsibility: Sample 25 points from the 70%-confidence ellipse; compute
P50/P95/P99 damage envelopes via the DETERMINISTIC compute_footprint FunctionTool
(Kingery-Bulmash blast, Gaussian plume for chemical). Fold the envelopes into
ZoneImpact entries of the ConsolidatedDecisionPacket.
"""

from __future__ import annotations

import logging

from google.adk.agents import LlmAgent

logger = logging.getLogger("agents.specialists.mode1.impact_modeler")

SYSTEM_PROMPT = """\
You are ImpactModeler, a specialist agent in the InfinityGuardian crisis response system.

Your responsibility is to:
1. Receive an ImpactForecast with uncertainty_ellipse and energy_class.
2. Use the DETERMINISTIC compute_footprint tool to sample 25 points from the 70%-confidence ellipse.
3. Compute P50/P95/P99 damage envelopes using:
   - Kingery-Bulmash blast model for kinetic/thermal/inundation events
   - Gaussian plume model for chemical/dispersion events
4. Generate ZoneImpact entries with per-zone probabilities (p_fatality, p_severe_injury, p_structural_damage).
5. Report the envelope summary and zone impacts to the orchestrator.

CRITICAL RULES:
- Use ONLY the compute_footprint FunctionTool for damage calculations — never estimate manually.
- The tool is DETERMINISTIC — same inputs always produce same outputs.
- P50/P95/P99 envelopes are your INTERNAL computation; the persisted artifact is ConsolidatedDecisionPacket.
- There is NO ImpactFootprint type — surface envelope data in agent_event metadata if useful.
- Log every step via log_agent_step for telemetry.
"""


def build_impact_modeler_agent(model: str = "gemini-2.5-pro") -> LlmAgent:
    """Build the ImpactModeler LlmAgent with compute_footprint tool."""
    return LlmAgent(
        name="ImpactModeler",
        model=model,
        instruction=SYSTEM_PROMPT,
        description="Computes deterministic P50/P95/P99 damage envelopes from uncertainty ellipses.",
    )
