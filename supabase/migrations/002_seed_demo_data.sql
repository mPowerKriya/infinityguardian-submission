-- ============================================================================
-- InfinityGuardian Seed Data
-- Demo data for all operating modes
-- ============================================================================

-- ============================================================================
-- FACILITIES
-- ============================================================================

INSERT INTO infinity_guardian.facilities (id, name, skin, location, zones, metadata) VALUES
(
  'f47ac10b-58cc-4372-a567-0e02b2c3d479',
  'Jubail Petrochemical Complex',
  'petrochemical',
  '{"lat": 27.0046, "lng": 49.6584, "address": "Jubail Industrial City, Saudi Arabia"}',
  '[
    {"id": "zone-a", "name": "Tank Farm Alpha", "type": "storage", "risk_level": "high"},
    {"id": "zone-b", "name": "Processing Unit B", "type": "processing", "risk_level": "critical"},
    {"id": "zone-c", "name": "Admin Building", "type": "office", "risk_level": "low"},
    {"id": "zone-d", "name": "Utility Area", "type": "utilities", "risk_level": "medium"}
  ]',
  '{"capacity": 50000, "industry": "petrochemical", "certifications": ["ISO 14001", "OHSAS 18001"]}'
),
(
  'a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d',
  'NEOM Data Center Alpha',
  'datacenter',
  '{"lat": 28.0, "lng": 35.0, "address": "NEOM, Tabuk Province, Saudi Arabia"}',
  '[
    {"id": "dc-floor1", "name": "Server Hall 1", "type": "compute", "risk_level": "critical"},
    {"id": "dc-floor2", "name": "Server Hall 2", "type": "compute", "risk_level": "critical"},
    {"id": "dc-cooling", "name": "Cooling Plant", "type": "utilities", "risk_level": "high"},
    {"id": "dc-power", "name": "Power Distribution", "type": "utilities", "risk_level": "critical"}
  ]',
  '{"tier": 4, "industry": "technology", "pue": 1.2}'
),
(
  'b2c3d4e5-f6a7-5b6c-0d9e-8f7a6b5c4d3e',
  'Yanbu Power Substation',
  'power',
  '{"lat": 24.0889, "lng": 38.0628, "address": "Yanbu, Saudi Arabia"}',
  '[
    {"id": "ps-main", "name": "Main Switchyard", "type": "switching", "risk_level": "critical"},
    {"id": "ps-xfmr", "name": "Transformer Bay", "type": "transformation", "risk_level": "high"},
    {"id": "ps-ctrl", "name": "Control Room", "type": "control", "risk_level": "medium"}
  ]',
  '{"voltage_kv": 380, "industry": "energy", "grid_connection": "SEC National Grid"}'
);

-- ============================================================================
-- ASSETS
-- ============================================================================

INSERT INTO infinity_guardian.assets (id, facility_id, name, type, criticality, location, metadata) VALUES
-- Jubail assets
('11111111-1111-1111-1111-000000000001', 'f47ac10b-58cc-4372-a567-0e02b2c3d479', 'Storage Tank T-101', 'storage_tank', 5, '{"zone": "zone-a", "x": 100, "y": 200}', '{"capacity_m3": 10000, "product": "crude_oil"}'),
('11111111-1111-1111-1111-000000000002', 'f47ac10b-58cc-4372-a567-0e02b2c3d479', 'Compressor C-201', 'compressor', 4, '{"zone": "zone-b", "x": 300, "y": 150}', '{"type": "centrifugal", "power_kw": 5000}'),
('11111111-1111-1111-1111-000000000003', 'f47ac10b-58cc-4372-a567-0e02b2c3d479', 'Flare Stack FS-01', 'safety_system', 5, '{"zone": "zone-b", "x": 500, "y": 100}', '{"height_m": 120, "capacity_kg_h": 50000}'),
('11111111-1111-1111-1111-000000000004', 'f47ac10b-58cc-4372-a567-0e02b2c3d479', 'Control Room CR-01', 'control_system', 5, '{"zone": "zone-c", "x": 200, "y": 300}', '{"type": "DCS", "vendor": "Honeywell"}'),
-- NEOM assets
('22222222-2222-2222-2222-000000000001', 'a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d', 'Server Rack SR-A01', 'compute', 4, '{"zone": "dc-floor1", "row": 1, "rack": 1}', '{"power_kw": 20, "servers": 42}'),
('22222222-2222-2222-2222-000000000002', 'a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d', 'UPS System UPS-01', 'power', 5, '{"zone": "dc-power"}', '{"capacity_kva": 500, "runtime_min": 30}'),
('22222222-2222-2222-2222-000000000003', 'a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d', 'Chiller CH-01', 'cooling', 4, '{"zone": "dc-cooling"}', '{"capacity_kw": 1000, "refrigerant": "R-134a"}'),
-- Yanbu assets
('33333333-3333-3333-3333-000000000001', 'b2c3d4e5-f6a7-5b6c-0d9e-8f7a6b5c4d3e', 'Transformer TR-01', 'transformer', 5, '{"zone": "ps-xfmr"}', '{"rating_mva": 500, "voltage": "380/132kV"}'),
('33333333-3333-3333-3333-000000000002', 'b2c3d4e5-f6a7-5b6c-0d9e-8f7a6b5c4d3e', 'Circuit Breaker CB-01', 'protection', 5, '{"zone": "ps-main"}', '{"rating_ka": 63, "type": "SF6"}'),
('33333333-3333-3333-3333-000000000003', 'b2c3d4e5-f6a7-5b6c-0d9e-8f7a6b5c4d3e', 'SCADA Server', 'control_system', 5, '{"zone": "ps-ctrl"}', '{"vendor": "ABB", "protocol": "IEC 61850"}');

-- ============================================================================
-- OCCUPANTS
-- ============================================================================

INSERT INTO infinity_guardian.occupants (facility_id, name, badge_id, role, zone_id, training_level, mobility) VALUES
('f47ac10b-58cc-4372-a567-0e02b2c3d479', 'Ahmed Al-Rashid', 'JPC-001', 'Plant Manager', 'zone-c', 'advanced', 'normal'),
('f47ac10b-58cc-4372-a567-0e02b2c3d479', 'Sarah Chen', 'JPC-002', 'Process Engineer', 'zone-b', 'advanced', 'normal'),
('f47ac10b-58cc-4372-a567-0e02b2c3d479', 'Mohammed Hassan', 'JPC-003', 'Safety Officer', 'zone-a', 'expert', 'normal'),
('f47ac10b-58cc-4372-a567-0e02b2c3d479', 'Fatima Al-Omar', 'JPC-004', 'Control Room Operator', 'zone-c', 'intermediate', 'normal'),
('a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d', 'James Wilson', 'NEOM-001', 'Data Center Manager', 'dc-floor1', 'expert', 'normal'),
('a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d', 'Aisha Khalid', 'NEOM-002', 'Network Engineer', 'dc-floor2', 'advanced', 'normal'),
('b2c3d4e5-f6a7-5b6c-0d9e-8f7a6b5c4d3e', 'Omar Ibrahim', 'YPS-001', 'Substation Supervisor', 'ps-ctrl', 'expert', 'normal'),
('b2c3d4e5-f6a7-5b6c-0d9e-8f7a6b5c4d3e', 'Layla Mansour', 'YPS-002', 'Protection Engineer', 'ps-main', 'advanced', 'normal');

-- ============================================================================
-- SCENARIOS
-- ============================================================================

INSERT INTO infinity_guardian.scenarios (id, name, description, mode, config, is_demo) VALUES
-- Crisis scenarios
('aaaaaaaa-aaaa-aaaa-aaaa-000000000001', 'Incoming Missile Strike - Petrochemical', 'Simulated ballistic threat to Jubail Petrochemical Complex requiring immediate protective actions', 'crisis', 
 '{"facility_id": "f47ac10b-58cc-4372-a567-0e02b2c3d479", "threat_type": "missile", "eta_seconds": 180, "energy_class": "high"}', true),
('aaaaaaaa-aaaa-aaaa-aaaa-000000000002', 'Seismic Event - Data Center', 'Earthquake scenario affecting NEOM Data Center infrastructure', 'crisis',
 '{"facility_id": "a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d", "threat_type": "earthquake", "magnitude": 5.5}', true),
('aaaaaaaa-aaaa-aaaa-aaaa-000000000003', 'Cyber Attack - Power Grid', 'Coordinated cyber intrusion targeting Yanbu substation SCADA systems', 'crisis',
 '{"facility_id": "b2c3d4e5-f6a7-5b6c-0d9e-8f7a6b5c4d3e", "threat_type": "cyber", "attack_vector": "scada_compromise"}', true),

-- War Room scenarios  
('bbbbbbbb-bbbb-bbbb-bbbb-000000000001', 'Compressor Failure Investigation', 'Root cause analysis for unexpected compressor shutdown', 'warroom',
 '{"facility_id": "f47ac10b-58cc-4372-a567-0e02b2c3d479", "incident_type": "equipment_failure", "asset_id": "11111111-1111-1111-1111-000000000002"}', true),
('bbbbbbbb-bbbb-bbbb-bbbb-000000000002', 'Cooling System Anomaly', 'Investigation into intermittent cooling failures', 'warroom',
 '{"facility_id": "a1b2c3d4-e5f6-4a5b-9c8d-7e6f5a4b3c2d", "incident_type": "performance_degradation"}', true),

-- Governance scenarios
('cccccccc-cccc-cccc-cccc-000000000001', 'ISO 14001 Compliance Scan', 'Environmental management system compliance review', 'governance',
 '{"standards": ["ISO 14001:2015"], "scope": "full_audit"}', true),
('cccccccc-cccc-cccc-cccc-000000000002', 'OHSAS 18001 Safety Audit', 'Occupational health and safety management audit', 'governance',
 '{"standards": ["OHSAS 18001"], "scope": "safety_procedures"}', true),
('cccccccc-cccc-cccc-cccc-000000000003', 'Combined HSE Review', 'Comprehensive health, safety, and environment review', 'governance',
 '{"standards": ["ISO 14001:2015", "OHSAS 18001", "ISO 45001"], "scope": "full_audit"}', true);

-- ============================================================================
-- INTEGRATIONS
-- ============================================================================

INSERT INTO infinity_guardian.integrations (name, type, enabled, config, health_status) VALUES
('InfinityCMD', 'threat_detection', true, '{"endpoint": "https://api.infinitycmd.com/v1", "polling_interval_ms": 5000}', 'healthy'),
('InfinityAware', 'situational_awareness', true, '{"endpoint": "https://api.infinityaware.com/v1", "streaming": true}', 'healthy'),
('Notion MCP', 'knowledge_base', true, '{"workspace_id": "infinity-workspace", "databases": ["incidents", "runbooks", "standards"]}', 'healthy'),
('Cloud KMS', 'signing', true, '{"key_ring": "infinity-guardian", "key_name": "audit-signing-key", "location": "global"}', 'healthy'),
('Supabase', 'database', true, '{"project_ref": "wrzugelctfdnimgnfdln"}', 'healthy');

-- ============================================================================
-- ADMIN CONFIG
-- ============================================================================

INSERT INTO infinity_guardian.admin_config (key, value, description) VALUES
('agent_engine', '{"active_framework": "GOOGLE_ADK", "model": "gemini-2.5-pro", "updated_at": null, "updated_by": null}', 'Active agent orchestration framework configuration'),
('system_settings', '{"demo_mode": true, "audit_logging": true, "auto_approve_low_risk": false}', 'General system settings'),
('notification_settings', '{"email_enabled": false, "slack_enabled": false, "webhook_url": null}', 'Notification configuration');

-- ============================================================================
-- SAMPLE QHSE FLAGS (for governance demo)
-- ============================================================================

INSERT INTO infinity_guardian.qhse_flags (standard, clause, severity, status, excerpt, suggested_remediation, owner, source_page_title) VALUES
('ISO 14001:2015', '6.1.2', 'high', 'open', 'Environmental aspect register not updated for new chemical storage procedures', 'Update aspect register to include new chemical handling processes; conduct impact assessment', 'Environmental Manager', 'Chemical Storage Procedures'),
('OHSAS 18001', '4.3.1', 'medium', 'acknowledged', 'Hazard identification missing for elevated work areas in Zone B', 'Complete JSA for all elevated work activities; update risk register', 'Safety Officer', 'Work at Height Procedures'),
('ISO 45001', '8.1.2', 'critical', 'in_progress', 'Emergency evacuation drill overdue by 45 days', 'Schedule and conduct emergency drill within 7 days; update drill records', 'HSE Manager', 'Emergency Response Plan');
