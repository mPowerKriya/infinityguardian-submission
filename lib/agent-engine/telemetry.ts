// Unified telemetry writer via service RPC.

import { insertAgentEvent } from '@/lib/supabase/infinity-rpc'
import type { EmittedAgentEvent } from './types'

export async function logAgentStep(event: EmittedAgentEvent): Promise<void> {
  try {
    const { error } = await insertAgentEvent({
      run_id: event.run_id,
      agent: event.agent,
      level: event.level,
      message: event.message,
      metadata: event.metadata ?? null,
    })

    if (error) {
      console.error('[v0] Failed to write agent_event:', error)
    }
  } catch (error) {
    console.error('[v0] logAgentStep error:', error instanceof Error ? error.message : error)
  }
}
