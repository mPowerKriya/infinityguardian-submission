-- Public RPC wrappers for infinity_guardian tables (schema not exposed to PostgREST).

CREATE OR REPLACE FUNCTION public.list_incidents(p_limit int DEFAULT 50)
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(i.*)
  FROM infinity_guardian.incidents i
  ORDER BY i.created_at DESC
  LIMIT GREATEST(1, LEAST(COALESCE(p_limit, 50), 200));
$$;

CREATE OR REPLACE FUNCTION public.list_admin_config_rows()
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(c.*)
  FROM infinity_guardian.admin_config c
  ORDER BY c.key;
$$;

CREATE OR REPLACE FUNCTION public.list_integrations_rows()
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(i.*)
  FROM infinity_guardian.integrations i
  ORDER BY i.name;
$$;

CREATE OR REPLACE FUNCTION public.list_qhse_flag_rows(
  p_status text DEFAULT NULL,
  p_severity text DEFAULT NULL
)
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(f.*)
  FROM infinity_guardian.qhse_flags f
  WHERE (p_status IS NULL OR f.status::text = p_status)
    AND (p_severity IS NULL OR f.severity::text = p_severity)
  ORDER BY f.created_at DESC;
$$;

CREATE OR REPLACE FUNCTION public.list_scenario_rows(p_mode text DEFAULT NULL)
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(s.*)
  FROM infinity_guardian.scenarios s
  WHERE p_mode IS NULL OR s.mode::text = p_mode
  ORDER BY s.is_demo DESC, s.created_at DESC;
$$;

CREATE OR REPLACE FUNCTION public.list_facility_rows()
RETURNS SETOF jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT to_jsonb(f.*)
  FROM infinity_guardian.facilities f
  ORDER BY f.name;
$$;

REVOKE ALL ON FUNCTION public.list_incidents(int) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_admin_config_rows() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_integrations_rows() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_qhse_flag_rows(text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_scenario_rows(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_facility_rows() FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.list_incidents(int) TO service_role;
GRANT EXECUTE ON FUNCTION public.list_admin_config_rows() TO service_role;
GRANT EXECUTE ON FUNCTION public.list_integrations_rows() TO service_role;
GRANT EXECUTE ON FUNCTION public.list_qhse_flag_rows(text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.list_scenario_rows(text) TO service_role;
GRANT EXECUTE ON FUNCTION public.list_facility_rows() TO service_role;
