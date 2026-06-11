/** Shared bearer token for Vercel BFF ↔ Cloud Run agent runtime. */

export function getAgentRuntimeApiKey(): string | null {
  const raw = process.env.AGENT_RUNTIME_API_KEY
  if (!raw) return null
  const trimmed = raw.trim()
  return trimmed.length > 0 ? trimmed : null
}

export function agentRuntimeAuthorizationHeader(): Record<string, string> {
  const key = getAgentRuntimeApiKey()
  if (!key) return {}
  return { Authorization: `Bearer ${key}` }
}
