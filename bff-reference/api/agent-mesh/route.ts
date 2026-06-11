import { NextResponse } from 'next/server'
import { buildAgentMeshDiscovery } from '@/lib/demo/agent-mesh-catalog'

/**
 * GET /api/agent-mesh — A2A agent mesh discovery document.
 * Also exposed at /.well-known/agent-mesh.json via next.config rewrite.
 */
export async function GET() {
  return NextResponse.json(buildAgentMeshDiscovery(), {
    headers: {
      'Cache-Control': 'public, max-age=300',
    },
  })
}
