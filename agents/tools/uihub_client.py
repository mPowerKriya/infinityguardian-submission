"""
UIHub client for live Incident MCP (Phase B).
POST /v1/incidents via JWT from FMINFINITY_API_KEY.
"""

from __future__ import annotations

import logging
import os
import time
from typing import Any

import httpx

logger = logging.getLogger("agents.tools.uihub_client")

_UIHUB_BASE = os.environ.get(
    "FMINFINITY_UIHUB_BASE_URL", "https://dev-api.fminfinityuihub.com"
).rstrip("/")
_token_cache: dict[str, Any] = {"token": None, "expires_at": 0.0}


def _api_key() -> str:
    return os.environ.get("FMINFINITY_API_KEY", "").strip()


def is_uihub_configured() -> bool:
    return bool(_api_key())


def _extract_token(payload: dict[str, Any]) -> str | None:
    data = payload.get("data") if isinstance(payload.get("data"), dict) else payload
    if not isinstance(data, dict):
        return None
    for key in ("access_token", "accessToken", "token"):
        val = data.get(key)
        if isinstance(val, str) and val:
            return val
    return None


async def get_uihub_bearer_token() -> str | None:
    api_key = _api_key()
    if not api_key:
        return None
    if _token_cache["token"] and _token_cache["expires_at"] > time.time() + 60:
        return str(_token_cache["token"])

    body = {
        "api_key": api_key,
        "grant_type": "api_key_credentials",
        "user": {
            "email": os.environ.get(
                "FMINFINITY_UIHUB_USER_EMAIL",
                "infinityguardian-mcp-incident@wisebound-test.com",
            ),
            "pool_id": os.environ.get("FMINFINITY_UIHUB_POOL_ID") or None,
            "tenant_id": os.environ.get("FMINFINITY_UIHUB_TENANT_ID") or None,
        },
        "options": {
            "include_refresh_token": False,
            "token_lifetime_seconds": 3600,
            "include_permissions": True,
        },
    }

    try:
        async with httpx.AsyncClient(timeout=12.0) as client:
            res = await client.post(
                f"{_UIHUB_BASE}/v1/iam/token/generate",
                headers={"Content-Type": "application/json", "X-API-Key": api_key},
                json=body,
            )
            if res.status_code >= 400:
                logger.warning("UIHub JWT exchange failed: HTTP %s", res.status_code)
                return None
            token = _extract_token(res.json())
            if not token:
                return None
            _token_cache["token"] = token
            _token_cache["expires_at"] = time.time() + 54 * 60
            return token
    except httpx.HTTPError as exc:
        logger.warning("UIHub JWT exchange error: %s", exc)
        return None


def _extract_incident_id(payload: dict[str, Any]) -> str | None:
    data = payload.get("data") if isinstance(payload.get("data"), dict) else payload
    if not isinstance(data, dict):
        return None
    for key in ("id", "incident_id", "_id"):
        val = data.get(key)
        if isinstance(val, str) and val:
            return val
    return None


async def create_incident(
    *,
    run_id: str,
    title: str,
    description: str | None = None,
    severity: str = "critical",
) -> dict[str, Any] | None:
    """Create incident via UIHub; returns result dict or None if unconfigured/failed."""
    if not is_uihub_configured():
        return None

    bearer = await get_uihub_bearer_token()
    if not bearer:
        return None

    body: dict[str, Any] = {
        "title": title,
        "description": description or title,
        "severity": severity,
        "impact": "significant" if severity == "critical" else "moderate",
        "category": "operations",
        "source": "infinityguardian",
        "external_ref": run_id,
        "metadata": {"run_id": run_id, "source": "infinityguardian_adk"},
    }
    site_id = os.environ.get("FMINFINITY_UIHUB_SITE_ID", "").strip()
    if site_id:
        body["siteId"] = site_id

    try:
        async with httpx.AsyncClient(timeout=15.0) as client:
            res = await client.post(
                f"{_UIHUB_BASE}/v1/incidents",
                headers={
                    "Authorization": f"Bearer {bearer}",
                    "Content-Type": "application/json",
                },
                json=body,
            )
            payload = res.json() if res.content else {}
            if res.status_code >= 400:
                logger.warning("UIHub create incident failed: HTTP %s %s", res.status_code, payload)
                return {
                    "ok": False,
                    "phase": "live",
                    "error": payload.get("message") or f"HTTP {res.status_code}",
                }
            incident_id = _extract_incident_id(payload if isinstance(payload, dict) else {})
            if not incident_id:
                return {"ok": False, "phase": "live", "error": "missing incident id"}
            tenant_slug = os.environ.get("INFINITYCMD_DEFAULT_TENANT_SLUG", "wisebound-test")
            web_base = os.environ.get("INFINITYCMD_URL", "https://www.infinitycmd.com").rstrip("/")
            external_url = f"{web_base}/{tenant_slug}/incidents/{incident_id}"
            return {
                "ok": True,
                "phase": "live",
                "incident_id": incident_id,
                "external_url": external_url,
                "provider": "uihub",
            }
    except httpx.HTTPError as exc:
        logger.warning("UIHub create incident error: %s", exc)
        return {"ok": False, "phase": "live", "error": str(exc)}
