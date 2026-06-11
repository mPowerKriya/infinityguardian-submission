-- Platform tenant browser: read infinity_guardian data via public RPC (schema not on PostgREST).

CREATE OR REPLACE FUNCTION public.list_platform_tenant_profiles()
RETURNS TABLE(
  organization text,
  role text,
  full_name text,
  email text
)
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT p.organization, p.role, p.full_name, p.email
  FROM infinity_guardian.profiles p
  WHERE p.organization IS NOT NULL AND trim(p.organization) <> '';
$$;

CREATE OR REPLACE FUNCTION public.get_admin_config_value(config_key text)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public
AS $$
  SELECT value FROM infinity_guardian.admin_config WHERE key = config_key;
$$;

REVOKE ALL ON FUNCTION public.list_platform_tenant_profiles() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_admin_config_value(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.list_platform_tenant_profiles() TO service_role;
GRANT EXECUTE ON FUNCTION public.get_admin_config_value(text) TO service_role;
