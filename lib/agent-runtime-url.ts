/**
 * Normalize AGENT_RUNTIME_SERVICE_URL for server-side fetch to Cloud Run.
 * Rejects common misconfigurations (GCP Console / logs URLs) that cause "fetch failed" on Vercel.
 */

const CANONICAL_CLOUD_RUN =
  'https://agent-backend-109054382230.us-central1.run.app'

export function resolveAgentRuntimeBaseUrl(raw: string | undefined): {
  url: string | null
  error?: string
  hint?: string
} {
  if (!raw?.trim()) {
    return {
      url: null,
      error: 'AGENT_RUNTIME_SERVICE_URL not configured',
      hint: `Set to ${CANONICAL_CLOUD_RUN} on Vercel and Cloud Run.`,
    }
  }

  const trimmed = raw.trim()

  if (
    trimmed.includes('console.cloud.google.com') ||
    trimmed.includes('logs/viewer') ||
    trimmed.includes('cloud.google.com/logs')
  ) {
    return {
      url: null,
      error: 'AGENT_RUNTIME_SERVICE_URL is a GCP Console/logs link, not the Cloud Run service URL',
      hint: `Vercel → Settings → Environment Variables → set AGENT_RUNTIME_SERVICE_URL=${CANONICAL_CLOUD_RUN}`,
    }
  }

  if (/^https?:\/\/localhost/i.test(trimmed) || /^https?:\/\/127\.0\.0\.1/i.test(trimmed)) {
    return {
      url: null,
      error: 'AGENT_RUNTIME_SERVICE_URL points to localhost (invalid on Vercel serverless)',
      hint: `Use ${CANONICAL_CLOUD_RUN} in production.`,
    }
  }

  if (!/^https?:\/\//i.test(trimmed)) {
    return {
      url: null,
      error: 'AGENT_RUNTIME_SERVICE_URL must be an absolute http(s) URL',
      hint: `Example: ${CANONICAL_CLOUD_RUN}`,
    }
  }

  return { url: trimmed.replace(/\/$/, '') }
}

export const AGENT_RUNTIME_CANONICAL_URL = CANONICAL_CLOUD_RUN
