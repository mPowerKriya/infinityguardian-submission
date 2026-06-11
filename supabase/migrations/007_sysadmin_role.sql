-- Assign distinct sysadmin role to InfinityOps platform operator (separate from tenant admin).

UPDATE infinity_guardian.profiles
SET role = 'sysadmin', updated_at = NOW()
WHERE lower(email) = 'sysadmin@infinityops.com';

CREATE OR REPLACE FUNCTION public.sync_wisebound_test_profiles()
RETURNS TABLE(email text, role text, organization text)
LANGUAGE sql
SECURITY DEFINER
SET search_path = infinity_guardian, public, auth
AS $$
  INSERT INTO infinity_guardian.profiles (id, email, full_name, role, organization)
  SELECT u.id, u.email, v.full_name, v.role, v.organization
  FROM auth.users u
  JOIN (
    VALUES
      ('sysadmin@infinityops.com', 'InfinityOps System Admin', 'sysadmin', 'infinityops'),
      ('admin@wisebound-test.com', 'Wisebound Tenant Admin', 'admin', 'wisebound-test'),
      ('iot.admin@wisebound-test.com', 'IoT Platform Admin', 'admin', 'wisebound-test'),
      ('manager@wisebound-test.com', 'Site Manager', 'approver', 'wisebound-test'),
      ('supervisor@wisebound-test.com', 'Operations Supervisor', 'approver', 'wisebound-test'),
      ('operator@wisebound-test.com', 'Control Room Operator', 'operator', 'wisebound-test'),
      ('staff@wisebound-test.com', 'Field Staff', 'operator', 'wisebound-test'),
      ('viewer@wisebound-test.com', 'Read-only Viewer', 'viewer', 'wisebound-test')
  ) AS v(email, full_name, role, organization) ON lower(u.email) = lower(v.email)
  ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    full_name = EXCLUDED.full_name,
    role = EXCLUDED.role,
    organization = EXCLUDED.organization,
    updated_at = NOW();

  SELECT p.email, p.role, p.organization
  FROM infinity_guardian.profiles p
  WHERE p.organization IN ('wisebound-test', 'infinityops')
  ORDER BY p.email;
$$;

REVOKE ALL ON FUNCTION public.sync_wisebound_test_profiles() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.sync_wisebound_test_profiles() TO service_role;
