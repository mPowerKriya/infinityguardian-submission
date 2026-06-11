-- Demo knowledge sources are war-room shared (visible to all ops roles).
-- run_id must stay NULL so war-room list RPC (KP-10) returns seeds without a run context.
UPDATE infinity_guardian.run_knowledge_sources
SET created_by = NULL,
    run_id = NULL,
    updated_at = NOW()
WHERE metadata->>'demo_seed' = 'true';
