"""
MCP registry integration — load tools and invoke capabilities (HTTP probe or synthetic).
"""

from __future__ import annotations

import logging
import os
from typing import Any

import httpx

from agents.tools.mcp_loader import LoadedMCPRegistry, load_mcp_tools

logger = logging.getLogger("agents.core.mcp_runtime")


async def load_registry(registry_url: str) -> LoadedMCPRegistry:
    if not registry_url:
        return LoadedMCPRegistry()
    return await load_mcp_tools(registry_url)


async def _invoke_uihub_ticket_create(
    server_name: str,
    endpoint: str,
    capability: str,
    arguments: dict[str, Any],
) -> dict[str, Any] | None:
    """Live UIHub POST /v1/incidents for ticket_create."""
    if capability != "ticket_create":
        return None
    try:
        from agents.tools.uihub_client import create_incident
    except ImportError:
        return None

    run_id = str(arguments.get("run_id") or arguments.get("external_ref") or "")
    title = str(arguments.get("title") or f"SEV1 war room {run_id[:8]}")
    description = arguments.get("description")
    severity = str(arguments.get("severity") or "critical")

    result = await create_incident(
        run_id=run_id or "unknown",
        title=title,
        description=str(description) if description else None,
        severity=severity,
    )
    if result is None:
        return None

    return {
        "ok": bool(result.get("ok")),
        "capability": capability,
        "mcp_server": server_name,
        "provider": "uihub",
        "endpoint": endpoint,
        "phase": result.get("phase", "live"),
        "result": {**arguments, **result},
    }


async def _try_http_invoke(
    server_name: str,
    endpoint: str,
    capability: str,
    arguments: dict[str, Any],
) -> dict[str, Any] | None:
    """Phase B-lite: probe HTTPS MCP bridges; Notion uses integration token when set."""
    if not endpoint.startswith("https://"):
        return None

    provider = "http"
    headers: dict[str, str] = {"Content-Type": "application/json"}

    if "notion.com" in endpoint:
        notion_key = os.environ.get("NOTION_API_KEY", "")
        if not notion_key:
            return None
        headers["Authorization"] = f"Bearer {notion_key}"
        headers["Notion-Version"] = "2022-06-28"
        provider = "notion"

    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            if provider == "notion":
                response = await client.get(
                    f"{endpoint.rstrip('/')}/v1/users/me",
                    headers=headers,
                )
            else:
                response = await client.get(endpoint.rstrip("/"), headers=headers)

            return {
                "ok": response.status_code < 500,
                "capability": capability,
                "mcp_server": server_name,
                "provider": provider,
                "endpoint": endpoint,
                "phase": "http_bridge",
                "http_status": response.status_code,
                "result": {**arguments, "bridge_status": "reachable"},
            }
    except httpx.HTTPError as exc:
        logger.warning("HTTP MCP probe failed for %s: %s", server_name, exc)
        return None


async def invoke_capability(
    registry: LoadedMCPRegistry,
    capability: str,
    arguments: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """
    Invoke an MCP capability: HTTPS bridge probe when configured, else synthetic Phase A.
    """
    server = registry.server_for_capability(capability)
    args = arguments or {}

    if server is None:
        return {
            "ok": False,
            "capability": capability,
            "error": "no_healthy_server",
        }

    if server.provider == "uihub" and capability == "ticket_create":
        uihub_result = await _invoke_uihub_ticket_create(
            server.name,
            server.endpoint,
            capability,
            args,
        )
        if uihub_result is not None:
            return uihub_result

    http_result = await _try_http_invoke(
        server.name,
        server.endpoint,
        capability,
        args,
    )
    if http_result is not None:
        return http_result

    return {
        "ok": True,
        "capability": capability,
        "mcp_server": server.name,
        "provider": server.provider,
        "endpoint": server.endpoint,
        "phase": "synthetic",
        "result": {**args, "status": "synthetic_ok"},
    }
