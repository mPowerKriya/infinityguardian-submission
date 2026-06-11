# InfinityGuardian — Submission Architecture

**Track 1:** Google for Startups AI Agents Challenge  
**Stack:** Google ADK 2.0 on Cloud Run · Gemini · Vercel BFF · Supabase · MCP

## End-to-end flow

```mermaid
flowchart TB
  User[User / Judge] --> Dashboard["/dashboard"]
  Dashboard --> OpsHub["/operations Run screen"]
  OpsHub --> BFF["Next.js BFF Vercel"]
  BFF -->|"POST /api/v1/agent/run"| ADK["Cloud Run ADK runtime"]
  ADK --> Parallel["ParallelAgent: Network App Infra"]
  Parallel --> Sequential["SequentialAgent: CorrelationSynthesizer"]
  Sequential --> HITL["HITL: Select RCA + Execute Plan"]
  ADK --> Gemini[Gemini API]
  BFF --> Supabase["Supabase agent_events RPC"]
  ADK --> Supabase
  ADK --> NotionMCP[Notion Bridge MCP]
  ADK --> SlackMCP[Slack Bridge MCP]
  HITL --> Audit["KMS signed audit /audit/verify"]
```

## ADK workflow (Mode 2 — War Room)

1. **CreateNotion (BFF first)** — Vercel creates war room page and `war_room_url` before `POST /api/v1/agent/run`; runtime skips duplicate
2. **ParallelAgent** — NetworkInvestigator, AppInvestigator, InfraInvestigator
3. **SequentialAgent** — CorrelationSynthesizer ranks root causes
4. **RemediationPlanner** → **Responder** → human approval
5. **RemediationExecutor** — irreversible steps with audit receipts

## Operations Hub (v0.5.4 demo path)

| Step | Route | Action |
|------|-------|--------|
| 1 | `/dashboard` | **Start SEV1 investigation** CTA |
| 2 | `/operations` | Pick war room (first = recommended for demo) |
| 3 | `/operations/{id}/run` | Sample prompt → lenses → scenarios |
| 4 | `/operations/{id}/investigate/{runId}` | Same `run_id` — board + Agent Stream |

## Infrastructure

| Layer | Technology |
|-------|------------|
| UI | Next.js on Vercel |
| Orchestration | Google ADK 2.0 (Python) on Cloud Run |
| Intelligence | Gemini 2.5 Pro |
| Telemetry | Supabase `infinity_guardian.agent_events` |
| MCP | 12 registry + Notion + Slack live bridges |
| Audit | KMS-signed receipts, `/audit/verify` |

## Health checks

- `GET /api/agent/health` — runtime OK
- `GET /.well-known/agent-mesh.json` — A2A catalog
- `GET /api/admin/schema-write-check` — telemetry grants (migration 015)
