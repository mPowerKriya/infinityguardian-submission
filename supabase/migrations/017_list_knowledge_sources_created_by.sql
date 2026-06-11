-- Fix PostgREST RPC signature: app v0.5.7 passes p_created_by (4-arg overload).
-- Production had 3-arg list_knowledge_sources from partial 016 apply.

DROP FUNCTION IF EXISTS public.list_knowledge_sources(uuid, uuid, uuid[]);

CREATE OR REPLACE FUNCTION public.list_knowledge_sources(
  p_run_id uuid DEFAULT NULL,
  p_war_room_id uuid DEFAULT NULL,
  p_ids uuid[] DEFAULT NULL,
  p_created_by text DEFAULT NULL
)
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(s.*)
  FROM infinity_guardian.run_knowledge_sources s
  WHERE
    (p_ids IS NOT NULL AND s.id = ANY(p_ids))
    OR (
      p_ids IS NULL
      AND (
        (p_run_id IS NOT NULL AND s.run_id = p_run_id)
        OR (
          p_run_id IS NULL
          AND p_war_room_id IS NOT NULL
          AND s.war_room_id = p_war_room_id
          AND s.run_id IS NULL
          AND (p_created_by IS NULL OR s.created_by = p_created_by)
        )
      )
    )
  ORDER BY s.created_at ASC;
$$;

REVOKE ALL ON FUNCTION public.list_knowledge_sources(uuid, uuid, uuid[], text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.list_knowledge_sources(uuid, uuid, uuid[], text) TO service_role;
GRANT EXECUTE ON FUNCTION public.list_knowledge_sources(uuid, uuid, uuid[], text) TO authenticated;

NOTIFY pgrst, 'reload schema';
