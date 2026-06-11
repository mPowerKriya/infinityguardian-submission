# InfinityGuardian Agent Runtime

The Python ADK agent mesh that the Next.js BFF dispatches to at `POST /api/v1/agent/run`.

## Setup

```bash
cd agents
uv venv && .venv\Scripts\activate          # Windows
# uv venv && source .venv/bin/activate     # macOS/Linux
uv pip install -e .
cp .env.example .env                       # Fill SUPABASE_*, GOOGLE_CLOUD_*, AUDIT_*, AGENT_MCP_REGISTRY_URL
```

## Run

```bash
# ADK dev UI to smoke-test agents in isolation
adk web

# The /api/v1/agent/run entrypoint
uvicorn agents.main:app --port 8080 --reload
```

## Test Dispatch

Note: UPPERCASE mode + flat fields — must match `base-adapter.ts`.

```bash
curl -X POST http://localhost:8080/api/v1/agent/run \
  -H "Content-Type: application/json" \
  -d '{"run_id":"test-123","mode":"CRISIS","framework":"GOOGLE_ADK","model":"gemini-2.5-pro","scenario_id":"demo-1","facility_id":"f47ac10b-58cc-4372-a567-0e02b2c3d479","parameters":{}}'
```

Expected response:
```json
{"status":"dispatched","run_id":"test-123","framework":"GOOGLE_ADK"}
```

## Validate the Full Loop

1. **Apply migrations 003 + 004** (Phase 6):
   ```bash
   # Via Supabase CLI or directly in the SQL editor
   psql -f supabase/migrations/003_orchestrator_config.sql
   psql -f supabase/migrations/004_reconcile_enums.sql
   ```

2. **Start the Python runtime**:
   ```bash
   cd agents
   uvicorn agents.main:app --port 8080 --reload
   ```

3. **Start Next.js** with the runtime URL:
   ```bash
   AGENT_RUNTIME_SERVICE_URL=http://localhost:8080 pnpm dev
   ```

4. **Open /admin/orchestrator** — confirm Google ADK shows "Runtime ready"
   (needs `AGENT_RUNTIME_SERVICE_URL` + `GOOGLE_CLOUD_PROJECT`).

5. **Open /crisis** and trigger a run.

6. **Watch** `infinity_guardian.agent_events` populate; confirm the SSE stream
   shows REAL (not scripted) events and the run pauses at
   `AWAITING_CONSOLIDATED_APPROVAL`.

7. **Confirm** a signed receipt lands in the GCS bucket and in
   `infinity_guardian.signed_receipts`.

## Architecture

```
agents/
├── __init__.py
├── pyproject.toml                  # uv/pip project config
├── .env.example
├── config.py                       # pydantic-settings config loader
├── main.py                         # FastAPI entrypoint (POST /api/v1/agent/run)
├── core/
│   ├── base_orchestrator.py        # Abstract base adapter
│   ├── telemetry.py                # Unified agent_events writer
│   └── schemas.py                  # Pydantic models mirroring lib/types.ts
├── frameworks/
│   └── google_adk.py               # GoogleADKAdapter implementation
├── specialists/
│   ├── mode1/                      # Crisis: ThreatIngest, ImpactModeler, etc.
│   ├── mode2/                      # War Room: Network/App/Infra investigators + Responder
│   └── mode3/                      # Governance: ComplianceDefender
├── tools/
│   ├── audit_scribe.py             # KMS signing + GCS append
│   ├── impact_model.py             # Deterministic P50/P95/P99 footprint
│   └── mcp_loader.py               # MCPToolset loader from registry
└── tests/
    └── e2e_test.py                 # End-to-end validation
```

## Key Contracts

| Contract | Source | Notes |
|----------|--------|-------|
| Dispatch body | `lib/agent-engine/base-adapter.ts:70-79` | UPPERCASE mode, flat fields |
| Telemetry columns | `lib/agent-engine/telemetry.ts:21-27` | `agent` (not `agent_name`), no tool_* columns |
| Schema | `lib/supabase/client.ts:4` | All tables in `infinity_guardian` |
| Config table | `lib/agent-engine/config.ts:14` | `system_orchestrator_config` |
| Domain types | `lib/types.ts` | ConsolidatedDecisionPacket, QHSEFlag, flat SignedReceipt |
| Enums | `supabase/migrations/004_*` | Extended event_level, TEXT state/domain |

## Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| `SUPABASE_URL` | Yes | Supabase project URL |
| `SUPABASE_SERVICE_ROLE_KEY` | Yes | Service-role key for direct writes |
| `AGENT_MCP_REGISTRY_URL` | Yes | Next.js app URL (serves /api/admin/integrations) |
| `GOOGLE_CLOUD_PROJECT` | Yes | GCP project for Vertex AI |
| `AUDIT_KMS_KEY_NAME` | Yes | Full KMS key version path |
| `AUDIT_GCS_BUCKET` | Yes | GCS bucket for receipts |
| `AGENT_RUNTIME_API_KEY` | No | Optional bearer for dispatch auth |
| `ADK_MODEL` | No | Default model (default: gemini-2.5-pro) |
| `AGENT_RUN_TIMEOUT_S` | No | Run timeout in seconds (default: 60) |
| `AGENT_MAX_CONCURRENT_RUNS` | No | Max concurrent runs (default: 10) |
