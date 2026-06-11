-- Scoped Operations Hub resume lookup (avoids list_runs + app-side filter).

CREATE OR REPLACE FUNCTION public.get_resumable_operations_run(
  p_war_room_id text,
  p_initiated_by text DEFAULT NULL,
  p_initiated_by_alt text DEFAULT NULL,
  p_as_admin boolean DEFAULT false
)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(r.*)
  FROM infinity_guardian.runs r
  WHERE r.mode::text = 'warroom'
    AND COALESCE(r.metadata->>'operations_hub', 'false') = 'true'
    AND (
      r.metadata->>'war_room_id' = p_war_room_id
      OR r.metadata->'run_draft'->>'war_room_id' = p_war_room_id
    )
    AND (
      CASE
        WHEN COALESCE(r.metadata->>'run_status', '') = 'analyzing'
          AND (
            COALESCE(r.metadata->'run_draft'->>'status', '') = 'scenarios_ready'
            OR jsonb_array_length(COALESCE(r.metadata->'run_draft'->'lenses', '[]'::jsonb)) > 0
          )
        THEN 'scenarios_ready'
        ELSE COALESCE(
          NULLIF(r.metadata->>'run_status', ''),
          NULLIF(r.metadata->'run_draft'->>'status', ''),
          CASE
            WHEN jsonb_array_length(COALESCE(r.metadata->'run_draft'->'lenses', '[]'::jsonb)) > 0
            THEN 'scenarios_ready'
            ELSE ''
          END
        )
      END
    ) IN ('paused', 'analyzing', 'scenarios_ready', 'investigating')
    AND (
      p_as_admin
      OR lower(COALESCE(r.metadata->>'initiated_by', '')) = lower(COALESCE(p_initiated_by, ''))
      OR lower(COALESCE(r.metadata->>'initiated_by', '')) = lower(COALESCE(p_initiated_by_alt, ''))
    )
  ORDER BY r.updated_at DESC NULLS LAST, r.created_at DESC
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public.get_resumable_operations_run(text, text, text, boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_resumable_operations_run(text, text, text, boolean) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_resumable_operations_run(text, text, text, boolean) TO authenticated;

NOTIFY pgrst, 'reload schema';
