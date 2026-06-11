"""
Hybrid InfinityCMD ops router for ADK — MCP primary, UIHub fallback.
"""

from __future__ import annotations

from typing import Any

from agents.tools.infinitycmd_mcp_client import (
    create_incident_via_mcp,
    get_run_metadata_field,
    should_try_mcp_for_incident,
)
from agents.tools.uihub_client import create_incident as create_incident_via_uihub
from agents.tools.uihub_client import is_uihub_configured


async def create_operational_incident(
    supabase_client,
    *,
    run_id: str,
    title: str,
    description: str | None = None,
    severity: str = "critical",
) -> dict[str, Any] | None:
    """Create incident unless runs.metadata already has infinitycmd_incident_url."""
    existing_url = await get_run_metadata_field(
        supabase_client, run_id, "infinitycmd_incident_url"
    )
    if existing_url:
        existing_id = await get_run_metadata_field(
            supabase_client, run_id, "infinitycmd_incident_id"
        )
        return {
            "ok": True,
            "skipped": True,
            "phase": "dedup",
            "incident_id": existing_id,
            "external_url": existing_url,
            "provider": "existing_metadata",
            "backend": "dedup",
        }

    mcp_result: dict[str, Any] | None = None
    if should_try_mcp_for_incident():
        mcp_result = await create_incident_via_mcp(
            run_id=run_id,
            title=title,
            description=description,
            severity=severity,
        )
        if mcp_result and mcp_result.get("ok"):
            return mcp_result
        import os

        backend = (
            os.environ.get("INFINITYCMD_INCIDENT_BACKEND", "").strip().lower()
            or os.environ.get("INFINITYCMD_OPS_DEFAULT_BACKEND", "").strip().lower()
            or "hybrid"
        )
        if backend == "mcp":
            return mcp_result

    if is_uihub_configured():
        return await create_incident_via_uihub(
            run_id=run_id,
            title=title,
            description=description,
            severity=severity,
        )

    return mcp_result
