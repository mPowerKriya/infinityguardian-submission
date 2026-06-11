/** Agent mesh catalog for A2A discovery and /showcase. */

export interface AgentMeshEntry {
  id: string
  name: string
  mode: 'crisis' | 'commander' | 'continuous' | 'cross-cutting'
  role: 'specialist' | 'orchestrator' | 'tool' | 'merged'
  description: string
  capabilities: string[]
  agentCardPath: string
}

function meshBaseUrl() {
  return process.env.NEXT_PUBLIC_APP_URL || 'https://infinityguardian.infinityomina.com'
}

function cardPath(id: string) {
  return `${meshBaseUrl()}/api/well-known/agents/${id}`
}

const AGENT_MESH_ENTRIES: Omit<AgentMeshEntry, 'agentCardPath'>[] = [
  { id: 'orchestrator', name: 'Orchestrator', mode: 'cross-cutting', role: 'orchestrator', description: 'Top-level ADK supervisor routing Mode 1–3 workflows.', capabilities: ['orchestration', 'handoff', 'synthesis'] },
  { id: 'threat-ingest', name: 'ThreatIngest', mode: 'crisis', role: 'specialist', description: 'Ingests threat feeds and kinetic event telemetry.', capabilities: ['threat_parse', 'eta_estimate'] },
  { id: 'impact-modeler', name: 'ImpactModeler', mode: 'crisis', role: 'specialist', description: 'Models hazard envelopes P50/P95/P99.', capabilities: ['impact_footprint', 'uncertainty'] },
  { id: 'life-safety', name: 'LifeSafetyCoordinator', mode: 'crisis', role: 'specialist', description: 'Life-safety evacuation and muster planning.', capabilities: ['evacuation', 'muster'] },
  { id: 'asset-protection', name: 'AssetProtectionCoordinator', mode: 'crisis', role: 'specialist', description: 'Asset isolation and protection playbooks.', capabilities: ['isolation', 'esd'] },
  { id: 'network-investigator', name: 'NetworkInvestigator', mode: 'commander', role: 'specialist', description: 'Network domain SEV1 investigation.', capabilities: ['netflow', 'bgp', 'dns'] },
  { id: 'app-investigator', name: 'AppInvestigator', mode: 'commander', role: 'specialist', description: 'Application tier investigation.', capabilities: ['apm', 'deployments', 'memory'] },
  { id: 'infra-investigator', name: 'InfraInvestigator', mode: 'commander', role: 'specialist', description: 'Facilities and infrastructure correlation.', capabilities: ['bms', 'hvac', 'badge'] },
  { id: 'responder', name: 'Responder', mode: 'commander', role: 'specialist', description: 'Remediation planning and approval gates.', capabilities: ['playbooks', 'hitl'] },
  { id: 'compliance-defender', name: 'ComplianceDefender', mode: 'continuous', role: 'specialist', description: 'QHSE document scan against standards.', capabilities: ['notion_scan', 'flag_generation'] },
  { id: 'correlation-synthesizer', name: 'CorrelationSynthesizer', mode: 'commander', role: 'specialist', description: 'Cross-domain synthesis and root-cause ranking.', capabilities: ['correlation', 'ranking'] },
  { id: 'remediation-planner', name: 'RemediationPlanner', mode: 'commander', role: 'specialist', description: 'Remediation plan generation from ranked hypotheses.', capabilities: ['planning'] },
  { id: 'remediation-executor', name: 'RemediationExecutor', mode: 'commander', role: 'specialist', description: 'Executes approved remediation steps with HITL gates.', capabilities: ['execution'] },
  { id: 'notification-hub', name: 'NotificationHub', mode: 'cross-cutting', role: 'specialist', description: 'Multi-channel notifications (Slack live when token set).', capabilities: ['slack', 'pagerduty'] },
  { id: 'audit-scribe', name: 'AuditScribe', mode: 'cross-cutting', role: 'tool', description: 'KMS-signed audit receipts for every action.', capabilities: ['sign', 'verify'] },
]

export function getAgentMeshCatalog(): AgentMeshEntry[] {
  return AGENT_MESH_ENTRIES.map((entry) => ({
    ...entry,
    agentCardPath: cardPath(entry.id),
  }))
}

/** @deprecated Use getAgentMeshCatalog() for request-time base URL resolution */
export const AGENT_MESH_CATALOG: AgentMeshEntry[] = getAgentMeshCatalog()

export function buildAgentMeshDiscovery() {
  const agents = getAgentMeshCatalog()
  return {
    protocol: 'A2A',
    version: '1.0',
    mesh: 'InfinityGuardian',
    framework: 'GOOGLE_ADK',
    agents: agents.map((a) => ({
      id: a.id,
      name: a.name,
      mode: a.mode,
      role: a.role,
      description: a.description,
      capabilities: a.capabilities,
      agent_card: a.agentCardPath,
    })),
    discovery: '/.well-known/agent-mesh.json',
    audit_pubkey: '/api/audit/pubkey',
  }
}
