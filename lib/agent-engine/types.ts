// Agent Engine Abstraction - Type Definitions
// Decouples the Next.js BFF + SSE transport from the underlying reasoning runtime
// (Google ADK / LangGraph / OpenAI Agents SDK / Claude Agent SDK).

import type { OperatingMode, AgentEventLevel } from '@/lib/types'

/**
 * Supported orchestration frameworks. Mirrors the `agent_framework_enum`
 * persisted in Supabase so the Next.js BFF and the Python agent service agree
 * on which runtime to execute.
 */
export type AgentFramework =
  | 'GOOGLE_ADK'
  | 'LANGGRAPH'
  | 'OPENAI_AGENTS_SDK'
  | 'CLAUDE_AGENT_SDK'

export const SUPPORTED_FRAMEWORKS: AgentFramework[] = [
  'GOOGLE_ADK',
  'LANGGRAPH',
  'OPENAI_AGENTS_SDK',
  'CLAUDE_AGENT_SDK',
]

export const FRAMEWORK_LABELS: Record<AgentFramework, string> = {
  GOOGLE_ADK: 'Google ADK',
  LANGGRAPH: 'LangGraph',
  OPENAI_AGENTS_SDK: 'OpenAI Agents SDK',
  CLAUDE_AGENT_SDK: 'Claude Agent SDK',
}

/**
 * Persisted runtime selection. This is the single source of truth that the
 * admin "rewire" UI controls. Changing `active_framework` swaps the internal
 * reasoning runner without touching the UI shell, Supabase schema, or SSE pipes.
 */
export interface OrchestratorConfig {
  active_framework: AgentFramework
  /** Model id passed to the active framework, e.g. "gemini-2.5-pro". */
  model: string
  updated_at: string
  updated_by?: string
}

/**
 * Uniform input contract every adapter accepts. The Next.js run routes build
 * this; adapters translate it into their framework-specific invocation.
 */
export interface RunPayload {
  run_id: string
  mode: OperatingMode
  scenario_id?: string
  facility_id?: string
  forecast_id?: string
  /** Model id selected by the admin for the active framework, forwarded to the runtime. */
  model?: string
  parameters?: Record<string, unknown>
}

/**
 * Uniform event every adapter must emit into the shared `agent_events` table so
 * the SSE stream + dashboards stay identical regardless of framework.
 */
export interface EmittedAgentEvent {
  run_id: string
  agent: string
  level: AgentEventLevel
  message: string
  metadata?: Record<string, unknown>
}

/**
 * Result of dispatching a run to an engine. `mode: 'simulation'` means no live
 * runtime URL was configured and the existing client-side demo simulation will
 * drive the UI instead (keeps demos working with zero infra).
 */
export interface EngineDispatchResult {
  dispatched: boolean
  mode: 'runtime' | 'simulation' | 'error'
  framework: AgentFramework
  detail: string
}

/**
 * The common interface every framework adapter implements. Adding a new
 * framework = add one class that satisfies this interface + register it in the
 * factory. Nothing else in the app changes.
 */
export interface AgentEngineAdapter {
  readonly framework: AgentFramework
  executeCrisisMode(payload: RunPayload): Promise<EngineDispatchResult>
  executeWarRoomMode(payload: RunPayload): Promise<EngineDispatchResult>
  executeGovernanceMode(payload: RunPayload): Promise<EngineDispatchResult>
}

/**
 * One logical tool the agents can call, mapped to the MCP server that provides
 * it. The admin maps this registry to whichever engine is active; every adapter
 * receives the same registry so tool behavior is consistent across frameworks.
 */
export interface ToolRegistryEntry {
  tool: string
  mcp_server: string
  capabilities: string[]
  modes: OperatingMode[]
}

/** Per-framework environment readiness, surfaced to the admin UI. */
export interface FrameworkEnvStatus {
  framework: AgentFramework
  ready: boolean
  missing: string[]
  present: string[]
  optional_missing: string[]
}
