// Agent Engine - runtime configuration + environment readiness.

import {
  getJsonbRow,
  insertOrchestratorConfig,
} from '@/lib/supabase/infinity-rpc'
import {
  type AgentFramework,
  type OrchestratorConfig,
  type FrameworkEnvStatus,
  SUPPORTED_FRAMEWORKS,
} from './types'

const FRAMEWORK_ENV: Record<AgentFramework, { required: string[]; optional: string[] }> = {
  GOOGLE_ADK: {
    required: ['AGENT_RUNTIME_SERVICE_URL', 'GOOGLE_CLOUD_PROJECT'],
    optional: [
      'GOOGLE_CLOUD_LOCATION',
      'GOOGLE_GENAI_USE_VERTEXAI',
      'VERTEX_AGENT_ENGINE_ID',
      'ADK_MODEL',
      'GOOGLE_APPLICATION_CREDENTIALS',
      'GOOGLE_API_KEY',
    ],
  },
  LANGGRAPH: {
    required: ['AGENT_RUNTIME_SERVICE_URL'],
    optional: ['LANGGRAPH_API_URL', 'LANGSMITH_API_KEY', 'LANGGRAPH_MODEL', 'OPENAI_API_KEY', 'ANTHROPIC_API_KEY'],
  },
  OPENAI_AGENTS_SDK: {
    required: ['AGENT_RUNTIME_SERVICE_URL', 'OPENAI_API_KEY'],
    optional: ['OPENAI_AGENTS_MODEL'],
  },
  CLAUDE_AGENT_SDK: {
    required: ['AGENT_RUNTIME_SERVICE_URL', 'ANTHROPIC_API_KEY'],
    optional: ['CLAUDE_AGENT_MODEL'],
  },
}

const DEFAULT_MODEL: Record<AgentFramework, string> = {
  GOOGLE_ADK: 'gemini-2.5-pro',
  LANGGRAPH: 'gpt-4o',
  OPENAI_AGENTS_SDK: 'gpt-4o',
  CLAUDE_AGENT_SDK: 'claude-sonnet-4-5',
}

function envDefaultFramework(): AgentFramework {
  const v = process.env.AGENT_RUNTIME_PROVIDER as AgentFramework | undefined
  return v && SUPPORTED_FRAMEWORKS.includes(v) ? v : 'GOOGLE_ADK'
}

let inMemoryConfig: OrchestratorConfig = {
  active_framework: envDefaultFramework(),
  model: process.env.ADK_MODEL || DEFAULT_MODEL[envDefaultFramework()],
  updated_at: new Date().toISOString(),
}

export function isValidFramework(value: unknown): value is AgentFramework {
  return typeof value === 'string' && SUPPORTED_FRAMEWORKS.includes(value as AgentFramework)
}

/** Read the active orchestrator config (Supabase RPC first, in-memory fallback). */
export async function getOrchestratorConfig(): Promise<OrchestratorConfig> {
  try {
    const { row, error } = await getJsonbRow('get_orchestrator_config')
    if (error || !row || !isValidFramework(row.active_framework)) {
      return inMemoryConfig
    }

    return {
      active_framework: row.active_framework as AgentFramework,
      model: String(row.model || DEFAULT_MODEL[row.active_framework as AgentFramework]),
      updated_at: String(row.updated_at ?? new Date().toISOString()),
      updated_by: row.updated_by != null ? String(row.updated_by) : undefined,
    }
  } catch {
    return inMemoryConfig
  }
}

/** Update the active orchestrator config. Persists via RPC when service role is available. */
export async function setOrchestratorConfig(
  next: { active_framework: AgentFramework; model?: string },
  updatedBy?: string,
): Promise<OrchestratorConfig> {
  const resolved: OrchestratorConfig = {
    active_framework: next.active_framework,
    model: next.model?.trim() || DEFAULT_MODEL[next.active_framework],
    updated_at: new Date().toISOString(),
    updated_by: updatedBy,
  }

  inMemoryConfig = resolved

  try {
    const updatedByUuid =
      updatedBy && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(updatedBy)
        ? updatedBy
        : undefined

    const { error } = await insertOrchestratorConfig(
      resolved.active_framework,
      resolved.model,
      updatedByUuid,
    )
    if (error) {
      console.error('[v0] Failed to persist orchestrator config:', error)
    }
  } catch (error) {
    console.error('[v0] Failed to persist orchestrator config to Supabase:', error)
  }

  return resolved
}

export function getFrameworkEnvStatus(framework: AgentFramework): FrameworkEnvStatus {
  const spec = FRAMEWORK_ENV[framework]
  const present = spec.required.filter((k) => !!process.env[k])
  const missing = spec.required.filter((k) => !process.env[k])
  const optional_missing = spec.optional.filter((k) => !process.env[k])
  return {
    framework,
    ready: missing.length === 0,
    missing,
    present,
    optional_missing,
  }
}

export function getAllFrameworkEnvStatus(): FrameworkEnvStatus[] {
  return SUPPORTED_FRAMEWORKS.map(getFrameworkEnvStatus)
}

export { FRAMEWORK_ENV, DEFAULT_MODEL }
