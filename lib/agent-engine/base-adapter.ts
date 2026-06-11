// Abstract base every framework adapter extends. It standardizes:
//   1. how a run is dispatched to the Python agent service (proxyToRuntime)
//   2. the graceful fallback to client-side simulation when no runtime is set
//   3. the uniform telemetry contract (logAgentStep)
//
// Concrete adapters only declare their framework id + per-mode entry behavior.

import {
  type AgentEngineAdapter,
  type AgentFramework,
  type EngineDispatchResult,
  type RunPayload,
} from './types'
import { logAgentStep } from './telemetry'
import { getFrameworkEnvStatus } from './config'
import { agentRuntimeAuthorizationHeader } from '@/lib/agent-runtime-auth'
import { resolveAgentRuntimeBaseUrl } from '@/lib/agent-runtime-url'
import { isStrictLiveMode } from '@/lib/live-mode'

const DEFAULT_TIMEOUT_MS = Number(process.env.AGENT_RUN_TIMEOUT_MS || 15000)

export abstract class BaseOrchestratorAdapter implements AgentEngineAdapter {
  abstract readonly framework: AgentFramework

  async executeCrisisMode(payload: RunPayload): Promise<EngineDispatchResult> {
    return this.dispatch('CRISIS', payload)
  }

  async executeWarRoomMode(payload: RunPayload): Promise<EngineDispatchResult> {
    return this.dispatch('WARROOM', payload)
  }

  async executeGovernanceMode(payload: RunPayload): Promise<EngineDispatchResult> {
    return this.dispatch('GOVERNANCE', payload)
  }

  /**
   * Shared dispatch path. Proxies the run to the unified Python agent service
   * at AGENT_RUNTIME_SERVICE_URL, which reads the active framework and executes
   * the matching SDK adapter. If the URL is unset or the call fails, we log a
   * fallback event and let the existing client-side simulation drive the UI.
   */
  protected async dispatch(
    mode: 'CRISIS' | 'WARROOM' | 'GOVERNANCE',
    payload: RunPayload,
  ): Promise<EngineDispatchResult> {
    const resolved = resolveAgentRuntimeBaseUrl(process.env.AGENT_RUNTIME_SERVICE_URL)
    const envStatus = getFrameworkEnvStatus(this.framework)

    if (!resolved.url || !envStatus.ready) {
      const detail = !resolved.url
        ? resolved.error ?? 'AGENT_RUNTIME_SERVICE_URL not set'
        : `missing env: ${envStatus.missing.join(', ')}`
      const level = isStrictLiveMode() ? 'error' : 'info'
      const message = isStrictLiveMode()
        ? `[${this.framework}] runtime unavailable (${detail}) — strict live mode blocks simulation`
        : `[${this.framework}] runtime unavailable (${detail}); using client-side simulation`
      await logAgentStep({
        run_id: payload.run_id,
        agent: 'Orchestrator',
        level,
        message,
        metadata: {
          framework: this.framework,
          mode,
          simulated: !isStrictLiveMode(),
          strict_live: isStrictLiveMode(),
        },
      })
      return {
        dispatched: false,
        mode: isStrictLiveMode() ? 'error' : 'simulation',
        framework: this.framework,
        detail,
      }
    }

    try {
      const res = await fetch(`${resolved.url}/api/v1/agent/run`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...agentRuntimeAuthorizationHeader(),
        },
        body: JSON.stringify({
          run_id: payload.run_id,
          mode,
          framework: this.framework,
          model: payload.model,
          scenario_id: payload.scenario_id,
          facility_id: payload.facility_id,
          forecast_id: payload.forecast_id,
          parameters: payload.parameters ?? {},
        }),
        signal: AbortSignal.timeout(DEFAULT_TIMEOUT_MS),
      })

      if (!res.ok) {
        const hint =
          res.status === 401
            ? ' — check AGENT_RUNTIME_API_KEY matches on Vercel and Cloud Run (GET /api/admin/runtime-auth-check)'
            : ''
        throw new Error(`runtime responded ${res.status}${hint}`)
      }

      await logAgentStep({
        run_id: payload.run_id,
        agent: 'Orchestrator',
        level: 'state_transition',
        message: `[${this.framework}] run queued on agent runtime for ${mode} mode`,
        metadata: { framework: this.framework, mode, simulated: false },
      })
      return { dispatched: true, mode: 'runtime', framework: this.framework, detail: 'queued on agent runtime' }
    } catch (error) {
      const detail = error instanceof Error ? error.message : 'runtime dispatch failed'
      const strict = isStrictLiveMode()
      await logAgentStep({
        run_id: payload.run_id,
        agent: 'Orchestrator',
        level: 'error',
        message: strict
          ? `[${this.framework}] runtime dispatch failed (${detail}) — strict live mode`
          : `[${this.framework}] runtime dispatch failed (${detail}); falling back to simulation`,
        metadata: {
          framework: this.framework,
          mode,
          simulated: !strict,
          strict_live: strict,
        },
      })
      return {
        dispatched: false,
        mode: strict ? 'error' : 'simulation',
        framework: this.framework,
        detail,
      }
    }
  }
}
