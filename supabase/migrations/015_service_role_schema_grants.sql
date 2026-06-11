-- Cloud Run agent-backend uses SUPABASE_SERVICE_ROLE_KEY with PostgREST schema().
-- Without USAGE on infinity_guardian, direct writes fail with PostgreSQL 42501
-- ("permission denied for schema infinity_guardian"). RPC insert_agent_event works
-- via SECURITY DEFINER, but direct path + grants keep runtime and probes aligned.

GRANT USAGE ON SCHEMA infinity_guardian TO service_role;

GRANT ALL ON ALL TABLES IN SCHEMA infinity_guardian TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA infinity_guardian TO service_role;

GRANT USAGE ON TYPE infinity_guardian.operating_mode TO service_role;
GRANT USAGE ON TYPE infinity_guardian.run_state TO service_role;
GRANT USAGE ON TYPE infinity_guardian.event_level TO service_role;
GRANT USAGE ON TYPE infinity_guardian.qhse_severity TO service_role;
GRANT USAGE ON TYPE infinity_guardian.qhse_status TO service_role;
GRANT USAGE ON TYPE infinity_guardian.forecast_source TO service_role;
GRANT USAGE ON TYPE infinity_guardian.forecast_event_type TO service_role;
GRANT USAGE ON TYPE infinity_guardian.investigation_domain TO service_role;
