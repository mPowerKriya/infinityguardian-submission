-- ============================================================================
-- Migration 003: Create system_orchestrator_config table
-- The app (lib/agent-engine/config.ts) reads/writes this table.
-- It MUST be in the infinity_guardian schema (the app's server client pins
-- db.schema there) — an unqualified public table will not be found.
-- ============================================================================

-- Framework enum (optional; TEXT + CHECK would also work)
DO $$ BEGIN
  CREATE TYPE infinity_guardian.agent_framework_enum AS ENUM
    ('GOOGLE_ADK','LANGGRAPH','OPENAI_AGENTS_SDK','CLAUDE_AGENT_SDK');
EXCEPTION WHEN duplicate_object THEN null; END $$;

CREATE TABLE IF NOT EXISTS infinity_guardian.system_orchestrator_config (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  active_framework infinity_guardian.agent_framework_enum NOT NULL DEFAULT 'GOOGLE_ADK',
  model            TEXT NOT NULL DEFAULT 'gemini-2.5-pro',
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_by       UUID REFERENCES auth.users(id) ON DELETE SET NULL
);

-- Append-only history: the app reads the latest row by updated_at,
-- giving a free rewire audit trail.
INSERT INTO infinity_guardian.system_orchestrator_config (active_framework, model)
VALUES ('GOOGLE_ADK', 'gemini-2.5-pro');

-- RLS (matches repo convention: authenticated read; admin write is also
-- enforced server-side via requireRole(['admin']) in PUT /api/admin/orchestrator)
ALTER TABLE infinity_guardian.system_orchestrator_config ENABLE ROW LEVEL SECURITY;

CREATE POLICY "authenticated_read_orchestrator_config"
  ON infinity_guardian.system_orchestrator_config FOR SELECT TO authenticated USING (true);

CREATE POLICY "authenticated_write_orchestrator_config"
  ON infinity_guardian.system_orchestrator_config FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- Grant permissions (matches 001 convention)
GRANT ALL ON infinity_guardian.system_orchestrator_config TO authenticated;

-- Auto-update updated_at trigger (reuses existing function from 001)
CREATE TRIGGER tr_orchestrator_config_updated_at
  BEFORE UPDATE ON infinity_guardian.system_orchestrator_config
  FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
