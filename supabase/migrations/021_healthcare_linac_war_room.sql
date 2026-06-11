-- Healthcare — Oncology Linac downtime war room vertical

INSERT INTO infinity_guardian.war_room_definitions (
  slug, name, category, description, system_prompt, default_config
)
VALUES (
  'oncology-linac-downtime',
  'Oncology Linac Downtime — King Faisal',
  'Healthcare',
  'Linac L-03 dose delivery interruptions with clinical revenue exposure',
  'Prioritize linac uptime, cooling loop variance, patient schedule impact, and InfinityAssure compliance. Quantify clinical SLA for CXO brief.',
  '{
    "incident_type": "linac_downtime",
    "facility_id": "c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f",
    "asset_id": "linac-l-03",
    "vertical": "healthcare_linac",
    "war_room_slug": "oncology-linac-downtime",
    "sla_burn_per_day_usd": 18000,
    "sample_prompt": "SEV1: Linac L-03 intermittent dose delivery failures during peak oncology schedule. Correlate cooling loop, beam stability, and patient backlog. Quantify clinical revenue at risk."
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
  'cccccccc-cccc-cccc-cccc-000000000004',
  'Oncology Linac Downtime — King Faisal',
  'Linac L-03 dose delivery failures with $18k/day clinical revenue exposure',
  'warroom',
  '{
    "facility_id": "c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f",
    "incident_type": "linac_downtime",
    "asset_id": "linac-l-03",
    "vertical": "healthcare_linac",
    "war_room_slug": "oncology-linac-downtime"
  }'::jsonb,
  true
)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  config = EXCLUDED.config;
