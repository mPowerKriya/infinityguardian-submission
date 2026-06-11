// InfinityGuardian Type Definitions
// Based on PRD v3.1 Data Contracts

// =============================================================================
// ENUMS
// =============================================================================

export type OperatingMode = 'crisis' | 'commander' | 'continuous';

export type EventType = 'kinetic' | 'dispersion' | 'thermal' | 'inundation' | 'meteorological' | 'anomaly';

export type ThreatSource = 'civil_defense_alert' | 'radar_feed' | 'sensor' | 'satellite' | 'meteorological';

export type SeverityTier = 'fatality' | 'severe_injury' | 'structural_damage';

export type InvestigationDomain = 'network' | 'app' | 'infra';

export type RemediationRiskClass = 'reversible_auto' | 'reversible_manual' | 'irreversible';

export type FlagSeverity = 'low' | 'medium' | 'high' | 'critical';

export type FlagStatus = 'pending_review' | 'accepted' | 'dismissed' | 'escalated';

export type AgentEventLevel = 'info' | 'tool_call' | 'tool_result' | 'state_transition' | 'handoff' | 'error';

export type FacilitySkin = 'petrochemical' | 'datacenter' | 'power_substation';

export type UserRole = 'sysadmin' | 'admin' | 'approver' | 'viewer' | 'operator';

export type IntegrationType = 'mcp_server' | 'data_source' | 'notification' | 'external_api';

export type IncidentSeverity = 'SEV1' | 'SEV2' | 'SEV3' | 'SEV4';

export type IncidentStatus = 'open' | 'investigating' | 'mitigating' | 'resolved' | 'closed';

// Mode 1 State Machine
export type Mode1State =
  | 'INCOMING_EVENT_RECEIVED'
  | 'IMPACT_MODELED'
  | 'FAN_OUT_ACTIVE'
  | 'AWAITING_CONSOLIDATED_APPROVAL'
  | 'RESPONSE_EXECUTING'
  | 'IMPACT_OCCURRED'
  | 'POST_EVENT_ASSESSMENT'
  | 'POST_EVENT_RECOVERY_PLANNING'
  | 'CLOSED';

// Mode 2 State Machine
export type Mode2State =
  | 'SEV1_RECEIVED'
  | 'WAR_ROOM_INSTANTIATED'
  | 'DOMAIN_FAN_OUT_ACTIVE'
  | 'SYNTHESIS'
  | 'REMEDIATION_PROPOSED'
  | 'AWAITING_APPROVAL'
  | 'REMEDIATION_EXECUTING'
  | 'POSTMORTEM_DRAFTING'
  | 'CLOSED';

export type RunState = Mode1State | Mode2State;

// =============================================================================
// GEOMETRY TYPES
// =============================================================================

export interface GeoPoint {
  lat: number;
  lon: number;
  alt_m?: number;
  zone_id?: string;
}

export interface UncertaintyEllipse {
  semi_major_m: number;
  semi_minor_m: number;
  orientation_deg: number;
}

// =============================================================================
// FACILITY & ASSET TYPES
// =============================================================================

export interface Zone {
  id: string;
  name: string;
  type: 'storage' | 'processing' | 'admin' | 'logistics' | 'compute' | 'infrastructure' | 'power' | 'switching';
  polygon?: GeoPoint[];
}

export interface Facility {
  id: string;
  name: string;
  skin: FacilitySkin;
  location: GeoPoint;
  zones: Zone[];
  metadata?: Record<string, unknown>;
  created_at: string;
  updated_at: string;
}

export interface Asset {
  id: string;
  facility_id: string;
  name: string;
  type: string;
  location: GeoPoint;
  criticality: 1 | 2 | 3 | 4 | 5;
  dependencies: string[];
  metadata?: Record<string, unknown>;
  created_at: string;
  updated_at: string;
}

export interface Occupant {
  id: string;
  facility_id: string;
  badge_id: string;
  name: string;
  zone_id?: string;
  role?: string;
  training_level?: string;
  mobility: 'full' | 'limited' | 'assisted';
  last_seen_at?: string;
  metadata?: Record<string, unknown>;
  created_at: string;
  updated_at: string;
}

// =============================================================================
// EVENT & INCIDENT TYPES
// =============================================================================

export interface TelemetryEvent {
  id: string;
  facility_id: string;
  asset_id?: string;
  ts: string;
  channel: string;
  value: Record<string, unknown>;
  severity_hint?: string;
  metadata?: Record<string, unknown>;
  created_at: string;
}

export interface Incident {
  id: string;
  facility_id?: string;
  ts: string;
  severity: IncidentSeverity;
  status: IncidentStatus;
  title: string;
  description?: string;
  asset_ids: string[];
  evidence: EvidenceItem[];
  root_cause?: string;
  resolution?: string;
  created_at: string;
  updated_at: string;
}

export interface EvidenceItem {
  type: 'log' | 'metric' | 'trace' | 'badge_event' | 'change_record' | 'alert';
  source: string;
  timestamp: string;
  data: Record<string, unknown>;
  relevance_score?: number;
}

// =============================================================================
// MODE 1: CRISIS RESPONSE TYPES
// =============================================================================

export interface ImpactForecast {
  id: string;
  facility_id?: string;
  source: ThreatSource;
  issued_at: string;
  event_type: EventType;
  impact_point: GeoPoint;
  uncertainty_ellipse: UncertaintyEllipse;
  energy_class: string;
  eta_s: number;
  status: 'active' | 'expired' | 'superseded';
  metadata?: Record<string, unknown>;
  created_at: string;
}

export interface ZoneImpact {
  zone_id: string;
  zone_name: string;
  p_fatality: number;
  p_severe_injury: number;
  p_structural_damage: number;
  occupant_count: number;
  critical_assets: string[];
}

export interface PersonAction {
  occupant_id: string;
  occupant_name: string;
  action: 'evacuate' | 'shelter_in_place' | 'relocate';
  from_zone: string;
  to_zone?: string;
  route_description?: string;
  priority: 'immediate' | 'high' | 'normal';
  mobility_consideration?: string;
}

export interface AssetAction {
  asset_id: string;
  asset_name: string;
  action: 'isolate' | 'shutdown' | 'transfer_load' | 'alert' | 'monitor';
  reason: string;
  estimated_impact?: string;
}

export interface ZoneDecision {
  zone_id: string;
  zone_name: string;
  overall_action: 'evacuate' | 'shelter_in_place' | 'partial_evacuate';
  person_actions: PersonAction[];
  asset_actions: AssetAction[];
  notification_channels: string[];
  reasoning: string;
}

export interface ConsolidatedDecisionPacket {
  forecast_id: string;
  generated_at: string;
  eta_remaining_s: number;
  zone_impacts: ZoneImpact[];
  zone_decisions: ZoneDecision[];
  global_notifications: NotificationAction[];
  approval_required: boolean;
  confidence_score: number;
}

export interface NotificationAction {
  channel: 'siren' | 'pa_system' | 'sms' | 'slack' | 'pagerduty' | 'email';
  target: string;
  message: string;
  priority: 'critical' | 'high' | 'normal';
}

// =============================================================================
// MODE 2: WAR ROOM INVESTIGATION TYPES
// =============================================================================

export interface DomainHypothesis {
  id: string;
  domain: InvestigationDomain;
  description: string;
  confidence: number;
  evidence_refs: string[];
  status: 'investigating' | 'supported' | 'refuted' | 'inconclusive';
}

export interface DomainInvestigation {
  id: string;
  run_id: string;
  domain: InvestigationDomain;
  investigator_agent: string;
  hypotheses: DomainHypothesis[];
  notes: string[];
  status: 'pending' | 'in_progress' | 'complete';
  created_at: string;
  updated_at: string;
}

export interface CrossDomainLink {
  from_domain: InvestigationDomain;
  from_event_id: string;
  to_domain: InvestigationDomain;
  to_event_id: string;
  correlation_type: 'temporal' | 'causal' | 'spatial';
  confidence: number;
  description: string;
}

export interface RootCauseHypothesis {
  id: string;
  run_id: string;
  rank: number;
  description: string;
  confidence: number;
  evidence_refs: string[];
  cross_domain_chain: CrossDomainLink[];
  created_at: string;
}

export interface RemediationStep {
  id: string;
  order: number;
  action: string;
  target: string;
  risk_class: RemediationRiskClass;
  estimated_duration_s: number;
  rollback_procedure?: string;
  requires_approval: boolean;
}

export interface RemediationPlan {
  id: string;
  run_id: string;
  root_cause_hypothesis_id: string;
  steps: RemediationStep[];
  total_estimated_duration_s: number;
  overall_risk_class: RemediationRiskClass;
  approval_status: 'pending' | 'approved' | 'rejected';
  approved_by?: string;
  approved_at?: string;
}

// =============================================================================
// MODE 3: CONTINUOUS GOVERNANCE TYPES
// =============================================================================

export interface QHSEFlag {
  id: string;
  source_page_id: string;
  source_page_title: string;
  standard: string;
  clause: string;
  excerpt: string;
  severity: FlagSeverity;
  suggested_remediation: string;
  status: FlagStatus;
  owner?: string;
  created_by_agent: string;
  signed_receipt_ref?: string;
  dismiss_reason?: string;
  created_at: string;
  updated_at: string;
}

export interface SignedReceipt {
  id: string;
  run_id?: string;
  sequence: number;
  ts: string;
  agent_name: string;
  agent_version: string;
  agent_card_hash: string;
  action_tool_name: string;
  action_target: string;
  action_payload_digest: string;
  approver_user_id?: string;
  approver_approved_at?: string;
  key_version: string;
  signature: string;
  prior_digest?: string;
  created_at: string;
}

export interface ComplianceStandard {
  id: string;
  name: string;
  version: string;
  clauses: ComplianceClause[];
}

export interface ComplianceClause {
  id: string;
  number: string;
  title: string;
  description: string;
  keywords: string[];
}

// =============================================================================
// RUN & AGENT EVENT TYPES
// =============================================================================

export interface Run {
  id: string;
  scenario_id?: string;
  mode: OperatingMode;
  state: RunState;
  facility_id?: string;
  forecast_id?: string;
  war_room_url?: string;
  decision_packet?: ConsolidatedDecisionPacket;
  remediation_plan?: RemediationPlan;
  cost_usd?: number;
  latency_ms?: number;
  started_at: string;
  completed_at?: string;
  metadata?: Record<string, unknown>;
  created_at: string;
  updated_at: string;
}

export interface AgentEvent {
  id: string;
  run_id: string;
  ts: string;
  agent: string;
  level: AgentEventLevel;
  message: string;
  metadata?: Record<string, unknown>;
  signed_receipt_ref?: string;
  created_at: string;
}

// =============================================================================
// ADMIN & CONFIG TYPES
// =============================================================================

export interface Profile {
  id: string;
  email?: string;
  full_name?: string;
  avatar_url?: string;
  role: UserRole;
  organization?: string;
  created_at: string;
  updated_at: string;
}

export interface AdminConfig {
  id: string;
  key: string;
  value: Record<string, unknown>;
  description?: string;
  updated_by?: string;
  created_at: string;
  updated_at: string;
}

export interface Integration {
  id: string;
  name: string;
  type: IntegrationType;
  config: Record<string, unknown>;
  enabled: boolean;
  health_status: 'healthy' | 'degraded' | 'unhealthy' | 'unknown';
  last_health_check?: string;
  created_at: string;
  updated_at: string;
}

export interface Scenario {
  id: string;
  name: string;
  mode: OperatingMode;
  description?: string;
  config: Record<string, unknown>;
  is_demo: boolean;
  created_at: string;
  updated_at: string;
}

export interface WarRoomDefinition {
  id: string;
  slug: string;
  name: string;
  category?: string | null;
  description?: string | null;
  system_prompt?: string | null;
  default_config?: Record<string, unknown>;
  is_active?: boolean;
  tenant_id?: string | null;
  created_at?: string;
  updated_at?: string;
}

export type RunSessionStatus =
  | 'draft'
  | 'analyzing'
  | 'plan_ready'
  | 'paused'
  | 'scenarios_ready'
  | 'investigating'
  | 'completed'
  | 'abandoned';

export interface RunContextAttachment {
  type: 'url' | 'notebook' | 'file' | 'reference';
  value: string;
  label?: string;
  summary?: string;
}

export interface AnalysisLens {
  id: string;
  name: string;
  focus: string;
  confidence: number;
  rationale?: string;
  citation_ids?: string[];
}

export type KnowledgeSourceType = 'url' | 'file' | 'notebooklm' | 'playbook';
export type KnowledgeSourceStatus = 'queued' | 'ingesting' | 'ready' | 'failed';

export interface RunKnowledgeSource {
  id: string;
  run_id?: string | null;
  war_room_id?: string | null;
  tenant_id?: string | null;
  source_type: KnowledgeSourceType;
  uri?: string | null;
  filename?: string | null;
  content_text?: string | null;
  summary?: string | null;
  status: KnowledgeSourceStatus;
  citation_label?: string | null;
  metadata?: Record<string, unknown>;
  created_by?: string | null;
  created_at?: string;
  updated_at?: string;
}

export interface KnowledgeCitation {
  sourceId: string;
  label: string;
  uri?: string;
  snippet?: string;
}

export interface RunDraft {
  status: RunSessionStatus;
  prompt: string;
  attachments: RunContextAttachment[];
  parsed_references: Record<string, unknown>[];
  lenses: AnalysisLens[];
  selected_lens_ids: string[];
  war_room_id?: string;
  notebook_urls?: string[];
  knowledge_source_ids?: string[];
  knowledge_citations?: KnowledgeCitation[];
  plan_approved_at?: string;
  plan_approved_by?: string;
  scenario_approved_at?: string;
  scenario_approved_by?: string;
  approved_scenario_id?: string;
}

// =============================================================================
// AGENT MESH TYPES (Google ADK / A2A)
// =============================================================================

export interface AgentCard {
  name: string;
  version: string;
  description: string;
  capabilities: string[];
  tools: string[];
  input_schema: Record<string, unknown>;
  output_schema: Record<string, unknown>;
}

export interface A2AMessage {
  id: string;
  from_agent: string;
  to_agent: string;
  message_type: 'request' | 'response' | 'handoff' | 'broadcast';
  payload: Record<string, unknown>;
  correlation_id?: string;
  timestamp: string;
}

export interface MCPToolCall {
  server: string;
  tool: string;
  arguments: Record<string, unknown>;
  result?: Record<string, unknown>;
  error?: string;
  duration_ms?: number;
}

// =============================================================================
// UI STATE TYPES
// =============================================================================

export interface AppState {
  currentMode: OperatingMode;
  activeRunId?: string;
  selectedFacilityId?: string;
  isApprovalPending: boolean;
  agentStreamConnected: boolean;
}

export interface CountdownState {
  eta_s: number;
  elapsed_s: number;
  is_critical: boolean;
}

export interface AgentStreamEvent {
  type: 'agent_event' | 'state_change' | 'decision_ready' | 'approval_required' | 'error';
  data: AgentEvent | Run | ConsolidatedDecisionPacket | RemediationPlan | { message: string };
  timestamp: string;
}
