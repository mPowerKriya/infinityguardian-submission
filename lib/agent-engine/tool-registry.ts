// Tool / function registry — maps logical tools to MCP servers.
// Loaded from infinity_guardian.integrations via RPC when available.

import { fetchIntegrationsFromDb, type IntegrationRow } from '@/lib/integrations/fetch-integrations'
import type { ToolRegistryEntry } from './types'
import type { OperatingMode } from '@/lib/types'

/** PRD Phase A: 12 logical MCP servers (synthetic endpoints; Notion live via BFF). */
export const DEFAULT_TOOL_REGISTRY: ToolRegistryEntry[] = [
  { tool: 'sensor_read', mcp_server: 'Telemetry MCP', capabilities: ['sensor_read', 'metrics_query'], modes: ['crisis', 'commander'] },
  { tool: 'alarm_query', mcp_server: 'Network Telemetry MCP', capabilities: ['alarm_query', 'trace_analysis'], modes: ['commander'] },
  { tool: 'ticket_create', mcp_server: 'Incident MCP', capabilities: ['ticket_create', 'ticket_update'], modes: ['commander', 'continuous'] },
  { tool: 'page_read', mcp_server: 'Compliance MCP', capabilities: ['page_read', 'database_query'], modes: ['continuous'] },
  { tool: 'setpoint_write', mcp_server: 'Control MCP', capabilities: ['setpoint_write', 'hvac_control'], modes: ['crisis'] },
  { tool: 'environment_monitoring', mcp_server: 'Occupancy MCP', capabilities: ['environment_monitoring'], modes: ['crisis', 'continuous'] },
  { tool: 'message_send', mcp_server: 'Mass Notification MCP', capabilities: ['message_send', 'user_notify'], modes: ['crisis', 'commander', 'continuous'] },
  { tool: 'access_control', mcp_server: 'Egress Access MCP', capabilities: ['access_control'], modes: ['crisis'] },
  { tool: 'log_search', mcp_server: 'App Logs MCP', capabilities: ['log_search'], modes: ['commander'] },
  { tool: 'metrics_query', mcp_server: 'Network Telemetry MCP', capabilities: ['metrics_query'], modes: ['commander'] },
  { tool: 'sensor_read_threat', mcp_server: 'Threat Feed MCP', capabilities: ['sensor_read'], modes: ['crisis'] },
  { tool: 'page_write', mcp_server: 'Notion Bridge MCP', capabilities: ['page_write', 'database_query'], modes: ['commander', 'continuous'] },
  { tool: 'channel_create', mcp_server: 'Slack Bridge MCP', capabilities: ['message_send', 'channel_create'], modes: ['crisis', 'commander', 'continuous'] },
]

const LEGACY_CAPABILITY_MODES: Record<string, OperatingMode[]> = {
  sensor_read: ['crisis', 'commander'],
  alarm_query: ['crisis', 'commander'],
  setpoint_write: ['crisis'],
  environment_monitoring: ['crisis', 'continuous'],
  page_read: ['continuous'],
  page_write: ['continuous'],
  database_query: ['continuous'],
  sign: ['crisis', 'commander', 'continuous'],
  verify: ['crisis', 'commander', 'continuous'],
  query: ['commander', 'continuous'],
  rpc: ['commander', 'continuous'],
}

function modesForCapability(cap: string): OperatingMode[] {
  return LEGACY_CAPABILITY_MODES[cap] ?? ['crisis', 'commander', 'continuous']
}

function integrationToRegistryEntries(integration: IntegrationRow): ToolRegistryEntry[] {
  const caps = integration.config?.capabilities ?? []
  const serverName = integration.name
  const entries: ToolRegistryEntry[] = []

  for (const cap of caps) {
    entries.push({
      tool: cap,
      mcp_server: serverName,
      capabilities: [cap],
      modes: modesForCapability(cap),
    })
  }

  return entries
}

/** Load tool registry from DB integrations; fall back to DEFAULT_TOOL_REGISTRY. */
export async function loadToolRegistryFromIntegrations(): Promise<ToolRegistryEntry[]> {
  const { integrations, error } = await fetchIntegrationsFromDb()
  if (error || integrations.length === 0) {
    return DEFAULT_TOOL_REGISTRY
  }

  const enabled = integrations.filter((i) => i.enabled && i.health_status !== 'unhealthy')
  const fromDb = enabled.flatMap(integrationToRegistryEntries)

  return fromDb.length > 0 ? fromDb : DEFAULT_TOOL_REGISTRY
}

export function toolsForMode(mode: ToolRegistryEntry['modes'][number]): ToolRegistryEntry[] {
  return DEFAULT_TOOL_REGISTRY.filter((t) => t.modes.includes(mode))
}

export async function toolsForModeFromDb(
  mode: ToolRegistryEntry['modes'][number],
): Promise<ToolRegistryEntry[]> {
  const registry = await loadToolRegistryFromIntegrations()
  return registry.filter((t) => t.modes.includes(mode))
}
