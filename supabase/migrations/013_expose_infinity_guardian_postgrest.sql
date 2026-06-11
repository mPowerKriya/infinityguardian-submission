-- Expose infinity_guardian to PostgREST (fixes PGRST106 from agent-backend telemetry).
-- Also add via Supabase Dashboard → Settings → API → Exposed schemas → infinity_guardian
-- Hosted projects: dashboard change is the supported path; this ALTER may require sufficient privileges.

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticator') THEN
    EXECUTE $sql$
      ALTER ROLE authenticator SET pgrst.db_schemas =
        'public, graphql_public, infinitypersona, infinityskyops, infinity_guardian'
    $sql$;
  END IF;
END $$;

NOTIFY pgrst, 'reload config';
