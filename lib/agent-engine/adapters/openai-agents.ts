// OpenAI Agents SDK adapter.
//
// Python side uses the OpenAI Agents SDK handoff/tool-routing primitives to
// mirror the specialist roles (explicit agent transfers). Streaming tool-call
// chunks are parsed in the run loop and translated into the shared
// `agent_events` schema before persistence.

import { BaseOrchestratorAdapter } from '../base-adapter'
import type { AgentFramework } from '../types'

export class OpenAIAgentsAdapter extends BaseOrchestratorAdapter {
  readonly framework: AgentFramework = 'OPENAI_AGENTS_SDK'
}
