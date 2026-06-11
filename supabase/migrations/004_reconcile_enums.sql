-- ============================================================================
-- Migration 004: Reconcile enums to the app's vocabulary
--
-- WHY: The app's UI/SSE and lib/types.ts use richer values than the
-- migration-001 enums allow, so inserts the app/runtime make today are
-- rejected and live events/state silently fail to persist.
--
-- WHAT CHANGES:
--   1) event_level: Add tool_call, tool_result, state_transition, handoff
--   2) run_state: Convert from narrow enum to TEXT (open-ended)
--   3) investigation_domain: Convert from narrow enum to TEXT (open-ended)
--
-- ROLLBACK (if needed):
--   1) ALTER TYPE infinity_guardian.event_level — cannot remove values from
--      enums in Postgres, but the added values are harmless.
--   2) To revert runs.state to enum:
--      ALTER TABLE infinity_guardian.runs ALTER COLUMN state TYPE infinity_guardian.run_state
--        USING state::infinity_guardian.run_state;
--   3) To revert domain_hypotheses.domain to enum:
--      ALTER TABLE infinity_guardian.domain_hypotheses ALTER COLUMN domain TYPE
--        infinity_guardian.investigation_domain USING domain::infinity_guardian.investigation_domain;
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1) agent_events.level — extend event_level to cover AgentEventLevel
-- ---------------------------------------------------------------------------
-- The current enum only has: info, warning, error, critical, debug
-- The app writes: tool_call, tool_result, state_transition, handoff
-- (info and error are already valid)

ALTER TYPE infinity_guardian.event_level ADD VALUE IF NOT EXISTS 'tool_call';
ALTER TYPE infinity_guardian.event_level ADD VALUE IF NOT EXISTS 'tool_result';
ALTER TYPE infinity_guardian.event_level ADD VALUE IF NOT EXISTS 'state_transition';
ALTER TYPE infinity_guardian.event_level ADD VALUE IF NOT EXISTS 'handoff';

-- ---------------------------------------------------------------------------
-- 2) runs.state — convert from narrow enum to TEXT
-- ---------------------------------------------------------------------------
-- The Mode1State/Mode2State machines in lib/types.ts have ~18 string values
-- (INCOMING_EVENT_RECEIVED, IMPACT_MODELED, FAN_OUT_ACTIVE,
-- AWAITING_CONSOLIDATED_APPROVAL, RESPONSE_EXECUTING, ...,
-- SEV1_RECEIVED, WAR_ROOM_INSTANTIATED, DOMAIN_FAN_OUT_ACTIVE, SYNTHESIS,
-- REMEDIATION_PROPOSED, AWAITING_APPROVAL, REMEDIATION_EXECUTING,
-- POSTMORTEM_DRAFTING, CLOSED).
--
-- Converting to TEXT is preferred over adding 18+ enum values because:
-- a) The app treats state as open-ended strings
-- b) TEXT is simpler to maintain as state machines evolve
-- c) ALTER TYPE ... ADD VALUE has transaction limitations in some Postgres versions

ALTER TABLE infinity_guardian.runs ALTER COLUMN state DROP DEFAULT;
ALTER TABLE infinity_guardian.runs ALTER COLUMN state TYPE TEXT USING state::TEXT;
ALTER TABLE infinity_guardian.runs ALTER COLUMN state SET DEFAULT 'INCOMING_EVENT_RECEIVED';

-- ---------------------------------------------------------------------------
-- 3) domain_hypotheses.domain — convert from narrow enum to TEXT
-- ---------------------------------------------------------------------------
-- Mode-2 investigators use network/app/infra, but the investigation_domain
-- enum only has mechanical/electrical/process/human_factors/environmental/
-- cyber/supply_chain.

ALTER TABLE infinity_guardian.domain_hypotheses ALTER COLUMN domain DROP DEFAULT;
ALTER TABLE infinity_guardian.domain_hypotheses ALTER COLUMN domain TYPE TEXT USING domain::TEXT;

-- ---------------------------------------------------------------------------
-- 4) Enable Realtime for agent_events and runs
-- ---------------------------------------------------------------------------
-- The SSE endpoint needs INSERT/UPDATE events to broadcast via Supabase Realtime.
-- Add these tables to the supabase_realtime publication if not already members.

DO $$
BEGIN
  -- Check if the publication exists before altering
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    -- Add tables to realtime publication (ignore if already added)
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE infinity_guardian.agent_events;
    EXCEPTION WHEN duplicate_object THEN
      -- Already in publication, skip
      NULL;
    END;

    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE infinity_guardian.runs;
    EXCEPTION WHEN duplicate_object THEN
      -- Already in publication, skip
      NULL;
    END;
  END IF;
END $$;
