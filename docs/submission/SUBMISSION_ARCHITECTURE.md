# InfinityGuardian — Submission Architecture (v0.5.21)

**Track 1:** Google for Startups AI Agents Challenge  
**Stack:** Google ADK 2.0 on Cloud Run · Gemini · Vercel BFF · Supabase · MCP  
**Diagram:** `architecture-diagram.png` (source: `architecture-diagram.mmd`)  
**Audit:** `ARCHITECTURE_AUDIT.md`

---

## Three operating modes

| Mode | UI | BFF API | Runtime |
|------|-----|---------|---------|
| **1 Contingency** | `/contingency` | `POST /api/crisis/run` | ADK crisis workflow (parallel impact + HITL packet) |
| **2 Operations** | `/operations` → workspace | `POST /api/warroom/run`, knowledge APIs | ADK war room (ParallelAgent investigators) |
| **3 Governance** | `/compliance` | `POST /api/governance/scan` | ComplianceDefender + Notion QHSE |

---

## Mode 2 end-to-end flow (submission golden path)

1. **Knowledge Pack** — ingest URL/file; demo seeds from `/demo-corpus`; **Gemini 2.0 Flash** lenses with **citation chips** (v0.5.21)  
2. **Notion FIRST** — BFF creates war room page + `war_room_url` before `POST /api/v1/agent/run`  
3. **BFF preview MCP** — Telemetry / Analytics / Control events on UPS path (`stream_source: bff_synthetic_preview`)  
4. **Cloud Run ADK** — ParallelAgent (Network, App, Infra) → SequentialAgent (CorrelationSynthesizer); **stub default**, optional `ADK_LLM_EXECUTION=true`  
5. **SSE Agent Stream** — reads `agent_events` from Supabase  
6. **HITL** — rank root cause → **Execute Plan**  
7. **InfinityCMD hybrid** — MCP primary incident create; UIHub fallback  
8. **Operator Brief** + **InfinityCXO** `/executive/{runId}`  
9. **Audit** — KMS-signed receipts → GCS → `/audit/verify`

---

## MCP honesty matrix (matches `/showcase`)

| Class | MCPs | Implementation |
|-------|------|----------------|
| **Live** | Notion Bridge, Slack Bridge | Real API / webhook |
| **Live-first** | Telemetry, Analytics, Control, Incident, InfinityCMD | BFF preview or hybrid today; live HTTP when creds + Phase B swap |
| **Synthetic** | 10 registry servers (migration 012) | Phase A `tool_invoke` in runtime |

---

## Infrastructure

| Layer | Technology |
|-------|------------|
| UI | Next.js on Vercel |
| BFF intelligence | Gemini 2.0 Flash (lenses, Operator Brief) |
| Orchestration | Google ADK 2.0 (Python) on Cloud Run |
| Runtime intelligence | Gemini 2.5 Pro |
| Telemetry | Supabase `infinity_guardian.agent_events` |
| Discovery | A2A `/.well-known/agent-mesh.json` (15 agents) |
| Audit | Cloud KMS + GCS; WebCrypto verify at `/audit/verify` |

---

## Roadmap (diagram dashed box — not default production)

- Live UIHub MCP HTTP swap (Phase B)  
- NotebookLM Enterprise API  
- Codex Sites CXO portal (Layer 2)  
- R-11 full prompt-defined orchestration (post 2026-06-27)  
- ADK live paths for Crisis + Governance  

See `docs/ROADMAP_POST_2026-06-27.md` and `docs/remaining_gaps.md`.

---

## Health checks

- `GET /api/agent/health` — runtime OK  
- `GET /.well-known/agent-mesh.json` — A2A catalog  
- `GET /api/admin/prod-env-check` — env advisories  
- `GET /api/admin/schema-write-check` — telemetry grants (migration 015)
