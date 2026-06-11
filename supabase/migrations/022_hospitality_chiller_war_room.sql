-- Hospitality — Kitchen chiller failure war room vertical

INSERT INTO infinity_guardian.war_room_definitions (
  slug, name, category, description, system_prompt, default_config
)
VALUES (
  'kitchen-chiller-failure',
  'Kitchen Chiller Failure — InfinityStay Resort',
  'Hospitality',
  'Cold-chain chiller supply temperature rise with holiday weekend inventory exposure',
  'Prioritize kitchen chiller K-01 supply temperature, cold-chain inventory, guest dining SLA, and InfinityStay occupancy impact. Quantify inventory exposure for CXO brief.',
  '{
    "incident_type": "chiller_failure",
    "facility_id": "d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a",
    "asset_id": "chiller-k-01",
    "vertical": "hospitality_chiller",
    "war_room_slug": "kitchen-chiller-failure",
    "inventory_exposure_usd": 45000,
    "sample_prompt": "SEV1: Kitchen chiller K-01 supply temperature rising during holiday weekend. Correlate occupancy, cold-chain inventory, and backup refrigeration capacity. Quantify inventory exposure."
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
  'dddddddd-dddd-dddd-dddd-000000000005',
  'Kitchen Chiller Failure — InfinityStay',
  'Chiller K-01 cold-chain risk with $45k inventory exposure (holiday weekend)',
  'warroom',
  '{
    "facility_id": "d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a",
    "incident_type": "chiller_failure",
    "asset_id": "chiller-k-01",
    "vertical": "hospitality_chiller",
    "war_room_slug": "kitchen-chiller-failure"
  }'::jsonb,
  true
)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  config = EXCLUDED.config;
