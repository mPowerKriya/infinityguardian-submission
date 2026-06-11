"""
Abstract base class all framework adapters inherit.
Mirrors lib/agent-engine/base-adapter.ts.

Concrete adapters implement execute_crisis_mode / execute_warroom_mode /
execute_governance_mode; the shared dispatch() routes by UPPERCASE mode string.
"""

from __future__ import annotations

import abc
from typing import TYPE_CHECKING, Literal

if TYPE_CHECKING:
    from agents.core.schemas import RunPayload


class BaseOrchestratorAdapter(abc.ABC):
    """
    Abstract base for all framework adapters.

    Constructor accepts:
      - supabase_client: service-role client, schema='infinity_guardian'
      - mcp_registry_url: base URL of the Next.js app serving /api/admin/integrations
      - model: the LLM model id passed through from the dispatch body
    """

    def __init__(
        self,
        supabase_client,
        mcp_registry_url: str = "",
        model: str = "gemini-2.5-pro",
    ):
        self.supabase = supabase_client
        self.mcp_registry_url = mcp_registry_url
        self.model = model

    @abc.abstractmethod
    def get_framework_name(self) -> str:
        """Return the framework id, e.g. 'GOOGLE_ADK'."""

    @abc.abstractmethod
    async def execute_crisis_mode(self, payload: RunPayload) -> None:
        """Execute Mode 1 (Crisis Response) for the given run payload."""

    @abc.abstractmethod
    async def execute_warroom_mode(self, payload: RunPayload) -> None:
        """Execute Mode 2 (War Room Investigation) for the given run payload."""

    @abc.abstractmethod
    async def execute_governance_mode(self, payload: RunPayload) -> None:
        """Execute Mode 3 (Continuous Governance) for the given run payload."""

    async def dispatch(
        self,
        mode: Literal["CRISIS", "WARROOM", "GOVERNANCE"],
        payload: RunPayload,
    ) -> None:
        """Route to the matching execute_*_mode based on UPPERCASE mode from the BFF."""
        handlers = {
            "CRISIS": self.execute_crisis_mode,
            "WARROOM": self.execute_warroom_mode,
            "GOVERNANCE": self.execute_governance_mode,
        }
        handler = handlers.get(mode)
        if handler is None:
            raise ValueError(f"Unknown dispatch mode: {mode!r}")
        await handler(payload)
