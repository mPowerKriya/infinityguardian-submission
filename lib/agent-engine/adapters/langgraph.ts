// LangGraph adapter.
//
// Python side maps the agent mesh into an explicit cyclic StateGraph: nodes are
// specialist agents and conditional edges govern handoffs. Node state
// transitions are intercepted in the compiled graph stream loop and written to
// Supabase `agent_events` via the SAME unified telemetry helper, so the UI is
// unchanged when an admin selects this engine.

import { BaseOrchestratorAdapter } from '../base-adapter'
import type { AgentFramework } from '../types'

export class LangGraphAdapter extends BaseOrchestratorAdapter {
  readonly framework: AgentFramework = 'LANGGRAPH'
}
