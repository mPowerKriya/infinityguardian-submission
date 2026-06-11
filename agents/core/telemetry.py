"""
Unified telemetry writer — mirrors lib/agent-engine/telemetry.ts.

Every agent in the Python runtime funnels events through log_agent_step()
so the SSE stream and dashboards render identically regardless of engine.
"""

from __future__ import annotations

import logging
from typing import Any

logger = logging.getLogger("agents.telemetry")

PGRST106_HINT = (
    "Add infinity_guardian to Supabase Dashboard → Settings → API → Exposed schemas, "
    "then wait ~2 minutes for PostgREST reload."
)

_run_telemetry_errors: dict[str, str] = {}


def get_run_telemetry_error(run_id: str) -> str | None:
    return _run_telemetry_errors.get(run_id)


def clear_run_telemetry_error(run_id: str) -> None:
    _run_telemetry_errors.pop(run_id, None)


def _error_message(exc: BaseException | dict[str, Any] | Any) -> str:
    if isinstance(exc, dict):
        return str(exc.get("message") or exc)
    msg = getattr(exc, "message", None)
    if msg:
        return str(msg)
    return str(exc)


def _parse_error_code(exc: BaseException | dict[str, Any] | Any) -> str | None:
    msg = _error_message(exc)
    code = None
    if isinstance(exc, dict):
        code = exc.get("code")
    else:
        code = getattr(exc, "code", None)
    if code == "42501" or "42501" in msg or "permission denied for schema" in msg.lower():
        return "PERMISSION_DENIED"
    if code == "PGRST205" or "PGRST205" in msg:
        return "SCHEMA_CACHE"
    if "PGRST106" in msg or "schema must be one of" in msg or code == "PGRST106":
        return "PGRST106"
    if "schema cache" in msg or "Could not find the table" in msg:
        return "SCHEMA_CACHE"
    return None


def _should_fallback_to_rpc(exc: BaseException | dict[str, Any] | Any) -> bool:
    code = _parse_error_code(exc)
    return code in ("PGRST106", "SCHEMA_CACHE", "PERMISSION_DENIED")


def _result_error(result: Any) -> BaseException | None:
    err = getattr(result, "error", None)
    if not err:
        return None
    if isinstance(err, dict):
        return Exception(_error_message(err))
    return Exception(str(err))


def _insert_event_via_rpc(
    supabase_client,
    row: dict[str, Any],
) -> str | None:
    try:
        result = (
            supabase_client.rpc("insert_agent_event", {"p_payload": row})
            .execute()
        )
        if result.data:
            data = result.data
            if isinstance(data, dict):
                return data.get("id")
            if isinstance(data, list) and len(data) > 0:
                first = data[0]
                if isinstance(first, dict):
                    return first.get("id")
        return None
    except Exception as exc:
        logger.error("RPC insert_agent_event failed: %s", exc)
        return None


def _update_run_via_rpc(
    supabase_client,
    run_id: str,
    patch: dict[str, Any],
) -> bool:
    try:
        result = (
            supabase_client.rpc("update_run", {"p_id": run_id, "p_patch": patch})
            .execute()
        )
        if hasattr(result, "error") and result.error:
            logger.error("RPC update_run failed: %s", result.error)
            return False
        return True
    except Exception as exc:
        logger.error("RPC update_run failed: %s", exc)
        return False


async def log_agent_step(
    supabase_client,
    run_id: str,
    agent: str,
    level: str,
    message: str,
    metadata: dict[str, Any] | None = None,
    signed_receipt_ref: str | None = None,
    framework: str = "GOOGLE_ADK",
) -> str | None:
    try:
        if supabase_client is None:
            logger.debug("agent_event (no-db): %s %s %s", agent, level, message)
            return None

        enriched_metadata = {**(metadata or {}), "framework": framework}
        row = {
            "run_id": run_id,
            "agent": agent,
            "level": level,
            "message": message,
            "metadata": enriched_metadata,
        }
        if signed_receipt_ref:
            row["signed_receipt_ref"] = signed_receipt_ref

        direct_exc: BaseException | None = None
        try:
            result = (
                supabase_client.schema("infinity_guardian")
                .table("agent_events")
                .insert(row)
                .execute()
            )
            direct_exc = _result_error(result)
            if result.data and len(result.data) > 0:
                _run_telemetry_errors.pop(run_id, None)
                return result.data[0].get("id")
        except Exception as caught:
            direct_exc = caught

        if direct_exc is None:
            return None

        if not _should_fallback_to_rpc(direct_exc):
            logger.error("Failed to write agent_event: %s", direct_exc)
            code = _parse_error_code(direct_exc)
            if code:
                _run_telemetry_errors[run_id] = code
            return None

        logger.warning(
            "Direct agent_event write failed (%s), using insert_agent_event RPC",
            direct_exc,
        )
        event_id = _insert_event_via_rpc(supabase_client, row)
        if event_id:
            _run_telemetry_errors.pop(run_id, None)
            return event_id
        code = _parse_error_code(direct_exc) or "INSERT_FAILED"
        _run_telemetry_errors[run_id] = code
        logger.error(
            "Failed to write agent_event (%s): %s — %s",
            code,
            direct_exc,
            PGRST106_HINT if code in ("PGRST106", "SCHEMA_CACHE") else "",
        )
        return None

    except Exception as exc:
        code = _parse_error_code(exc)
        if code:
            _run_telemetry_errors[run_id] = code
        logger.error("Failed to write agent_event: %s", exc)
        return None


async def emit_telemetry_schema_error(
    supabase_client,
    run_id: str,
    framework: str = "GOOGLE_ADK",
) -> None:
    code = get_run_telemetry_error(run_id)
    if code not in (
        "PGRST106",
        "SCHEMA_CACHE",
        "INSERT_FAILED",
        "PGRST205",
        "PERMISSION_DENIED",
    ):
        return
    hint = (
        "Apply migration 015_service_role_schema_grants.sql (GRANT USAGE ON SCHEMA "
        "infinity_guardian TO service_role) or rely on insert_agent_event RPC fallback."
        if code == "PERMISSION_DENIED"
        else PGRST106_HINT
    )
    await log_agent_step(
        supabase_client,
        run_id,
        "Orchestrator",
        "error",
        f"Agent telemetry blocked ({code}): cannot persist agent_events",
        metadata={
            "telemetry_error": code,
            "error_code": code,
            "hint": hint,
            "fix_endpoint": "/api/admin/schema-write-check",
        },
        framework=framework,
    )


async def update_run_state(
    supabase_client,
    run_id: str,
    new_state: str,
    decision_packet: dict[str, Any] | None = None,
    remediation_plan: dict[str, Any] | None = None,
    war_room_url: str | None = None,
) -> bool:
    try:
        if supabase_client is None:
            logger.debug("run_state (no-db): %s -> %s", run_id, new_state)
            return False

        update_data: dict[str, Any] = {"state": new_state}
        if decision_packet is not None:
            update_data["decision_packet"] = decision_packet
        if remediation_plan is not None:
            update_data["remediation_plan"] = remediation_plan
        if war_room_url is not None:
            update_data["war_room_url"] = war_room_url

        try:
            result = (
                supabase_client.schema("infinity_guardian")
                .table("runs")
                .update(update_data)
                .eq("id", run_id)
                .execute()
            )
            if hasattr(result, "error") and result.error:
                raise Exception(str(result.error))
            return True
        except Exception as direct_exc:
            if not _should_fallback_to_rpc(direct_exc):
                logger.error("Failed to update run state: %s", direct_exc)
                return False
            logger.warning(
                "Direct run update failed (%s), using update_run RPC",
                direct_exc,
            )
            ok = _update_run_via_rpc(supabase_client, run_id, update_data)
            if ok:
                _run_telemetry_errors.pop(run_id, None)
                return True
            code = _parse_error_code(direct_exc) or "UPDATE_FAILED"
            _run_telemetry_errors[run_id] = code
            logger.error("Failed to update run state (%s): %s", code, direct_exc)
            return False

    except Exception as exc:
        code = _parse_error_code(exc)
        if code:
            _run_telemetry_errors[run_id] = code
        logger.error("Failed to update run state for %s: %s", run_id, exc)
        return False
