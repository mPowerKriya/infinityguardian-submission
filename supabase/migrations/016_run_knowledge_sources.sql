-- Run Knowledge Pack sources (NotebookLM hybrid / grounded corpus per run)

DO $$ BEGIN
  CREATE TYPE infinity_guardian.knowledge_source_type AS ENUM (
    'url', 'file', 'notebooklm', 'playbook'
  );
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE infinity_guardian.knowledge_source_status AS ENUM (
    'queued', 'ingesting', 'ready', 'failed'
  );
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS infinity_guardian.run_knowledge_sources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  run_id UUID REFERENCES infinity_guardian.runs(id) ON DELETE CASCADE,
  war_room_id UUID REFERENCES infinity_guardian.war_room_definitions(id) ON DELETE SET NULL,
  tenant_id UUID,
  source_type infinity_guardian.knowledge_source_type NOT NULL DEFAULT 'url',
  uri TEXT,
  filename TEXT,
  content_text TEXT,
  summary TEXT,
  status infinity_guardian.knowledge_source_status NOT NULL DEFAULT 'queued',
  citation_label TEXT,
  metadata JSONB DEFAULT '{}'::jsonb,
  created_by TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_run_knowledge_sources_run_id
  ON infinity_guardian.run_knowledge_sources (run_id);
CREATE INDEX IF NOT EXISTS idx_run_knowledge_sources_war_room
  ON infinity_guardian.run_knowledge_sources (war_room_id) WHERE war_room_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_run_knowledge_sources_status
  ON infinity_guardian.run_knowledge_sources (status);

ALTER TABLE infinity_guardian.run_knowledge_sources ENABLE ROW LEVEL SECURITY;

CREATE POLICY "authenticated_read_knowledge_sources"
  ON infinity_guardian.run_knowledge_sources FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_write_knowledge_sources"
  ON infinity_guardian.run_knowledge_sources FOR ALL TO authenticated USING (true) WITH CHECK (true);

GRANT ALL ON infinity_guardian.run_knowledge_sources TO authenticated;

CREATE TRIGGER tr_run_knowledge_sources_updated_at
  BEFORE UPDATE ON infinity_guardian.run_knowledge_sources
  FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();

-- NotebookLM Enterprise integration seed
INSERT INTO infinity_guardian.integrations (name, type, enabled, health_status, config)
SELECT
  'NotebookLM Enterprise',
  'knowledge_base',
  false,
  'unknown',
  '{"provider":"notebooklm_enterprise","tier":"enterprise","docs":"https://docs.cloud.google.com/gemini/enterprise/notebooklm-enterprise/docs/api-notebooks"}'::jsonb
WHERE NOT EXISTS (
  SELECT 1 FROM infinity_guardian.integrations i WHERE i.name = 'NotebookLM Enterprise'
);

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

CREATE OR REPLACE FUNCTION public.upsert_knowledge_source(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.run_knowledge_sources;
  v_id uuid;
BEGIN
  v_id := NULLIF(p_payload->>'id', '')::uuid;
  IF v_id IS NOT NULL THEN
    UPDATE infinity_guardian.run_knowledge_sources SET
      run_id = COALESCE(NULLIF(p_payload->>'run_id', '')::uuid, run_id),
      war_room_id = COALESCE(NULLIF(p_payload->>'war_room_id', '')::uuid, war_room_id),
      source_type = COALESCE((p_payload->>'source_type')::infinity_guardian.knowledge_source_type, source_type),
      uri = COALESCE(p_payload->>'uri', uri),
      filename = COALESCE(p_payload->>'filename', filename),
      content_text = COALESCE(p_payload->>'content_text', content_text),
      summary = COALESCE(p_payload->>'summary', summary),
      status = COALESCE((p_payload->>'status')::infinity_guardian.knowledge_source_status, status),
      citation_label = COALESCE(p_payload->>'citation_label', citation_label),
      metadata = COALESCE(metadata, '{}'::jsonb) || COALESCE(p_payload->'metadata', '{}'::jsonb),
      created_by = COALESCE(p_payload->>'created_by', created_by)
    WHERE id = v_id
    RETURNING * INTO result;
  ELSE
    INSERT INTO infinity_guardian.run_knowledge_sources (
      run_id, war_room_id, tenant_id, source_type, uri, filename,
      content_text, summary, status, citation_label, metadata, created_by
    ) VALUES (
      NULLIF(p_payload->>'run_id', '')::uuid,
      NULLIF(p_payload->>'war_room_id', '')::uuid,
      NULLIF(p_payload->>'tenant_id', '')::uuid,
      COALESCE((p_payload->>'source_type')::infinity_guardian.knowledge_source_type, 'url'),
      p_payload->>'uri',
      p_payload->>'filename',
      p_payload->>'content_text',
      p_payload->>'summary',
      COALESCE((p_payload->>'status')::infinity_guardian.knowledge_source_status, 'queued'),
      p_payload->>'citation_label',
      COALESCE(p_payload->'metadata', '{}'::jsonb),
      p_payload->>'created_by'
    )
    RETURNING * INTO result;
  END IF;
  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.update_knowledge_source_status(
  p_id uuid,
  p_status text,
  p_content_text text DEFAULT NULL,
  p_summary text DEFAULT NULL,
  p_metadata jsonb DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.run_knowledge_sources;
BEGIN
  UPDATE infinity_guardian.run_knowledge_sources SET
    status = p_status::infinity_guardian.knowledge_source_status,
    content_text = COALESCE(p_content_text, content_text),
    summary = COALESCE(p_summary, summary),
    metadata = CASE
      WHEN p_metadata IS NULL THEN metadata
      ELSE COALESCE(metadata, '{}'::jsonb) || p_metadata
    END
  WHERE id = p_id
  RETURNING * INTO result;
  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.delete_knowledge_source(p_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
BEGIN
  DELETE FROM infinity_guardian.run_knowledge_sources WHERE id = p_id;
  RETURN FOUND;
END;
$$;

CREATE OR REPLACE FUNCTION public.attach_knowledge_sources_to_run(
  p_run_id uuid,
  p_war_room_id uuid DEFAULT NULL,
  p_created_by text DEFAULT NULL
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  updated_count integer;
BEGIN
  UPDATE infinity_guardian.run_knowledge_sources
  SET run_id = p_run_id
  WHERE run_id IS NULL
    AND (p_war_room_id IS NULL OR war_room_id = p_war_room_id)
    AND (p_created_by IS NULL OR created_by = p_created_by);
  GET DIAGNOSTICS updated_count = ROW_COUNT;
  RETURN updated_count;
END;
$$;

REVOKE ALL ON FUNCTION public.list_knowledge_sources(uuid, uuid, uuid[], text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.upsert_knowledge_source(jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.update_knowledge_source_status(uuid, text, text, text, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.delete_knowledge_source(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.attach_knowledge_sources_to_run(uuid, uuid, text) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.list_knowledge_sources(uuid, uuid, uuid[], text) TO service_role;
GRANT EXECUTE ON FUNCTION public.upsert_knowledge_source(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.update_knowledge_source_status(uuid, text, text, text, jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.delete_knowledge_source(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.attach_knowledge_sources_to_run(uuid, uuid, text) TO service_role;

GRANT EXECUTE ON FUNCTION public.list_knowledge_sources(uuid, uuid, uuid[], text) TO authenticated;
