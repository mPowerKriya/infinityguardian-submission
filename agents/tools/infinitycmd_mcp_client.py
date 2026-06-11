"""
InfinityCMD MCP client — legacy auth POST /tools/execute for ADK / Cloud Run.
Hybrid with UIHub: use when INFINITYCMD_MCP_SERVER_TOKEN is set.
"""

from __future__ import annotations

import logging
import os
from typing import Any

import httpx

logger = logging.getLogger("agents.tools.infinitycmd_mcp_client")

_DEFAULT_MCP_URL = "https://mcp-server.infinitycmd.com"
_DEFAULT_PLATFORM_URL = "https://www.infinitycmd.com"


def _mcp_base_url() -> str:
    return (
        os.environ.get("INFINITYCMD_MCP_SERVER_URL", "").strip()
        or os.environ.get("MCP_SERVER_URL", "").strip()
        or _DEFAULT_MCP_URL
    ).rstrip("/")


def _mcp_token() -> str | None:
    token = (
        os.environ.get("INFINITYCMD_MCP_SERVER_TOKEN", "").strip()
        or os.environ.get("MCP_SERVER_TOKEN", "").strip()
        or os.environ.get("INFINITYCMD_MCP_TOKEN", "").strip()
    )
    return token or None


def _tenant_slug() -> str:
    return (
        os.environ.get("INFINITYCMD_DEFAULT_TENANT_SLUG", "").strip()
        or os.environ.get("E2E_TENANT_SLUG", "").strip()
        or "wisebound-test"
    )


def _web_base() -> str:
    return (
        os.environ.get("INFINITYCMD_URL", "").strip()
        or os.environ.get("NEXT_PUBLIC_INFINITYCMD_WEB_BASE_URL", "").strip()
        or _DEFAULT_PLATFORM_URL
    ).rstrip("/")


def is_mcp_ops_configured() -> bool:
    token = _mcp_token()
    return bool(token and len(token) >= 32)


def _incident_backend() -> str:
    return (
        os.environ.get("INFINITYCMD_INCIDENT_BACKEND", "").strip().lower()
        or os.environ.get("INFINITYCMD_OPS_DEFAULT_BACKEND", "").strip().lower()
        or "hybrid"
    )


def should_try_mcp_for_incident() -> bool:
    backend = _incident_backend()
    return backend in ("mcp", "hybrid") and is_mcp_ops_configured()


def _extract_record_id(payload: Any) -> str | None:
    if not isinstance(payload, dict):
        return None
    data = payload.get("data") if isinstance(payload.get("data"), dict) else payload
    if not isinstance(data, dict):
        return None
    for key in ("id", "incident_id", "incidentId"):
        val = data.get(key)
        if isinstance(val, str) and val:
            return val
    val = payload.get("id")
    return val if isinstance(val, str) and val else None


def _build_external_url(record_id: str, entity: str = "incidents") -> str:
    slug = _tenant_slug()
    return f"{_web_base()}/{slug}/{entity}/{record_id}"


async def execute_mcp_tool(
    tool: str,
    parameters: dict[str, Any] | None = None,
    *,
    tenant_slug: str | None = None,
) -> dict[str, Any]:
    token = _mcp_token()
    if not token:
        return {"ok": False, "error": "INFINITYCMD_MCP_SERVER_TOKEN not configured"}

    slug = tenant_slug or _tenant_slug()
    body = {
        "tool": tool,
        "parameters": parameters or {},
        "context": {"tenantId": slug},
    }

    try:
        async with httpx.AsyncClient(timeout=20.0) as client:
            res = await client.post(
                f"{_mcp_base_url()}/tools/execute",
                headers={
                    "Authorization": f"Bearer {token}",
                    "Content-Type": "application/json",
                    "Accept": "application/json",
                    "x-tenant-id": slug,
                },
                json=body,
            )
            payload = res.json() if res.content else {}
            if res.status_code >= 400:
                err = (
                    payload.get("message")
                    if isinstance(payload, dict)
                    else None
                ) or f"HTTP {res.status_code}"
                return {"ok": False, "error": str(err), "status": res.status_code}
            if isinstance(payload, dict) and payload.get("success") is False:
                err = payload.get("message") or payload.get("error") or "MCP tool failed"
                return {"ok": False, "error": str(err)}
            return {"ok": True, "data": payload, "raw": payload}
    except httpx.HTTPError as exc:
        logger.warning("MCP execute error: %s", exc)
        return {"ok": False, "error": str(exc)}


async def create_incident_via_mcp(
    *,
    run_id: str,
    title: str,
    description: str | None = None,
    severity: str = "critical",
) -> dict[str, Any] | None:
    if not should_try_mcp_for_incident():
        return None

    result = await execute_mcp_tool(
        "create_incident",
        {
            "title": title,
            "description": description or title,
            "severity": severity,
            "source": "infinityguardian",
            "external_ref": run_id,
            "metadata": {"run_id": run_id, "source": "infinityguardian_adk"},
        },
    )
    if not result.get("ok"):
        return {
            "ok": False,
            "phase": "C_mcp_live",
            "provider": "infinitycmd_mcp",
            "backend": "mcp",
            "error": result.get("error", "MCP create_incident failed"),
        }

    raw = result.get("raw")
    record_id = _extract_record_id(raw if isinstance(raw, dict) else result.get("data"))
    if not record_id:
        return {
            "ok": False,
            "phase": "C_mcp_live",
            "provider": "infinitycmd_mcp",
            "backend": "mcp",
            "error": "missing incident id",
        }

    return {
        "ok": True,
        "phase": "C_mcp_live",
        "incident_id": record_id,
        "external_url": _build_external_url(record_id),
        "provider": "infinitycmd_mcp",
        "backend": "mcp",
    }


async def get_run_metadata_field(
    supabase_client,
    run_id: str,
    field: str,
) -> str | None:
    if supabase_client is None:
        return None
    try:
        result = (
            supabase_client.schema("infinity_guardian")
            .table("runs")
            .select("metadata")
            .eq("id", run_id)
            .maybe_single()
            .execute()
        )
        row = result.data if hasattr(result, "data") else None
        if not isinstance(row, dict):
            return None
        meta = row.get("metadata")
        if not isinstance(meta, dict):
            return None
        val = meta.get(field)
        return val if isinstance(val, str) and val.strip() else None
    except Exception as exc:
        logger.debug("get_run_metadata_field failed: %s", exc)
        return None
