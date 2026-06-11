"""
FastAPI entrypoint — the agent runtime the Next.js BFF dispatches to.

Serves:
  POST /api/v1/agent/run   — the unified dispatch endpoint
  GET  /api/v1/agent/health — health check
  GET  /api/v1/agent/config — current orchestrator config

The request contract MUST match exactly what lib/agent-engine/base-adapter.ts sends.
"""

from __future__ import annotations

import asyncio
import logging
import os
from typing import Any

from fastapi import BackgroundTasks, FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import PlainTextResponse

from agents.core.schemas import RunRequest

logger = logging.getLogger("agents.main")

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(name)s] %(levelname)s: %(message)s",
)

app = FastAPI(
    title="InfinityGuardian Agent Runtime",
    version="0.1.0",
    description="Python ADK agent mesh — the runtime the Next.js BFF dispatches to.",
)

# CORS for local dev
app.add_middleware(
    CORSMiddleware,
    allow_origins=[os.environ.get("NEXT_PUBLIC_APP_URL", "http://localhost:3000")],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------------------------------------------------------------------------
# Lazy-loaded singletons (avoid import-time failures when env is missing)
# ---------------------------------------------------------------------------

_config = None
_supabase = None


def _get_config():
    global _config
    if _config is None:
        try:
            from agents.config import load_config
            _config = load_config()
        except Exception as exc:
            logger.warning("Config load failed (running in demo mode): %s", exc)
    return _config


def _resolve_runtime_api_key() -> str | None:
    """Cloud Run / platform env must override any .env baked into the container."""
    raw = os.environ.get("AGENT_RUNTIME_API_KEY")
    if raw and str(raw).strip():
        return str(raw).strip()
    cfg = _get_config()
    if cfg and cfg.agent_runtime_api_key:
        return str(cfg.agent_runtime_api_key).strip()
    return None


def _get_supabase():
    global _supabase
    if _supabase is None:
        cfg = _get_config()
        if cfg:
            try:
                from agents.config import build_supabase_client
                _supabase = build_supabase_client(cfg)
            except Exception as exc:
                logger.warning("Supabase client creation failed: %s", exc)
    return _supabase


# ---------------------------------------------------------------------------
# Runtime factory
# ---------------------------------------------------------------------------


async def get_active_orchestrator(body: RunRequest):
    """
    Resolve the adapter. Prefers the framework/model the BFF already sent;
    falls back to the DB config row.
    """
    from agents.frameworks.google_adk import GoogleADKAdapter
    from agents.tools.audit_scribe import AuditScribe

    cfg = _get_config()
    supabase = _get_supabase()

    framework = body.framework
    model = body.model

    # If framework not specified, try DB config
    if not framework and supabase:
        try:
            result = (
                supabase.schema("infinity_guardian")
                .table("system_orchestrator_config")
                .select("active_framework, model")
                .order("updated_at", desc=True)
                .limit(1)
                .maybe_single()
                .execute()
            )
            if result.data:
                framework = result.data.get("active_framework", "GOOGLE_ADK")
                model = model or result.data.get("model")
        except Exception as exc:
            logger.warning("Config table read failed: %s", exc)

    framework = framework or "GOOGLE_ADK"
    model = model or (cfg.adk_model if cfg else os.environ.get("ADK_MODEL", "gemini-2.5-pro"))

    # Build audit scribe
    audit_scribe = None
    if cfg:
        audit_scribe = AuditScribe(
            kms_key_name=cfg.audit_kms_key_name,
            gcs_bucket=cfg.audit_gcs_bucket,
            supabase_client=supabase,
        )

    # Adapter registry (future: LANGGRAPH, OPENAI_AGENTS_SDK, CLAUDE_AGENT_SDK)
    adapters = {
        "GOOGLE_ADK": GoogleADKAdapter,
    }

    adapter_cls = adapters.get(framework, GoogleADKAdapter)
    return adapter_cls(
        model=model,
        mcp_registry_url=cfg.agent_mcp_registry_url if cfg else os.environ.get("AGENT_MCP_REGISTRY_URL", ""),
        supabase_client=supabase,
        audit_scribe=audit_scribe,
        agent_config=cfg,
    )


# ---------------------------------------------------------------------------
# Background task runner
# ---------------------------------------------------------------------------


async def _run_agent(adapter, mode: str, payload):
    """Execute the agent run in the background."""
    try:
        await adapter.dispatch(mode, payload)
    except Exception as exc:
        logger.error("Background agent run failed (run_id=%s): %s", payload.run_id, exc)
        # Try to log the error to telemetry
        try:
            from agents.core.telemetry import log_agent_step
            await log_agent_step(
                _get_supabase(), payload.run_id, "Orchestrator", "error",
                f"Agent run failed: {exc}",
            )
        except Exception:
            pass


# ---------------------------------------------------------------------------
# Routes
# ---------------------------------------------------------------------------


@app.post("/api/v1/agent/run")
async def dispatch_run(request: Request, background_tasks: BackgroundTasks):
    """
    POST /api/v1/agent/run — unified dispatch endpoint.

    Request body (flat fields; mode is UPPERCASE):
      { run_id, mode: "CRISIS"|"WARROOM"|"GOVERNANCE", framework, model?,
        scenario_id?, facility_id?, forecast_id?, parameters: {} }

    Optional auth: Authorization: Bearer <AGENT_RUNTIME_API_KEY>
    """
    # Auth check — platform env (Cloud Run / Vercel) wins over pydantic .env file in image
    expected_key = _resolve_runtime_api_key()

    if not expected_key:
        allow_dev = os.environ.get("ALLOW_UNAUTH_AGENT_RUNTIME", "").lower() == "true"
        if not allow_dev:
            raise HTTPException(
                status_code=503,
                detail="Agent runtime API key not configured",
            )
    else:
        expected_key = str(expected_key).strip()
        auth_header = request.headers.get("Authorization", "")
        token = ""
        if auth_header.lower().startswith("bearer "):
            token = auth_header[7:].strip()
        if token != expected_key:
            raise HTTPException(status_code=401, detail="Invalid or missing API key")

    # Parse body
    body_json = await request.json()
    try:
        body = RunRequest(**body_json)
    except Exception as exc:
        raise HTTPException(status_code=422, detail=f"Invalid request body: {exc}")

    # Auth-only probe from BFF admin check — do not start a real agent run
    if body.parameters.get("probe") is True:
        return {
            "status": "dispatched",
            "probe": True,
            "run_id": body.run_id,
            "framework": body.framework or "GOOGLE_ADK",
        }

    try:
        adapter = await get_active_orchestrator(body)
    except Exception as exc:
        logger.exception("get_active_orchestrator failed")
        raise HTTPException(
            status_code=503,
            detail=f"orchestrator init failed: {exc}",
        ) from exc

    # Convert to internal payload
    payload = body.to_run_payload()

    # Dispatch in background
    background_tasks.add_task(_run_agent, adapter, body.mode, payload)

    return {
        "status": "dispatched",
        "run_id": body.run_id,
        "framework": body.framework or "GOOGLE_ADK",
    }


@app.get("/api/v1/agent/health")
async def health_check():
    """GET /api/v1/agent/health → { status, framework, model }"""
    cfg = _get_config()
    from agents.config import is_adk_llm_execution_enabled

    return {
        "status": "ok",
        "framework": "GOOGLE_ADK",
        "model": cfg.adk_model if cfg else os.environ.get("ADK_MODEL", "gemini-2.5-pro"),
        "adk_llm_execution": cfg.adk_llm_execution if cfg else False,
        "adk_llm_execution_modes": cfg.adk_llm_execution_modes if cfg else "warroom",
        "adk_llm_fallback_stub": cfg.adk_llm_fallback_stub if cfg else True,
        "adk_llm_warroom_enabled": is_adk_llm_execution_enabled(cfg, "warroom") if cfg else False,
    }


@app.get("/api/v1/agent/pubkey")
async def get_pubkey():
    """Return the audit signing public key PEM for receipt verification."""
    cfg = _get_config()
    if not cfg or not cfg.audit_kms_key_name:
        raise HTTPException(status_code=503, detail="KMS not configured")

    from agents.tools.audit_scribe import AuditScribe

    scribe = AuditScribe(
        kms_key_name=cfg.audit_kms_key_name,
        gcs_bucket=cfg.audit_gcs_bucket or "",
        supabase_client=_get_supabase(),
    )
    pem = scribe.get_public_key()
    if pem in ("KMS_UNAVAILABLE", "KMS_ERROR"):
        raise HTTPException(status_code=503, detail=pem)
    return PlainTextResponse(pem)


@app.get("/api/v1/agent/config")
async def get_config():
    """GET /api/v1/agent/config → current orchestrator config row."""
    supabase = _get_supabase()
    if supabase:
        try:
            result = (
                supabase.schema("infinity_guardian")
                .table("system_orchestrator_config")
                .select("*")
                .order("updated_at", desc=True)
                .limit(1)
                .maybe_single()
                .execute()
            )
            if result.data:
                return result.data
        except Exception as exc:
            logger.warning("Config read failed: %s", exc)

    cfg = _get_config()
    return {
        "active_framework": "GOOGLE_ADK",
        "model": cfg.adk_model if cfg else "gemini-2.5-pro",
    }
