-- Public RPC wrappers for infinity_guardian read/write (schema not on PostgREST).

-- ---------------------------------------------------------------------------
-- Read RPCs
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_incident_by_id(p_id uuid)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(i.*)
  FROM infinity_guardian.incidents i
  WHERE i.id = p_id;
$$;

CREATE OR REPLACE FUNCTION public.get_facility_by_id(p_id uuid)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(f.*)
  FROM infinity_guardian.facilities f
  WHERE f.id = p_id;
$$;

CREATE OR REPLACE FUNCTION public.list_runs(p_limit int DEFAULT 50, p_mode text DEFAULT NULL)
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(r.*)
  FROM infinity_guardian.runs r
  WHERE p_mode IS NULL OR r.mode::text = p_mode
  ORDER BY r.created_at DESC
  LIMIT GREATEST(1, LEAST(COALESCE(p_limit, 50), 200));
$$;

CREATE OR REPLACE FUNCTION public.get_run_by_id(p_id uuid)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(r.*)
  FROM infinity_guardian.runs r
  WHERE r.id = p_id;
$$;

CREATE OR REPLACE FUNCTION public.list_agent_events(p_run_id uuid)
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(e.*)
  FROM infinity_guardian.agent_events e
  WHERE e.run_id = p_run_id
  ORDER BY e.ts ASC NULLS LAST, e.created_at ASC;
$$;

CREATE OR REPLACE FUNCTION public.get_orchestrator_config()
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(c.*)
  FROM infinity_guardian.system_orchestrator_config c
  ORDER BY c.updated_at DESC NULLS LAST
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.get_profile_by_user_id(p_user_id uuid)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(p.*)
  FROM infinity_guardian.profiles p
  WHERE p.id = p_user_id;
$$;

-- ---------------------------------------------------------------------------
-- Write RPCs
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.insert_run(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.runs;
  run_id uuid;
  run_mode infinity_guardian.operating_mode;
BEGIN
  run_id := COALESCE((p_payload->>'id')::uuid, gen_random_uuid());
  run_mode := (p_payload->>'mode')::infinity_guardian.operating_mode;

  INSERT INTO infinity_guardian.runs (
    id,
    scenario_id,
    facility_id,
    forecast_id,
    mode,
    state,
    metadata,
    started_at
  )
  VALUES (
    run_id,
    NULLIF(p_payload->>'scenario_id', '')::uuid,
    NULLIF(p_payload->>'facility_id', '')::uuid,
    NULLIF(p_payload->>'forecast_id', '')::uuid,
    run_mode,
    COALESCE(p_payload->>'state', 'INCOMING_EVENT_RECEIVED'),
    COALESCE(p_payload->'metadata', '{}'::jsonb),
    COALESCE((p_payload->>'started_at')::timestamptz, NOW())
  )
  RETURNING * INTO result;

  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.update_run(p_id uuid, p_patch jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.runs;
BEGIN
  UPDATE infinity_guardian.runs r
  SET
    state = COALESCE(p_patch->>'state', r.state),
    decision_packet = COALESCE(p_patch->'decision_packet', r.decision_packet),
    remediation_plan = COALESCE(p_patch->'remediation_plan', r.remediation_plan),
    war_room_url = COALESCE(p_patch->>'war_room_url', r.war_room_url),
    latency_ms = COALESCE((p_patch->>'latency_ms')::int, r.latency_ms),
    cost_usd = COALESCE((p_patch->>'cost_usd')::numeric, r.cost_usd),
    metadata = COALESCE(p_patch->'metadata', r.metadata),
    completed_at = COALESCE((p_patch->>'completed_at')::timestamptz, r.completed_at),
    updated_at = NOW()
  WHERE r.id = p_id
  RETURNING * INTO result;

  IF result.id IS NULL THEN
    RAISE EXCEPTION 'Run not found: %', p_id;
  END IF;

  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.insert_agent_event(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.agent_events;
BEGIN
  INSERT INTO infinity_guardian.agent_events (
    run_id,
    agent,
    level,
    message,
    metadata,
    ts
  )
  VALUES (
    (p_payload->>'run_id')::uuid,
    p_payload->>'agent',
    COALESCE((p_payload->>'level')::infinity_guardian.event_level, 'info'::infinity_guardian.event_level),
    p_payload->>'message',
    COALESCE(p_payload->'metadata', NULL),
    COALESCE((p_payload->>'ts')::timestamptz, NOW())
  )
  RETURNING * INTO result;

  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.insert_scenario(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.scenarios;
BEGIN
  INSERT INTO infinity_guardian.scenarios (
    name,
    description,
    mode,
    config,
    is_demo
  )
  VALUES (
    p_payload->>'name',
    p_payload->>'description',
    (p_payload->>'mode')::infinity_guardian.operating_mode,
    COALESCE(p_payload->'config', '{}'::jsonb),
    COALESCE((p_payload->>'is_demo')::boolean, false)
  )
  RETURNING * INTO result;

  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.insert_facility(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.facilities;
BEGIN
  INSERT INTO infinity_guardian.facilities (
    name,
    skin,
    location,
    zones,
    metadata
  )
  VALUES (
    p_payload->>'name',
    (p_payload->>'skin')::infinity_guardian.facility_skin,
    COALESCE(p_payload->'location', '{}'::jsonb),
    COALESCE(p_payload->'zones', '[]'::jsonb),
    COALESCE(p_payload->'metadata', '{}'::jsonb)
  )
  RETURNING * INTO result;

  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.insert_orchestrator_config(
  p_framework text,
  p_model text,
  p_updated_by text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.system_orchestrator_config;
BEGIN
  INSERT INTO infinity_guardian.system_orchestrator_config (
    active_framework,
    model,
    updated_by
  )
  VALUES (
    p_framework::infinity_guardian.agent_framework_enum,
    p_model,
    p_updated_by
  )
  RETURNING * INTO result;

  RETURN to_jsonb(result);
END;
$$;

CREATE OR REPLACE FUNCTION public.update_profile_role(p_user_id uuid, p_role text)
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  UPDATE infinity_guardian.profiles
  SET role = p_role, updated_at = NOW()
  WHERE id = p_user_id;
$$;

CREATE OR REPLACE FUNCTION public.update_integration(
  p_id uuid,
  p_enabled boolean,
  p_config jsonb DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
DECLARE
  result infinity_guardian.integrations;
BEGIN
  UPDATE infinity_guardian.integrations i
  SET
    enabled = p_enabled,
    config = COALESCE(p_config, i.config),
    updated_at = NOW()
  WHERE i.id = p_id
  RETURNING * INTO result;

  IF result.id IS NULL THEN
    RAISE EXCEPTION 'Integration not found: %', p_id;
  END IF;

  RETURN to_jsonb(result);
END;
$$;

-- ---------------------------------------------------------------------------
-- Grants (service_role only)
-- ---------------------------------------------------------------------------

REVOKE ALL ON FUNCTION public.get_incident_by_id(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_facility_by_id(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_runs(int, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_run_by_id(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_agent_events(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_orchestrator_config() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_profile_by_user_id(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.insert_run(jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.update_run(uuid, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.insert_agent_event(jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.insert_scenario(jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.insert_facility(jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.insert_orchestrator_config(text, text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.update_profile_role(uuid, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.update_integration(uuid, boolean, jsonb) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.get_incident_by_id(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_facility_by_id(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.list_runs(int, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_run_by_id(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.list_agent_events(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_orchestrator_config() TO service_role;
GRANT EXECUTE ON FUNCTION public.get_profile_by_user_id(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.insert_run(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.update_run(uuid, jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.insert_agent_event(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.insert_scenario(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.insert_facility(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.insert_orchestrator_config(text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.update_profile_role(uuid, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.update_integration(uuid, boolean, jsonb) TO service_role;
