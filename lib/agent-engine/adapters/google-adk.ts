// Google ADK adapter (reference / default engine).
//
// In production the heavy lifting lives in the Python `agents/` service, where
// ADK composes LlmAgent + ParallelAgent + SequentialAgent meshes over MCPToolset
// and streams callbacks into Supabase `agent_events`. This TS adapter is the BFF
// side: it dispatches the run to that service via the shared base class.
//
// Mapping (see docs/ADK_REWIRE_INTEGRATION_GUIDE.md):
//   - Mode 1 Crisis     -> Orchestrator LlmAgent + ParallelAgent(ThreatIngest, ImpactModeler, SafetyMapper, AssetGuardian)
//   - Mode 2 War Room    -> ParallelAgent(network/app/infra investigators) -> SequentialAgent synthesis
//   - Mode 3 Governance  -> ComplianceDefender LlmAgent over Notion MCPToolset

import { BaseOrchestratorAdapter } from '../base-adapter'
import type { AgentFramework } from '../types'

export class GoogleADKAdapter extends BaseOrchestratorAdapter {
  readonly framework: AgentFramework = 'GOOGLE_ADK'
}
