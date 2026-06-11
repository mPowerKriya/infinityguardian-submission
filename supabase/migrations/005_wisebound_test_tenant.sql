-- ============================================================================
-- Wisebound-test demo tenant metadata + War Room sample incidents
-- ============================================================================

INSERT INTO infinity_guardian.admin_config (key, value, description) VALUES
(
  'demo_tenant',
  '{
    "slug": "wisebound-test",
    "name": "wisebound-test",
    "admin_email": "admin@wisebound-test.com",
    "base_url": "https://infinityguardian.infinityomina.com"
  }'::jsonb,
  'Primary E2E / demo tenant for InfinityGuardian'
)
ON CONFLICT (key) DO UPDATE SET
  value = EXCLUDED.value,
  description = EXCLUDED.description,
  updated_at = NOW();

UPDATE infinity_guardian.admin_config
SET value = jsonb_set(value, '{demo_mode}', 'true'::jsonb),
    updated_at = NOW()
WHERE key = 'system_settings';

-- Sample incidents for War Room / incidents list demos
INSERT INTO infinity_guardian.incidents (id, facility_id, title, description, severity, status, asset_ids, evidence) VALUES
(
  'd1111111-1111-4111-8111-111111111101',
  'f47ac10b-58cc-4372-a567-0e02b2c3d479',
  'SEV1 #3148 — Payment Gateway Latency',
  'Cross-domain SEV1: badge unlock anomaly correlated with payment API degradation.',
  'critical',
  'investigating',
  ARRAY['11111111-1111-1111-1111-000000000002']::uuid[],
  '[{"type":"log","summary":"Auth thread pool saturation at 03:13 UTC"}]'::jsonb
),
(
  'd1111111-1111-4111-8111-111111111102',
  'a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d',
  'Cooling System Anomaly — NEOM DC Alpha',
  'Intermittent chiller failures affecting Server Hall 1 rack temperatures.',
  'high',
  'open',
  ARRAY['22222222-2222-2222-2222-000000000003']::uuid[],
  '[{"type":"metric","summary":"Chiller CH-01 outlet temp spike +4°C"}]'::jsonb
),
(
  'd1111111-1111-4111-8111-111111111103',
  'b2c3d4e5-f6a7-5b6c-0d9e-8f7a6b5c4d3e',
  'SCADA Anomaly — Yanbu Substation',
  'Unexpected circuit breaker state change on CB-01 during low-load period.',
  'medium',
  'open',
  ARRAY['33333333-3333-3333-3333-000000000002']::uuid[],
  '[{"type":"scada","summary":"CB-01 opened without operator command"}]'::jsonb
)
ON CONFLICT (id) DO NOTHING;
