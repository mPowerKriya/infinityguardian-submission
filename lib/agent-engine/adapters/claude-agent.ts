// Claude Agent SDK adapter.
//
// Python side runs native Anthropic tool loops wired through standard MCP
// clients, leveraging Claude's contextual tool usage. Assistant run steps /
// tool_use blocks are translated into the shared `agent_events` schema so the
// dashboards and SSE stream behave identically.

import { BaseOrchestratorAdapter } from '../base-adapter'
import type { AgentFramework } from '../types'

export class ClaudeAgentAdapter extends BaseOrchestratorAdapter {
  readonly framework: AgentFramework = 'CLAUDE_AGENT_SDK'
}
