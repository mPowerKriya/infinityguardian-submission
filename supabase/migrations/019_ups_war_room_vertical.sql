-- UPS Battery Degradation war room + NEOM DC scenario (primary vertical demo)

INSERT INTO infinity_guardian.war_room_definitions (
  slug, name, category, description, system_prompt, default_config
)
VALUES (
  'ups-battery-degradation',
  'UPS Battery Degradation — NEOM DC',
  'Data Center',
  'Heat-correlated UPS RUL drop with $120k/min SLA exposure — multimodal edge telemetry + workload shift',
  'Prioritize UPS-01 battery RUL, weather correlation, edge gateway thermal data, and InfinityCMD workload shift recommendations. Quantify SLA burn rate for CXO brief.',
  '{
    "incident_type": "ups_degradation",
    "facility_id": "a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d",
    "asset_id": "22222222-2222-2222-2222-000000000002",
    "vertical": "datacenter_ups",
    "war_room_slug": "ups-battery-degradation",
    "sla_burn_per_min_usd": 120000,
    "sample_prompt": "SEV1: UPS-01 battery array showing accelerated degradation during heat wave. Edge telemetry shows thermal throttling on dc-floor2. Correlate weather, UPS RUL, and payment API latency. Quantify SLA exposure and recommend reversible workload shift."
  }'::jsonb
)
ON CONFLICT (slug) DO UPDATE SET
  name = EXCLUDED.name,
  category = EXCLUDED.category,
  description = EXCLUDED.description,
  system_prompt = EXCLUDED.system_prompt,
  default_config = EXCLUDED.default_config,
  updated_at = NOW();

INSERT INTO infinity_guardian.scenarios (id, name, description, mode, config, is_demo)
VALUES (
  'bbbbbbbb-bbbb-bbbb-bbbb-000000000003',
  'UPS Battery Array Degradation — NEOM DC',
  'Heat wave accelerates UPS-01 RUL decline; cross-domain investigation with SLA financial exposure',
  'warroom',
  '{
    "facility_id": "a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d",
    "incident_type": "ups_degradation",
    "asset_id": "22222222-2222-2222-2222-000000000002",
    "vertical": "datacenter_ups",
    "war_room_slug": "ups-battery-degradation"
  }'::jsonb,
  true
)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  config = EXCLUDED.config;
