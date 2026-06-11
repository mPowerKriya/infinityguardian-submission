"""
Environment configuration loader — uses pydantic-settings for validation.

Reads from the ROOT .env file (../. env relative to agents/) so you only
maintain ONE env file for both Next.js and Python.

Fails fast on missing required vars, logs warnings for optional ones.
Builds the Supabase client with service-role key + schema='infinity_guardian'.
"""

from __future__ import annotations

import logging
import os
from pathlib import Path

from pydantic import Field, model_validator
from pydantic_settings import BaseSettings

logger = logging.getLogger("agents.config")


class AgentConfig(BaseSettings):
    """Agent runtime configuration — loaded from environment / .env file."""

    # Supabase (service-role — the runtime writes telemetry directly)
    # Accepts both SUPABASE_URL (root .env) and the same name
    supabase_url: str
    supabase_service_role_key: str

    # Agent MCP Registry (base URL of the Next.js app)
    # Defaults to http://localhost:3000 (same as NEXT_PUBLIC_APP_URL)
    agent_mcp_registry_url: str = "http://localhost:3000"

    # Optional bearer token the BFF sends
    agent_runtime_api_key: str | None = None

    # Google Cloud
    google_cloud_project: str
    google_cloud_location: str = "us-central1"
    google_genai_use_vertexai: bool = True

    # Audit signing — accepts EITHER:
    #   a) Full path: AUDIT_KMS_KEY_NAME
    #   b) Individual parts from root .env: GOOGLE_KMS_KEYRING, GOOGLE_KMS_KEY, GOOGLE_KMS_KEY_VERSION
    audit_kms_key_name: str | None = None
    audit_gcs_bucket: str | None = None

    # Root .env individual KMS parts (used to compose audit_kms_key_name)
    google_kms_keyring: str | None = None
    google_kms_key: str | None = None
    google_kms_key_version: str | None = None
    google_audit_bucket: str | None = None

    # Default LLM model
    adk_model: str = "gemini-2.5-pro"

    # Live ADK LlmAgent execution (default OFF — stub path for zero regression)
    adk_llm_execution: bool = False
    adk_llm_execution_modes: str = "warroom"
    adk_llm_fallback_stub: bool = True
    adk_llm_timeout_s: int = 90

    # Schema (from root .env SUPABASE_DB_SCHEMA)
    supabase_schema: str = Field(
        default="infinity_guardian",
        validation_alias="SUPABASE_DB_SCHEMA",
    )

    # Runtime limits
    agent_run_timeout_s: int = 60
    agent_max_concurrent_runs: int = 10

    @model_validator(mode="after")
    def compose_kms_and_bucket(self) -> "AgentConfig":
        """
        If audit_kms_key_name isn't set directly, compose it from the
        root .env individual fields (GOOGLE_KMS_KEYRING, GOOGLE_KMS_KEY,
        GOOGLE_KMS_KEY_VERSION).
        """
        if not self.audit_kms_key_name and self.google_kms_keyring and self.google_kms_key:
            version = self.google_kms_key_version or "1"
            location = self.google_cloud_location or "global"
            # Check if keyring was at global location (the existing key is at global)
            self.audit_kms_key_name = (
                f"projects/{self.google_cloud_project}"
                f"/locations/global"
                f"/keyRings/{self.google_kms_keyring}"
                f"/cryptoKeys/{self.google_kms_key}"
                f"/cryptoKeyVersions/{version}"
            )

        if not self.audit_gcs_bucket and self.google_audit_bucket:
            self.audit_gcs_bucket = self.google_audit_bucket

        return self

    class Config:
        # Look for .env in multiple locations (agents/.env first, then root .env)
        env_file = (
            ".env",
            str(Path(__file__).resolve().parent.parent / ".env"),
        )
        env_file_encoding = "utf-8"
        extra = "ignore"  # Ignore vars that don't map to fields (NEXT_PUBLIC_*, etc.)


def is_adk_llm_execution_enabled(cfg: AgentConfig, mode: str) -> bool:
    """Return True when live LlmAgent execution is enabled for the given mode."""
    if not cfg.adk_llm_execution:
        return False
    allowed = {m.strip().lower() for m in cfg.adk_llm_execution_modes.split(",") if m.strip()}
    mode_key = mode.strip().lower()
    aliases = {mode_key}
    if mode_key in ("commander", "mode2", "warroom"):
        aliases.update({"warroom", "commander", "mode2"})
    return bool(allowed & aliases)


def load_config() -> AgentConfig:
    """Load config with startup validation."""
    try:
        cfg = AgentConfig()
        logger.info(
            "Config loaded: project=%s, model=%s, schema=%s",
            cfg.google_cloud_project,
            cfg.adk_model,
            cfg.supabase_schema,
        )

        if cfg.audit_kms_key_name:
            logger.info("KMS key: %s", cfg.audit_kms_key_name)
        else:
            logger.warning("No KMS key configured — audit signing will use placeholder signatures")

        if cfg.audit_gcs_bucket:
            logger.info("GCS bucket: %s", cfg.audit_gcs_bucket)
        else:
            logger.warning("No GCS bucket configured — receipts will not be stored in GCS")

        if not cfg.agent_runtime_api_key:
            logger.warning(
                "AGENT_RUNTIME_API_KEY not set — dispatch rejects unless ALLOW_UNAUTH_AGENT_RUNTIME=true",
            )

        return cfg

    except Exception as exc:
        logger.error("Config validation failed: %s", exc)
        raise


def build_supabase_client(cfg: AgentConfig):
    """Build a Supabase client with service-role key and schema='infinity_guardian'."""
    try:
        from supabase import create_client

        client = create_client(cfg.supabase_url, cfg.supabase_service_role_key)
        return client

    except Exception as exc:
        logger.error("Failed to create Supabase client: %s", exc)
        return None
