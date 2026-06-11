// Runtime factory. Reads the admin-selected framework and returns the matching
// adapter. This is the single switch point for the whole app: run routes call
// getActiveOrchestrator() and never reference a concrete framework directly.

import { getOrchestratorConfig } from './config'
import type { AgentEngineAdapter, AgentFramework } from './types'
import { GoogleADKAdapter } from './adapters/google-adk'
import { LangGraphAdapter } from './adapters/langgraph'
import { OpenAIAgentsAdapter } from './adapters/openai-agents'
import { ClaudeAgentAdapter } from './adapters/claude-agent'

export function createAdapter(framework: AgentFramework): AgentEngineAdapter {
  switch (framework) {
    case 'GOOGLE_ADK':
      return new GoogleADKAdapter()
    case 'LANGGRAPH':
      return new LangGraphAdapter()
    case 'OPENAI_AGENTS_SDK':
      return new OpenAIAgentsAdapter()
    case 'CLAUDE_AGENT_SDK':
      return new ClaudeAgentAdapter()
    default:
      // Unknown / corrupt config -> safe default rather than crashing a run.
      console.error(`[v0] Unknown agent framework "${framework}", defaulting to GOOGLE_ADK`)
      return new GoogleADKAdapter()
  }
}

/** Resolve the currently active orchestrator adapter from persisted config. */
export async function getActiveOrchestrator(): Promise<{
  adapter: AgentEngineAdapter
  framework: AgentFramework
  model: string
}> {
  const config = await getOrchestratorConfig()
  return {
    adapter: createAdapter(config.active_framework),
    framework: config.active_framework,
    model: config.model,
  }
}
