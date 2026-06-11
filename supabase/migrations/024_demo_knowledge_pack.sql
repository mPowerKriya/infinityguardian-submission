-- Demo Knowledge Pack: facilities, war room config, seeded knowledge sources, incidents
-- Corpus files: public/demo-corpus/ | docs/demo-corpus/README.md

-- ============================================================================
-- Healthcare & Hospitality facilities (orphaned from 021/022)
-- ============================================================================

INSERT INTO infinity_guardian.facilities (id, name, skin, location, zones, metadata) VALUES
(
  'c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f',
  'King Faisal Specialist Hospital',
  'healthcare',
  '{"lat": 24.7136, "lng": 46.6753, "address": "Riyadh, Saudi Arabia"}',
  '[
    {"id": "oncology-wing-a", "name": "Oncology Wing A", "type": "clinical", "risk_level": "high"},
    {"id": "oncology-wing-b", "name": "Oncology Wing B", "type": "clinical", "risk_level": "critical"}
  ]',
  '{"beds": 420, "industry": "healthcare", "certifications": ["JCI", "CBAHI"]}'
),
(
  'd4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a',
  'InfinityStay Resort NEOM',
  'hospitality',
  '{"lat": 28.1, "lng": 35.1, "address": "NEOM, Tabuk Province, Saudi Arabia"}',
  '[
    {"id": "kitchen-prep", "name": "Main Kitchen Prep", "type": "food_service", "risk_level": "high"},
    {"id": "banquet-hall", "name": "Banquet Hall", "type": "events", "risk_level": "medium"}
  ]',
  '{"rooms": 412, "industry": "hospitality", "brand": "InfinityStay"}'
)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  skin = EXCLUDED.skin,
  location = EXCLUDED.location,
  zones = EXCLUDED.zones,
  metadata = EXCLUDED.metadata,
  updated_at = NOW();

INSERT INTO infinity_guardian.assets (id, facility_id, name, type, criticality, location, metadata) VALUES
(
  'eeeeeeee-eeee-eeee-eeee-000000000301',
  'c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f',
  'Linac Unit L-03',
  'medical_linear_accelerator',
  5,
  '{"zone": "oncology-wing-b"}',
  '{"asset_code": "linac-l-03", "vendor": "Varian", "energy_mev": 18}'
),
(
  'eeeeeeee-eeee-eeee-eeee-000000000401',
  'd4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a',
  'Kitchen Chiller K-01',
  'chiller',
  4,
  '{"zone": "kitchen-prep"}',
  '{"asset_code": "chiller-k-01", "refrigerant": "R-134a", "capacity_kw": 85}'
)
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  facility_id = EXCLUDED.facility_id,
  type = EXCLUDED.type,
  criticality = EXCLUDED.criticality,
  location = EXCLUDED.location,
  metadata = EXCLUDED.metadata,
  updated_at = NOW();

-- ============================================================================
-- War room default_config: demo corpus URLs + playbook placeholders
-- ============================================================================

UPDATE infinity_guardian.war_room_definitions
SET default_config = default_config || '{
  "notebooklm_playbook_title": "IG Demo Playbook — NEOM UPS SEV1",
  "demo_corpus_version": "1.0",
  "demo_knowledge_urls": [
    "https://infinityguardian.infinityomina.com/demo-corpus/ups/battery-runbook.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/ups/neom-sla-matrix.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/ups/edge-thermal-log-sample.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/ups/heat-wave-protocol.txt"
  ]
}'::jsonb,
updated_at = NOW()
WHERE slug = 'ups-battery-degradation';

UPDATE infinity_guardian.war_room_definitions
SET default_config = default_config || '{
  "notebooklm_playbook_title": "IG Demo Playbook — Linac L-03 Clinical",
  "demo_corpus_version": "1.0",
  "demo_knowledge_urls": [
    "https://infinityguardian.infinityomina.com/demo-corpus/healthcare/linac-l03-service-bulletin.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/healthcare/cooling-loop-failure-sop.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/healthcare/clinical-backlog-impact.txt"
  ]
}'::jsonb,
updated_at = NOW()
WHERE slug = 'oncology-linac-downtime';

UPDATE infinity_guardian.war_room_definitions
SET default_config = default_config || '{
  "notebooklm_playbook_title": "IG Demo Playbook — Kitchen Chiller K-01",
  "demo_corpus_version": "1.0",
  "demo_knowledge_urls": [
    "https://infinityguardian.infinityomina.com/demo-corpus/hospitality/kitchen-haccp-cold-chain.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/hospitality/chiller-k01-maintenance.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/hospitality/holiday-occupancy-surge.txt"
  ]
}'::jsonb,
updated_at = NOW()
WHERE slug = 'kitchen-chiller-failure';

UPDATE infinity_guardian.war_room_definitions
SET default_config = default_config || '{
  "vertical": "petrochemical",
  "facility_id": "f47ac10b-58cc-4372-a567-0e02b2c3d479",
  "asset_id": "11111111-1111-1111-1111-000000000002",
  "war_room_slug": "compressor-failure",
  "sample_prompt": "SEV1: Compressor C-201 surge and vibration alarm at Jubail Processing Unit B. DCS shows COMP-201-VIB-HI and H2S rising in zone-b. Correlate mechanical failure modes, process safety limits, and historian gaps. Quantify production impact.",
  "notebooklm_playbook_title": "IG Demo Playbook — Jubail Compressor SEV1",
  "demo_corpus_version": "1.0",
  "demo_knowledge_urls": [
    "https://infinityguardian.infinityomina.com/demo-corpus/petrochemical/jubail-compressor-c201-failure-modes.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/petrochemical/dcs-alarm-triage.txt",
    "https://infinityguardian.infinityomina.com/demo-corpus/petrochemical/h2s-escalation-matrix.txt"
  ]
}'::jsonb,
updated_at = NOW()
WHERE slug = 'compressor-failure';

-- ============================================================================
-- Incidents aligned to vertical demos
-- ============================================================================

UPDATE infinity_guardian.incidents
SET
  title = 'SEV1 — UPS-01 Battery Degradation — NEOM DC',
  description = 'Heat wave accelerates UPS-01 RUL decline; edge thermal throttling on dc-floor2 correlates with payment API latency.',
  severity = 'critical',
  status = 'investigating',
  asset_ids = ARRAY['22222222-2222-2222-2222-000000000002']::uuid[],
  evidence = '[{"type":"metric","summary":"UPS-01 RUL 9.2 months, discharge rate 118% nominal"}]'::jsonb,
  updated_at = NOW()
WHERE id = 'd1111111-1111-4111-8111-111111111102';

INSERT INTO infinity_guardian.incidents (id, facility_id, title, description, severity, status, asset_ids, evidence) VALUES
(
  'd1111111-1111-4111-8111-111111111104',
  'c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f',
  'SEV1 — Linac L-03 Dose Delivery Failures',
  'Intermittent dose delivery aborts during peak oncology schedule; cooling loop supply temp 11.2°C.',
  'critical',
  'open',
  ARRAY['eeeeeeee-eeee-eeee-eeee-000000000301']::uuid[],
  '[{"type":"clinical","summary":"7 of 22 fractions aborted — LINAC-4402"}]'::jsonb
),
(
  'd1111111-1111-4111-8111-111111111105',
  'd4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a',
  'SEV1 — Kitchen Chiller K-01 Supply Temp Rise',
  'Holiday weekend occupancy surge; chiller supply 8.7°C — HACCP cold-chain at risk.',
  'high',
  'open',
  ARRAY['eeeeeeee-eeee-eeee-eeee-000000000401']::uuid[],
  '[{"type":"haccp","summary":"$45k inventory exposure, 94% occupancy"}]'::jsonb
)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- Seeded knowledge sources (war-room scoped, status ready)
-- Generated from public/demo-corpus/ via scripts/generate-024-knowledge-sql.mjs
-- ============================================================================

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400001-0001-4001-8001-000000000001'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/ups/battery-runbook.txt',
  'NEOM Data Center Alpha — UPS-01 Battery Array Runbook
Asset ID: 22222222-2222-2222-2222-000000000002 | Zone: dc-power | Facility: a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d

RUL THRESHOLDS (VRLA, 500 kVA string)
- Green: RUL > 18 months | Yellow: 12–18 months | Red: < 12 months
- Current telemetry (2026-06-03 14:22 UTC): RUL 9.2 months — RED band, accelerated decline since heat wave onset
- Internal resistance delta: +14% vs 30-day baseline (threshold: +10% triggers engineering review)

REPLACEMENT SOP (SEV1 accelerated path)
1. Confirm dual-feed path via UPS-02 before any battery isolation
2. Notify InfinityCMD workload orchestration — reversible shift to dc-floor1 payment API cluster
3. Vendor: Schneider Electric KSA — contract SLA 4h on-site for Tier-4 sites
4. Hot-swap window: 45 min per string; requires two licensed electricians + BMS witness

CROSS-DOMAIN CORRELATION NOTES
- Payment API latency (app): p99 842ms vs 120ms baseline — correlates with UPS-01 thermal throttling events
- Edge gateway dc-floor2: CPU throttle flags 14:08–14:31 UTC align with battery discharge rate spikes
- Network: OT segment historian gaps 14:32 UTC — not primary root cause; investigate after power path stabilized

CONTACTS
- DC Manager: James Wilson (NEOM-001)
- Network on-call: Aisha Khalid (NEOM-002)
- Escalation: SEV1 bridge #incident-neom-ups-2026-0603
',
  'UPS Battery Runbook — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'UPS Battery Runbook',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'ups-battery-degradation'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400001-0001-4001-8001-000000000002'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/ups/neom-sla-matrix.txt',
  'NEOM Data Center Alpha — Tier-4 SLA Financial Exposure Matrix
Facility: NEOM Data Center Alpha | Tier: 4 | PUE target: 1.2

SLA BURN RATES (contractual, 2026)
- Payment processing API (primary workload on dc-floor2): $120,000 USD per minute of SEV1 outage
- Secondary workloads (analytics batch): $8,000 USD per minute
- Combined portfolio exposure at peak trading window: $128,000 USD/min

WORKLOAD SHIFT OPTIONS (InfinityCMD integration)
- Reversible shift: migrate payment API read replicas to dc-floor1 cluster (UPS-02 path)
- Estimated shift time: 8–12 minutes with pre-approved runbook
- Risk: dc-floor1 at 78% thermal capacity during heat wave — monitor edge gateway temps

TIER-4 OBLIGATIONS
- Max allowable battery runtime at full load: 30 minutes (UPS-01 nameplate)
- Current degraded estimate at observed discharge rate: 18 minutes — INSUFFICIENT for full shift without workload move
- Customer notification: required within 15 minutes of SEV1 declaration (@alert-sev1-8842)

CXO BRIEF INPUTS
- SLA burn if no action by T+30 min: $3.6M (30 min × $120k)
- Workload shift reduces exposure to $960k (12 min partial degradation during migration)
- Battery replacement CAPEX: $185k — ROI positive if outage avoided > 1.5 minutes

HISTORIAN / APP CORRELATION
- App SLO breach window matches UPS thermal events — treat as infrastructure-driven, not application regression
',
  'NEOM SLA Matrix — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'NEOM SLA Matrix',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'ups-battery-degradation'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400001-0001-4001-8001-000000000003'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/ups/edge-thermal-log-sample.txt',
  'Edge Gateway Thermal Log — dc-floor2 (extract)
Gateway ID: edge-gw-dc2-07 | Facility: NEOM Data Center Alpha | Zone: dc-floor2

2026-06-03T13:45:00Z  ambient_inlet_c=38.2  cpu_temp_c=72.1  throttle=false
2026-06-03T13:52:00Z  ambient_inlet_c=39.8  cpu_temp_c=78.4  throttle=false
2026-06-03T14:00:00Z  ambient_inlet_c=41.1  cpu_temp_c=84.2  throttle=SOFT
2026-06-03T14:08:00Z  ambient_inlet_c=42.6  cpu_temp_c=89.7  throttle=HARD
2026-06-03T14:15:00Z  ambient_inlet_c=43.2  cpu_temp_c=91.1  throttle=HARD  payment_api_p99_ms=412
2026-06-03T14:22:00Z  ambient_inlet_c=43.8  cpu_temp_c=92.4  throttle=HARD  payment_api_p99_ms=842
2026-06-03T14:31:00Z  ambient_inlet_c=44.1  cpu_temp_c=93.0  throttle=HARD  ups_discharge_rate_pct=118

INTERPRETATION
- HARD throttle correlates with UPS-01 battery discharge rate exceeding 100% nominal (118% at 14:31)
- Payment API latency spike is downstream of edge thermal — not a network routing issue
- OT historian gap 14:32–14:38 UTC: edge buffer overflow during throttle storm — infra team to replay from edge cache

RECOMMENDED ACTIONS
1. Initiate workload shift to dc-floor1 before additional throttle cycles
2. Increase CRAC setpoint offset +2°C on dc-floor2 only (facilities approval required)
3. Cross-check weather feed: external temp 46°C at NEOM site — heat wave protocol active

NETWORK NOTE
- East-west latency nominal (2.1ms) — rules out BGP/route flap as primary hypothesis
',
  'Edge Thermal Log — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Edge Thermal Log',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'ups-battery-degradation'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400001-0001-4001-8001-000000000004'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/ups/heat-wave-protocol.txt',
  'NEOM Region Heat Wave Operations Protocol — Summer 2026
Applies to: NEOM Data Center Alpha, all Tier-3+ facilities in Tabuk Province

TRIGGER CONDITIONS
- External ambient > 42°C for 2+ consecutive hours (ACTIVE since 2026-06-02 09:00 UTC)
- UPS battery RUL decline rate > 2x seasonal norm (OBSERVED on UPS-01)
- Edge gateway HARD throttle events > 3 per hour on any floor (OBSERVED dc-floor2)

PREVENTIVE ACTIONS (heat wave tier 2 — current)
- Pre-stage workload shift approval in InfinityCMD for payment API cluster
- Increase battery string monitoring interval from 15 min to 5 min
- Facilities: verify CRAC redundancy on dc-cooling zone — Chiller CH-01 at 94% load

WEATHER CORRELATION DATA
- NEOM met station: 46.2°C peak 2026-06-03 13:00 UTC
- 72-hour forecast: sustained > 44°C — expect continued UPS thermal stress
- Correlation coefficient (battery temp vs ambient, 7-day): 0.87

CROSS-FACILITY NOTES
- Jubail Petrochemical Complex unaffected — separate grid feed
- Yanbu substation: normal — no cascading grid risk to NEOM DC

DECISION MATRIX
| Condition | Action |
| RUL < 12 mo + heat tier 2 | SEV1 + workload shift within 30 min |
| RUL < 6 mo | Emergency battery procurement + partial load shed |
| Edge throttle + payment SLO breach | Infrastructure SEV1, not application rollback |

Reference: #facility-neom-dc-alpha | @alert-sev1-8842 | War room slug: ups-battery-degradation
',
  'Heat Wave Protocol — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Heat Wave Protocol',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'ups-battery-degradation'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400002-0002-4002-8002-000000000001'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/healthcare/linac-l03-service-bulletin.txt',
  'King Faisal Specialist Hospital — Linac L-03 Service Bulletin
Asset: linac-l-03 | Facility: c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f | Zone: oncology-wing-b

INTERMITTENT DOSE DELIVERY FAILURES (2026-06-03)
- Symptom: beam stability variance > 2% during peak schedule (08:00–14:00 AST)
- Affected sessions: 7 of 22 scheduled fractions — auto-abort triggered per InfinityAssure QA gate
- Error codes: LINAC-4402 (dose rate deviation), LINAC-4418 (gantry encoder jitter)

BEAM STABILITY THRESHOLDS
- Normal operating band: ±0.5% dose rate variance
- Observed peak: 2.3% — exceeds clinical protocol limit
- Cooling loop supply temp correlation: r=0.79 when loop delta > 3°C

CLINICAL REVENUE EXPOSURE
- Average revenue per fraction: $2,400 USD
- Backlog if downtime extends 24h: 34 patients × $2,400 = $81,600
- SLA burn rate (contract): $18,000/day for oncology service line

MAINTENANCE HISTORY
- Last PM: 2026-05-15 — cooling loop filter replaced
- Open work order: WO-8841 cooling pump vibration (P2, deferred — NOW ESCALATE)

CROSS-DOMAIN
- BMS alarm: oncology chilled water loop supply 11.2°C (setpoint 7°C) — facilities correlation
- Network: DICOM router latency nominal — not PACS/network primary
- App: InfinityAssure compliance scan flagged 3 incomplete dose verification records

Escalation: SEV1 clinical operations | #incident-linac-l03 | Patient safety officer notify within 30 min
',
  'Linac L-03 Service Bulletin — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Linac L-03 Service Bulletin',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'oncology-linac-downtime'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400002-0002-4002-8002-000000000002'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/healthcare/cooling-loop-failure-sop.txt',
  'Oncology Chilled Water Loop — Failure Standard Operating Procedure
Facility: King Faisal Specialist Hospital | Loop: oncology-cw-loop-01

FAILURE INDICATORS
- Supply temperature > 10°C (CRITICAL: current 11.2°C at 2026-06-03 11:45 AST)
- Pump vibration > 4.5 mm/s (current: 5.1 mm/s on pump CW-P-02)
- Linac interlock LINAC-THERM-01 active — dose delivery inhibited above 10°C loop temp

IMMEDIATE ACTIONS (0–30 min)
1. Activate backup portable chiller if loop temp > 10°C for > 15 min
2. Reduce linac duty cycle to 60% until supply < 8°C
3. Notify clinical scheduling — pause new patient starts, complete in-progress with manual physics check

ROOT CAUSE CHECKLIST
- [ ] Pump bearing wear (vibration trend +40% over 14 days)
- [ ] Filter differential pressure high (last changed 2026-05-15)
- [ ] Ambient roof equipment heat load (external 44°C)
- [ ] Control valve stuck 68% open (BMS point CW-V-03)

CLINICAL IMPACT
- Each hour of restricted duty cycle: ~4 fractions deferred
- Revenue at risk: $9,600/hour at peak schedule
- InfinityAssure: document all manual physics overrides for audit trail

FACILITIES / APP CORRELATION
- Linac L-03 dose failures correlate with loop temp — prioritize cooling before beam calibration
- Network monitoring: BMS gateway online, no packet loss — telemetry trustworthy

Vendor: Trane KSA — emergency pump service 6h SLA | Contact: facilities on-call ext. 4401
',
  'Cooling Loop Failure SOP — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Cooling Loop Failure SOP',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'oncology-linac-downtime'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400002-0002-4002-8002-000000000003'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/healthcare/clinical-backlog-impact.txt',
  'King Faisal Oncology — Clinical Backlog & Revenue Impact Model
War room: oncology-linac-downtime | Asset: linac-l-03

CURRENT BACKLOG (2026-06-03 12:00 AST)
- Patients waiting reschedule: 34
- High-acuity (curative intent): 12 — priority tier 1
- Palliative: 22 — priority tier 2
- Average wait extension if linac restricted 48h: 3.2 days per patient

REVENUE EXPOSURE
- Daily oncology linac revenue (baseline): $52,800
- Degraded mode (60% duty): $31,680/day — loss $21,120/day
- Full downtime: $52,800/day + $18,000 contractual SLA burn = $70,800/day total exposure

PATIENT SAFETY CONSTRAINTS
- Maximum acceptable dose delivery abort rate: 1 per 50 fractions (current: 7/22 = 32% — CRITICAL)
- Physics sign-off required for any session after LINAC-4402 abort
- Regulatory: SFDA incident report if > 5 patients affected — threshold MET

OPERATIONAL MITIGATION
- Shift 6 low-acuity sessions to partner clinic (King Faisal North campus) — 2h setup
- Extend evening shift +3 hours if cooling restored by 18:00 AST
- InfinityAssure: run compliance rescan after loop stabilized

CROSS-DOMAIN SUMMARY
- Primary: facilities cooling loop (infra)
- Secondary: linac beam stability (asset)
- Tertiary: scheduling app backlog visibility (app) — historian shows queue depth accurate
- Network: not contributing — latency < 5ms to scheduling system

CXO metric: clinical revenue at risk next 72h = $212,400 worst case | $63,360 likely (degraded mode)
',
  'Clinical Backlog Impact — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Clinical Backlog Impact',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'oncology-linac-downtime'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400003-0003-4003-8003-000000000001'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/hospitality/kitchen-haccp-cold-chain.txt',
  'InfinityStay Resort NEOM — Kitchen HACCP Cold Chain Protocol
Facility: d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a | Asset: chiller-k-01 | Zone: kitchen-prep

TEMPERATURE LIMITS (HACCP Critical Control Point 2)
- Chiller supply target: 2–4°C
- Current reading (2026-06-03 16:30 AST): 8.7°C — OUT OF SPEC
- Walk-in hold time at current temp: 2.5 hours before spoilage risk (seafood category)

INVENTORY AT RISK (holiday weekend)
- Fresh seafood: $18,200 (delivery 2026-06-03 AM)
- Prepared sauces/dairy: $12,400
- Dessert prep: $8,900
- Total exposure: $39,500 (approaching $45k SEV1 threshold)

CORRECTIVE ACTIONS
1. Transfer tier-1 seafood to backup blast chiller BC-02 (capacity: 60% available)
2. Discard any product above 8°C for > 90 minutes per HACCP log
3. Notify F&B director — guest dining SLA: 45 min max service delay for banquet events

OCCUPANCY CORRELATION
- Resort occupancy: 94% (holiday weekend) — 412 guests, 3 banquet events tonight
- Kitchen load index: 1.35x normal — chiller demand spike aligns with temp rise

CROSS-DOMAIN
- BMS: chiller K-01 compressor cycle shortened — possible refrigerant leak signature
- App: POS kitchen display queue +22% — downstream of prep slowdown, not root cause
- Network: IoT sensor gateway online — temp readings validated

Regulatory: municipality health inspect scheduled 2026-06-05 — compliance risk if unresolved
#facility-infinitystay-neom | War room: kitchen-chiller-failure
',
  'Kitchen HACCP Cold Chain — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Kitchen HACCP Cold Chain',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'kitchen-chiller-failure'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400003-0003-4003-8003-000000000002'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/hospitality/chiller-k01-maintenance.txt',
  'Kitchen Chiller K-01 — Maintenance Log & Failure Signatures
Asset: chiller-k-01 | Facility: InfinityStay Resort NEOM | Type: scroll chiller, R-134a

RECENT MAINTENANCE
- 2026-05-28: refrigerant pressure check — 11% below nameplate (flagged watch)
- 2026-05-20: condenser coil cleaning — normal
- 2026-04-15: compressor bearing inspection — passed

CURRENT FAILURE SIGNATURES (2026-06-03)
- Supply temp rising 2°C/hour since 14:00 AST (8.7°C current)
- Compressor short-cycling: 8 cycles/hour (normal: 3)
- Suction pressure low: 42 psi (normal: 58–62 psi) — likely leak or restriction
- Power draw: 87% nameplate — high for reduced cooling output

DIAGNOSTIC STEPS
1. Leak test R-134a circuit — EPA-certified tech required
2. Check expansion valve EXV-K01 for ice restriction
3. Verify condenser fan VFD — speed stuck at 72% max

BACKUP CAPACITY
- Blast chiller BC-02: operational, 40% loaded
- Mobile rental chiller: 24h delivery — $3,200/day emergency rate
- Guest impact if no restore by 20:00: banquet service degradation, $12k comp risk

CROSS-DOMAIN
- Occupancy surge (94%) increases kitchen thermal load — correlate with chiller demand
- Network: chiller BACnet gateway responsive — commands delivering
- App: maintenance CMMS work order auto-created WO-9921 — status open

Vendor: Carrier KSA | Contract: 8h emergency response | Escalate to SEV1 if supply > 8°C through dinner service
',
  'Chiller K-01 Maintenance — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Chiller K-01 Maintenance',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'kitchen-chiller-failure'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400003-0003-4003-8003-000000000003'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/hospitality/holiday-occupancy-surge.txt',
  'InfinityStay Resort NEOM — Holiday Weekend Occupancy Surge Plan
Facility: d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a | Event: Eid al-Adha extended weekend 2026

OCCUPANCY METRICS (2026-06-03)
- Rooms occupied: 388/412 (94%)
- F&B covers projected tonight: 1,240 (banquet: 3 events, 180 covers each)
- Kitchen prep staff: 34 (surge staffing +8 vs normal)

CHILLER LOAD IMPACT
- Kitchen chiller K-01 design load: 85 kW
- Observed load during surge: 102 kW (120% — exceeds nameplate sustained)
- Correlation: occupancy > 90% → kitchen load index > 1.3 → chiller stress

INVENTORY & SLA EXPOSURE
- Cold-chain inventory on-site: $45,000 (peak weekend stock)
- Guest dining SLA: 45 min from order to table (banquet)
- Reputation risk: 2.8k TripAdvisor followers — social escalation if banquet delayed > 60 min

MITIGATION PLAYBOOK
1. Reduce walk-in door open frequency — facilities install strip curtain (2h task)
2. Pre-portion banquet proteins — reduce chiller door cycles
3. Activate BC-02 for overflow seafood storage
4. Communicate 15-min delay to banquet clients if supply temp > 7°C at 18:00

CROSS-DOMAIN
- Infra: chiller K-01 primary failure vector
- App: POS wait times +18% — symptom not cause
- Network: guest WiFi load high — unrelated to kitchen cooling

CXO input: inventory exposure $45k + comp/reputation $12k = $57k total weekend risk
War room slug: kitchen-chiller-failure | #incident-chiller-k01
',
  'Holiday Occupancy Surge — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Holiday Occupancy Surge',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'kitchen-chiller-failure'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400004-0004-4004-8004-000000000001'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/petrochemical/jubail-compressor-c201-failure-modes.txt',
  'Jubail Petrochemical Complex — Compressor C-201 Failure Modes
Asset: 11111111-1111-1111-1111-000000000002 | Facility: f47ac10b-58cc-4372-a567-0e02b2c3d479 | Zone: zone-b

COMPRESSOR PROFILE
- Type: centrifugal | Power: 5000 kW | Product: ethylene feed gas
- Criticality: 4 (process unit B backbone)

OBSERVED SYMPTOMS (2026-06-03 14:32 UTC)
- Vibration: 7.2 mm/s (alarm threshold: 5.0 mm/s)
- Discharge pressure oscillation: ±4% (stable band: ±1%)
- DCS alarm: COMP-201-VIB-HI, COMP-201-SURGE-WARN
- Downstream: Reactor Train B feed rate reduced 18% auto-permissive

FAILURE MODE MATRIX
| Mode | Probability | Signature |
| Surge/stall | 45% | Pressure oscillation + surge warn |
| Bearing wear | 30% | Vibration trend + temperature |
| Seal leak | 15% | H2S adjacent sensor bump (+2 ppm) |
| Control valve | 10% | DCS setpoint hunting |

PROCESS SAFETY
- H2S monitor zone-b: 8 ppm (normal < 5 ppm) — investigate seal leak path
- Flare stack FS-01: standby, no release required at current levels
- PSM: MOC-2024-088 governs C-201 impeller upgrade — verify if related

CROSS-DOMAIN
- DCS historian gaps 14:32 UTC — 6 min (network buffer, not primary)
- Payment gateway latency at corporate IT — unrelated site
- App: production planning system flagged Train B underfeed — symptom

Immediate: reduce speed to 82% | Notify Process Engineer Sarah Chen (JPC-002)
#facility-jubail-petrochemical | @alert-sev1-8842 | War room: compressor-failure
',
  'Compressor C-201 Failure Modes — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'Compressor C-201 Failure Modes',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'compressor-failure'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400004-0004-4004-8004-000000000002'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/petrochemical/dcs-alarm-triage.txt',
  'Jubail DCS Alarm Triage Guide — Processing Unit B
Control System: Honeywell DCS | Control Room: CR-01 | Operator: Fatima Al-Omar (JPC-004)

SEV1 ALARM PRIORITY (active 2026-06-03 14:30–14:45 UTC)
1. COMP-201-VIB-HI (HIGH) — vibration 7.2 mm/s — ACK, investigate
2. COMP-201-SURGE-WARN (HIGH) — surge margin 8% — reduce speed
3. H2S-ZONE-B-02 (MEDIUM) — 8 ppm rising — field verify
4. TRAIN-B-FEED-LOW (MEDIUM) — auto-permissive — expected from compressor derate
5. HISTORIAN-GAP (LOW) — 6 min data loss — IT ticket, not process stop

TRIAGE DECISION TREE
- Vibration HIGH + Surge WARN → treat as mechanical, not instrument fault
- H2S rising + vibration → suspect seal leak — PPE Level B for field team
- Feed LOW alone → secondary effect — do not increase compressor speed

NETWORK / IT CORRELATION
- Historian gap 14:32–14:38: OT switch buffer overflow during alarm storm
- Corporate network latency spike (payment API) — separate Jubail IT segment, NOT causal
- DCS comms: redundant path healthy — alarms trustworthy

ESCALATION
- Plant Manager: Ahmed Al-Rashid (JPC-001) — notify within 15 min SEV1
- Safety Officer: Mohammed Hassan (JPC-003) — H2S > 8 ppm field check
- InfinityGuardian war room: compressor-failure | sample prompt references C-201 + DCS

POST-INCIDENT
- Alarm flood review: 47 alarms in 12 min — recommend shelving low-priority during SEV1
- Document all operator actions in DCS event log for QHSE audit
',
  'DCS Alarm Triage — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'DCS Alarm Triage',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'compressor-failure'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();

INSERT INTO infinity_guardian.run_knowledge_sources (
  id, war_room_id, source_type, uri, content_text, summary, status, citation_label, metadata, created_by
)
SELECT
  '02400004-0004-4004-8004-000000000003'::uuid,
  w.id,
  'url'::infinity_guardian.knowledge_source_type,
  'https://infinityguardian.infinityomina.com/demo-corpus/petrochemical/h2s-escalation-matrix.txt',
  'Jubail Petrochemical — H2S Escalation Matrix (Zone B Processing)
Facility: Jubail Petrochemical Complex | Zone: zone-b (Processing Unit B)

H2S THRESHOLDS (ppm, 15-min TWA)
- Green: 0–5 ppm | Yellow: 5–10 ppm | Orange: 10–20 ppm | Red: > 20 ppm
- Current (2026-06-03 14:40 UTC): 8 ppm — YELLOW, trending up from 6 ppm at 14:20

ESCALATION ACTIONS
| Level | ppm | Action |
| Yellow | 5–10 | Field verify C-201 seal area, continuous monitor, restrict non-essential personnel |
| Orange | 10–20 | Partial unit deinventory, flare standby, PPE Level B mandatory |
| Red | > 20 | ESD Train B, full muster, notify civil defense per PSM |

CORRELATION WITH COMPRESSOR C-201
- Seal leak failure mode probability 15% — but H2S rise + vibration supports combined hypothesis
- Prevailing wind NE — H2S sensor downwind of C-201 seal area — spatial correlation strong
- No flare release detected — leak likely contained at seal, not relief valve

PROCESS SAFETY MANAGEMENT (PSM)
- Last PHA for C-201: 2025-11-20 — seal failure scenario documented
- Open action item: seal replacement Q3 2026 — consider emergency advance
- Regulatory: Royal Commission Jubail notification if > 10 ppm sustained 30 min

CROSS-DOMAIN
- Infra: compressor mechanical primary
- Network: H2S sensor IoT gateway online — readings validated
- App: EHS incident module auto-draft created — awaiting supervisor submit

Contacts: Safety Officer Mohammed Hassan (JPC-003) | Emergency: Jubail RC hotline
#facility-gulf-coast-1 equivalent: Jubail zone-b | War room slug: compressor-failure
',
  'H2S Escalation Matrix — demo seed corpus v1.0',
  'ready'::infinity_guardian.knowledge_source_status,
  'H2S Escalation Matrix',
  '{"demo_seed": true, "demo_corpus_version": "1.0"}'::jsonb,
  'demo-seed'
FROM infinity_guardian.war_room_definitions w
WHERE w.slug = 'compressor-failure'
ON CONFLICT (id) DO UPDATE SET
  content_text = EXCLUDED.content_text,
  summary = EXCLUDED.summary,
  status = EXCLUDED.status,
  citation_label = EXCLUDED.citation_label,
  uri = EXCLUDED.uri,
  war_room_id = EXCLUDED.war_room_id,
  updated_at = NOW();
