-- ============================================================================
-- InfinityGuardian Schema Migration
-- Creates the 'infinity_guardian' schema with all application tables
-- Uses Supabase Auth (auth.users) for authentication
-- ============================================================================

-- Create the infinity_guardian schema
CREATE SCHEMA IF NOT EXISTS infinity_guardian;

-- Grant usage to authenticated users
GRANT USAGE ON SCHEMA infinity_guardian TO authenticated;
GRANT USAGE ON SCHEMA infinity_guardian TO anon;

-- ============================================================================
-- CUSTOM TYPES (in infinity_guardian schema)
-- ============================================================================

-- Operating modes for the system
CREATE TYPE infinity_guardian.operating_mode AS ENUM (
  'crisis',      -- Crisis Response Mode
  'warroom',     -- War Room Mode  
  'governance'   -- Governance/Audit Mode
);

-- Run states
CREATE TYPE infinity_guardian.run_state AS ENUM (
  'pending',
  'running', 
  'completed',
  'failed',
  'cancelled'
);

-- Agent event levels
CREATE TYPE infinity_guardian.event_level AS ENUM (
  'info',
  'warning',
  'error',
  'critical',
  'debug'
);

-- QHSE flag severity
CREATE TYPE infinity_guardian.qhse_severity AS ENUM (
  'low',
  'medium', 
  'high',
  'critical'
);

-- QHSE flag status
CREATE TYPE infinity_guardian.qhse_status AS ENUM (
  'open',
  'acknowledged',
  'in_progress',
  'resolved',
  'dismissed'
);

-- Forecast source types
CREATE TYPE infinity_guardian.forecast_source AS ENUM (
  'infinitycmd',
  'infinityaware',
  'manual',
  'simulation'
);

-- Forecast event types
CREATE TYPE infinity_guardian.forecast_event_type AS ENUM (
  'missile',
  'earthquake',
  'flood',
  'fire',
  'explosion',
  'chemical_release',
  'cyber_attack',
  'other'
);

-- Domain types for investigations
CREATE TYPE infinity_guardian.investigation_domain AS ENUM (
  'mechanical',
  'electrical',
  'process',
  'human_factors',
  'environmental',
  'cyber',
  'supply_chain'
);

-- ============================================================================
-- TABLES
-- ============================================================================

-- Facilities table
CREATE TABLE infinity_guardian.facilities (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  skin TEXT DEFAULT 'default',
  location JSONB,
  zones JSONB DEFAULT '[]'::jsonb,
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Assets table
CREATE TABLE infinity_guardian.assets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  facility_id UUID REFERENCES infinity_guardian.facilities(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type TEXT NOT NULL,
  criticality INTEGER DEFAULT 3 CHECK (criticality >= 1 AND criticality <= 5),
  location JSONB,
  dependencies UUID[] DEFAULT '{}',
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Occupants table
CREATE TABLE infinity_guardian.occupants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  facility_id UUID REFERENCES infinity_guardian.facilities(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  badge_id TEXT,
  role TEXT,
  zone_id TEXT,
  training_level TEXT DEFAULT 'basic',
  mobility TEXT DEFAULT 'normal',
  last_seen_at TIMESTAMPTZ,
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Events table (sensor/telemetry events)
CREATE TABLE infinity_guardian.events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  facility_id UUID REFERENCES infinity_guardian.facilities(id) ON DELETE CASCADE,
  asset_id UUID REFERENCES infinity_guardian.assets(id) ON DELETE SET NULL,
  channel TEXT NOT NULL,
  value JSONB NOT NULL,
  severity_hint TEXT,
  ts TIMESTAMPTZ DEFAULT NOW(),
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Forecasts table (threat predictions)
CREATE TABLE infinity_guardian.forecasts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  facility_id UUID REFERENCES infinity_guardian.facilities(id) ON DELETE CASCADE,
  source infinity_guardian.forecast_source NOT NULL,
  event_type infinity_guardian.forecast_event_type NOT NULL,
  impact_point JSONB,
  uncertainty_ellipse JSONB,
  eta_s INTEGER,
  energy_class TEXT,
  status TEXT DEFAULT 'active',
  issued_at TIMESTAMPTZ DEFAULT NOW(),
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Scenarios table
CREATE TABLE infinity_guardian.scenarios (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  mode infinity_guardian.operating_mode NOT NULL,
  config JSONB DEFAULT '{}'::jsonb,
  is_demo BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Runs table (execution instances)
CREATE TABLE infinity_guardian.runs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  scenario_id UUID REFERENCES infinity_guardian.scenarios(id) ON DELETE SET NULL,
  facility_id UUID REFERENCES infinity_guardian.facilities(id) ON DELETE SET NULL,
  forecast_id UUID REFERENCES infinity_guardian.forecasts(id) ON DELETE SET NULL,
  mode infinity_guardian.operating_mode NOT NULL,
  state infinity_guardian.run_state DEFAULT 'pending',
  started_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ,
  decision_packet JSONB,
  remediation_plan JSONB,
  war_room_url TEXT,
  latency_ms INTEGER,
  cost_usd NUMERIC(10,4),
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Agent events table (audit trail)
CREATE TABLE infinity_guardian.agent_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  run_id UUID REFERENCES infinity_guardian.runs(id) ON DELETE CASCADE,
  agent TEXT NOT NULL,
  level infinity_guardian.event_level DEFAULT 'info',
  message TEXT NOT NULL,
  signed_receipt_ref TEXT,
  ts TIMESTAMPTZ DEFAULT NOW(),
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Signed receipts table (cryptographic audit)
CREATE TABLE infinity_guardian.signed_receipts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  run_id UUID REFERENCES infinity_guardian.runs(id) ON DELETE CASCADE,
  sequence INTEGER NOT NULL,
  agent_name TEXT NOT NULL,
  agent_version TEXT,
  agent_card_hash TEXT,
  action_tool_name TEXT,
  action_target TEXT,
  action_payload_digest TEXT,
  prior_digest TEXT,
  signature TEXT,
  key_version TEXT,
  approver_user_id TEXT,
  approver_approved_at TIMESTAMPTZ,
  ts TIMESTAMPTZ DEFAULT NOW(),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Incidents table (war room)
CREATE TABLE infinity_guardian.incidents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  facility_id UUID REFERENCES infinity_guardian.facilities(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  severity TEXT DEFAULT 'medium',
  status TEXT DEFAULT 'open',
  asset_ids UUID[] DEFAULT '{}',
  root_cause TEXT,
  resolution TEXT,
  evidence JSONB DEFAULT '[]'::jsonb,
  ts TIMESTAMPTZ DEFAULT NOW(),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Domain hypotheses table
CREATE TABLE infinity_guardian.domain_hypotheses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  run_id UUID REFERENCES infinity_guardian.runs(id) ON DELETE CASCADE,
  domain infinity_guardian.investigation_domain NOT NULL,
  investigator_agent TEXT,
  hypotheses JSONB DEFAULT '[]'::jsonb,
  notes TEXT[] DEFAULT '{}',
  status TEXT DEFAULT 'investigating',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Root cause hypotheses table
CREATE TABLE infinity_guardian.root_cause_hypotheses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  run_id UUID REFERENCES infinity_guardian.runs(id) ON DELETE CASCADE,
  description TEXT NOT NULL,
  confidence NUMERIC(3,2) CHECK (confidence >= 0 AND confidence <= 1),
  rank INTEGER,
  evidence_refs TEXT[] DEFAULT '{}',
  cross_domain_chain JSONB,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- QHSE flags table (governance)
CREATE TABLE infinity_guardian.qhse_flags (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  standard TEXT NOT NULL,
  clause TEXT,
  severity infinity_guardian.qhse_severity DEFAULT 'medium',
  status infinity_guardian.qhse_status DEFAULT 'open',
  excerpt TEXT,
  suggested_remediation TEXT,
  owner TEXT,
  source_page_id TEXT,
  source_page_title TEXT,
  created_by_agent TEXT,
  signed_receipt_ref TEXT,
  dismiss_reason TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Integrations table
CREATE TABLE infinity_guardian.integrations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  type TEXT NOT NULL,
  enabled BOOLEAN DEFAULT true,
  config JSONB DEFAULT '{}'::jsonb,
  health_status TEXT DEFAULT 'unknown',
  last_health_check TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Admin config table
CREATE TABLE infinity_guardian.admin_config (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  key TEXT NOT NULL UNIQUE,
  value JSONB NOT NULL,
  description TEXT,
  updated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- User profiles table (extends auth.users)
CREATE TABLE infinity_guardian.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT,
  full_name TEXT,
  avatar_url TEXT,
  role TEXT DEFAULT 'operator',
  organization TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================================
-- INDEXES
-- ============================================================================

CREATE INDEX idx_assets_facility ON infinity_guardian.assets(facility_id);
CREATE INDEX idx_occupants_facility ON infinity_guardian.occupants(facility_id);
CREATE INDEX idx_events_facility ON infinity_guardian.events(facility_id);
CREATE INDEX idx_events_ts ON infinity_guardian.events(ts DESC);
CREATE INDEX idx_forecasts_facility ON infinity_guardian.forecasts(facility_id);
CREATE INDEX idx_runs_facility ON infinity_guardian.runs(facility_id);
CREATE INDEX idx_runs_state ON infinity_guardian.runs(state);
CREATE INDEX idx_agent_events_run ON infinity_guardian.agent_events(run_id);
CREATE INDEX idx_agent_events_ts ON infinity_guardian.agent_events(ts DESC);
CREATE INDEX idx_signed_receipts_run ON infinity_guardian.signed_receipts(run_id);
CREATE INDEX idx_incidents_facility ON infinity_guardian.incidents(facility_id);
CREATE INDEX idx_qhse_flags_status ON infinity_guardian.qhse_flags(status);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE infinity_guardian.facilities ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.occupants ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.forecasts ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.scenarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.agent_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.signed_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.domain_hypotheses ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.root_cause_hypotheses ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.qhse_flags ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.integrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.admin_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE infinity_guardian.profiles ENABLE ROW LEVEL SECURITY;

-- Read policies (authenticated users can read most data)
CREATE POLICY "authenticated_read_facilities" ON infinity_guardian.facilities FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_assets" ON infinity_guardian.assets FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_occupants" ON infinity_guardian.occupants FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_events" ON infinity_guardian.events FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_forecasts" ON infinity_guardian.forecasts FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_scenarios" ON infinity_guardian.scenarios FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_runs" ON infinity_guardian.runs FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_agent_events" ON infinity_guardian.agent_events FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_signed_receipts" ON infinity_guardian.signed_receipts FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_incidents" ON infinity_guardian.incidents FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_domain_hypotheses" ON infinity_guardian.domain_hypotheses FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_root_cause_hypotheses" ON infinity_guardian.root_cause_hypotheses FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_qhse_flags" ON infinity_guardian.qhse_flags FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_integrations" ON infinity_guardian.integrations FOR SELECT TO authenticated USING (true);
CREATE POLICY "authenticated_read_admin_config" ON infinity_guardian.admin_config FOR SELECT TO authenticated USING (true);

-- Write policies for operational tables
CREATE POLICY "authenticated_write_forecasts" ON infinity_guardian.forecasts FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "authenticated_write_runs" ON infinity_guardian.runs FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "authenticated_write_agent_events" ON infinity_guardian.agent_events FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "authenticated_write_incidents" ON infinity_guardian.incidents FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "authenticated_write_qhse_flags" ON infinity_guardian.qhse_flags FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- Profile policies (users can only access their own profile)
CREATE POLICY "profiles_select_own" ON infinity_guardian.profiles FOR SELECT TO authenticated USING (auth.uid() = id);
CREATE POLICY "profiles_insert_own" ON infinity_guardian.profiles FOR INSERT TO authenticated WITH CHECK (auth.uid() = id);
CREATE POLICY "profiles_update_own" ON infinity_guardian.profiles FOR UPDATE TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- ============================================================================
-- TRIGGERS
-- ============================================================================

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION infinity_guardian.update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER tr_facilities_updated_at BEFORE UPDATE ON infinity_guardian.facilities FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_assets_updated_at BEFORE UPDATE ON infinity_guardian.assets FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_occupants_updated_at BEFORE UPDATE ON infinity_guardian.occupants FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_scenarios_updated_at BEFORE UPDATE ON infinity_guardian.scenarios FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_runs_updated_at BEFORE UPDATE ON infinity_guardian.runs FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_incidents_updated_at BEFORE UPDATE ON infinity_guardian.incidents FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_domain_hypotheses_updated_at BEFORE UPDATE ON infinity_guardian.domain_hypotheses FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_qhse_flags_updated_at BEFORE UPDATE ON infinity_guardian.qhse_flags FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_integrations_updated_at BEFORE UPDATE ON infinity_guardian.integrations FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_admin_config_updated_at BEFORE UPDATE ON infinity_guardian.admin_config FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();
CREATE TRIGGER tr_profiles_updated_at BEFORE UPDATE ON infinity_guardian.profiles FOR EACH ROW EXECUTE FUNCTION infinity_guardian.update_updated_at();

-- Auto-create profile on user signup
CREATE OR REPLACE FUNCTION infinity_guardian.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO infinity_guardian.profiles (id, email, full_name, role)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'role', 'operator')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop existing trigger if it exists, then recreate
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION infinity_guardian.handle_new_user();

-- ============================================================================
-- GRANT PERMISSIONS
-- ============================================================================

GRANT ALL ON ALL TABLES IN SCHEMA infinity_guardian TO authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA infinity_guardian TO authenticated;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA infinity_guardian TO authenticated;
