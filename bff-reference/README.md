# BFF reference excerpts

The full Next.js BFF (Vercel) lives in the **private product repository**. These files are read-only excerpts showing how the public agent runtime connects to the mesh catalog and SSE stream.

| File | Production route |
|------|------------------|
| `api/agent-mesh/route.ts` | `GET /api/agent-mesh` → `/.well-known/agent-mesh.json` |

Dispatch path (private repo): `lib/agent-engine/base-adapter.ts` → `POST {AGENT_RUNTIME_SERVICE_URL}/api/v1/agent/run`
