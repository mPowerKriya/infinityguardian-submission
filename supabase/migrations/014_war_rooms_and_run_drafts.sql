-- War Room definitions (Operations Hub) + run draft fields in metadata

CREATE TABLE IF NOT EXISTS infinity_guardian.war_room_definitions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID,
  slug TEXT NOT NULL,
  name TEXT NOT NULL,
  category TEXT,
  description TEXT,
  system_prompt TEXT,
  default_config JSONB DEFAULT '{}'::jsonb,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT war_room_definitions_slug_unique UNIQUE (slug)
);

CREATE INDEX IF NOT EXISTS idx_war_room_definitions_active
  ON infinity_guardian.war_room_definitions (is_active) WHERE is_active = true;

ALTER TABLE infinity_guardian.war_room_definitions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "authenticated_read_war_room_definitions"
  ON infinity_guardian.war_room_definitions FOR SELECT TO authenticated USING (true);

CREATE POLICY "authenticated_write_war_room_definitions"
  ON infinity_guardian.war_room_definitions FOR ALL TO authenticated USING (true) WITH CHECK (true);

GRANT ALL ON infinity_guardian.war_room_definitions TO authenticated;

CREATE TRIGGER tr_war_room_definitions_updated_at
  BEFORE UPDATE ON infinity_guardian.war_room_definitions
  FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();

-- Seed default War Rooms for Operations Hub
INSERT INTO infinity_guardian.war_room_definitions (slug, name, category, description, system_prompt, default_config)
VALUES
  (
    'sev1-infrastructure',
    'SEV1 Infrastructure',
    'SEV1',
    'Cross-domain investigation for cascading infrastructure failures',
    'Focus on network, application, and facilities telemetry correlation for SEV1 incidents.',
    '{"incident_type":"cascading_failure"}'::jsonb
  ),
  (
    'compressor-failure',
    'Compressor Failure Investigation',
    'Facilities',
    'HVAC and thermal correlation with application performance',
    'Prioritize BMS/HVAC signals, thermal throttling, and downstream service degradation.',
    '{"incident_type":"facilities_app"}'::jsonb
  ),
  (
    'security-incident',
    'Security Incident War Room',
    'Security',
    'Badge, network, and application anomaly correlation',
    'Emphasize access logs, east-west traffic, and identity anomalies.',
    '{"incident_type":"security"}'::jsonb
  )
ON CONFLICT (slug) DO NOTHING;

-- Extend scenarios with optional run + war room linkage (metadata in config)
COMMENT ON COLUMN infinity_guardian.scenarios.config IS 'JSON config; may include run_id, war_room_id, generated_from_lens';

-- RPC: list war room definitions
CREATE OR REPLACE FUNCTION public.list_war_room_definitions(p_active_only boolean DEFAULT true)
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(w.*)
  FROM infinity_guardian.war_room_definitions w
  WHERE NOT p_active_only OR w.is_active = true
  ORDER BY w.category NULLS LAST, w.name;
$$;

CREATE OR REPLACE FUNCTION public.upsert_war_room_definition(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.war_room_definitions;
  v_id uuid;
BEGIN
  v_id := NULLIF(p_payload->>'id', '')::uuid;

  IF v_id IS NOT NULL THEN
    UPDATE infinity_guardian.war_room_definitions SET
      slug = COALESCE(p_payload->>'slug', slug),
      name = COALESCE(p_payload->>'name', name),
      category = COALESCE(p_payload->>'category', category),
      description = COALESCE(p_payload->>'description', description),
      system_prompt = COALESCE(p_payload->>'system_prompt', system_prompt),
      default_config = COALESCE(p_payload->'default_config', default_config),
      is_active = COALESCE((p_payload->>'is_active')::boolean, is_active),
      tenant_id = COALESCE((p_payload->>'tenant_id')::uuid, tenant_id)
    WHERE id = v_id
    RETURNING * INTO result;
  ELSE
    INSERT INTO infinity_guardian.war_room_definitions (
      slug, name, category, description, system_prompt, default_config, is_active, tenant_id
    )
    VALUES (
      p_payload->>'slug',
      p_payload->>'name',
      p_payload->>'category',
      p_payload->>'description',
      p_payload->>'system_prompt',
      COALESCE(p_payload->'default_config', '{}'::jsonb),
      COALESCE((p_payload->>'is_active')::boolean, true),
      NULLIF(p_payload->>'tenant_id', '')::uuid
    )
    RETURNING * INTO result;
  END IF;

  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.get_war_room_definition(p_id uuid)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(w.*)
  FROM infinity_guardian.war_room_definitions w
  WHERE w.id = p_id
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.insert_generated_scenario(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.scenarios;
BEGIN
  INSERT INTO infinity_guardian.scenarios (name, description, mode, config, is_demo)
  VALUES (
    p_payload->>'name',
    p_payload->>'description',
    COALESCE((p_payload->>'mode')::infinity_guardian.operating_mode, 'warroom'::infinity_guardian.operating_mode),
    COALESCE(p_payload->'config', '{}'::jsonb),
    COALESCE((p_payload->>'is_demo')::boolean, false)
  )
  RETURNING * INTO result;
  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.save_run_draft(p_run_id uuid, p_draft jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.runs;
BEGIN
  UPDATE infinity_guardian.runs
  SET metadata = COALESCE(metadata, '{}'::jsonb) || jsonb_build_object('run_draft', p_draft, 'run_status', COALESCE(p_draft->>'status', 'paused'))
  WHERE id = p_run_id
  RETURNING * INTO result;
  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.get_run_draft(p_run_id uuid)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT COALESCE(r.metadata->'run_draft', '{}'::jsonb)
  FROM infinity_guardian.runs r
  WHERE r.id = p_run_id;
$$;

REVOKE ALL ON FUNCTION public.list_war_room_definitions(boolean) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.upsert_war_room_definition(jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_war_room_definition(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.insert_generated_scenario(jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.save_run_draft(uuid, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_run_draft(uuid) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.list_war_room_definitions(boolean) TO service_role;
GRANT EXECUTE ON FUNCTION public.upsert_war_room_definition(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_war_room_definition(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.insert_generated_scenario(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.save_run_draft(uuid, jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_run_draft(uuid) TO service_role;

GRANT EXECUTE ON FUNCTION public.list_war_room_definitions(boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_war_room_definition(uuid) TO authenticated;
