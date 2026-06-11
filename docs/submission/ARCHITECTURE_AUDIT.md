# Architecture audit — code vs docs vs diagram (v0.5.21)

**Date:** 2026-06-09  
**Diagram source:** `architecture-diagram.mmd` → `architecture-diagram.png`  
**Canonical flow doc:** `SUBMISSION_ARCHITECTURE.md`

---

## 1) Supported features — documentation

### Three operating modes (shipped)

| Mode | Route | API | Docs |
|------|-------|-----|------|
| **1 Contingency Hub** | `/contingency` | `POST /api/crisis/run` | FEATURE_OVERVIEW, Demo Hub, SUBMISSION_DEVPOST |
| **2 Operations Hub** | `/operations` → workspace | `POST /api/operations/run/*`, `POST /api/warroom/run` | All submission + E2E docs |
| **3 Governance** | `/compliance` | `POST /api/governance/scan` | FEATURE_OVERVIEW, remaining_gaps §6 |

### Operations Hub — Mode 2 (golden path)

| Feature | Status | Docs |
|---------|--------|------|
| War room picker (6 DB war rooms) | Shipped | Demo Hub, JUDGE_TESTING_ACCESS |
| Knowledge Pack (URL/file/playbook ingest) | Shipped | v0.5.7+, NOTEBOOKLM_DEMO_SETUP |
| Demo corpus `/demo-corpus` + migration 024 seeds | Shipped | Demo Hub, FEATURE_OVERVIEW |
| Citation chips on lenses/scenarios (v0.5.21) | Shipped | DEMO_VIDEO_SCRIPT, E2E_TEST_PLAN ELC-* |
| Operator Brief (post-synthesis) | Shipped | FEATURE_OVERVIEW |
| AI analysis lenses (Gemini BFF) | Shipped | SUBMISSION_DEVPOST |
| Scenario generation + ranked RCA | Shipped | SUBMISSION_ARCHITECTURE |
| War room board (Network/App/Infra) | Shipped | SCRIPT_C_CLICKSTREAM |
| HITL — rank RCA + Execute Plan | Shipped | SUBMISSION_ARCHITECTURE |
| Run resume (session) | Shipped | Demo Hub |
| InfinityCXO `/executive/{runId}` | Shipped | CODEX_SITES_CXO_PORTAL |
| Optional ops review gates | Shipped, **default OFF** | ROADMAP, live-mode.ts |
| NotebookLM consumer URLs (deep links) | Shipped | NOTEBOOKLM_DEMO_SETUP |

### Google Cloud / runtime

| Feature | Status | Docs |
|---------|--------|------|
| Cloud Run ADK 2.0 Python runtime | Shipped | SUBMISSION_ARCHITECTURE |
| ParallelAgent (Network/App/Infra) | Shipped (stub default) | agents/frameworks/google_adk.py |
| SequentialAgent CorrelationSynthesizer | Shipped | SUBMISSION_ARCHITECTURE |
| Gemini 2.5 Pro (runtime orchestrator) | Shipped | SUBMISSION_DEVPOST |
| Gemini 2.0 Flash (BFF lenses/brief) | Shipped | SUBMISSION_DEVPOST |
| ADK live LlmAgent (`ADK_LLM_EXECUTION`) | Shipped, **default OFF** | ROADMAP_POST_2026-06-27, agents/config.py |
| Cloud KMS + GCS audit receipts | Shipped | remaining_gaps §7 |
| `/audit/verify` + `/api/audit/pubkey` | Shipped | JUDGE_TESTING_ACCESS |

### MCP & integrations (as documented on `/showcase`)

| MCP / integration | Showcase status | Code reality |
|-------------------|-----------------|--------------|
| **Notion Bridge** | Live | BFF page create + runtime tool calls |
| **Slack Bridge** | Live | `SLACK_BOT_TOKEN` on Execute Plan |
| **Telemetry MCP** | Live-first | BFF preview now; live UIHub when JWT OK (UIHUB_MCP_PHASE_B) |
| **Analytics MCP** | Live-first | BFF `sla_burn_rate` preview on UPS path |
| **Control MCP** | Live-first | BFF `workload_shift_recommendation` preview |
| **Incident MCP** | Live-first | UIHub `POST /v1/incidents` + preview fallback |
| **InfinityCMD Ops MCP** | Live-first (hybrid) | Phase C router — MCP primary, UIHub fallback |
| Compliance, Occupancy, Mass Notification, Egress, App Logs, Network Telemetry, Threat Feed | Synthetic | Registry `012` + runtime synthetic tool_invoke |

### Data & auth

| Feature | Status | Docs |
|---------|--------|------|
| Supabase auth + `infinity_guardian` schema | Shipped | SETUP, JUDGE_TESTING_ACCESS |
| `agent_events` SSE stream | Shipped | SUBMISSION_ARCHITECTURE |
| `run_knowledge_sources` + list RPC | Shipped | migrations 016/017/024/025 |
| A2A `/.well-known/agent-mesh.json` (15 agents) | Shipped | remaining_gaps §3, showcase |
| Strict live mode flags | Shipped | showcase LIVE_MODE_CHECKLIST |

### Agent mesh (9 specialists + 5 merged/tool roles)

Documented in `lib/demo/agent-mesh-catalog.ts` and `remaining_gaps.md` §1.

---

## 2) Supported features — architecture diagram (before this audit)

| On diagram v0.5.21 (pre-audit) | In docs/code? |
|--------------------------------|---------------|
| Browser, `/showcase` | ✅ |
| `/dashboard` · `/operations` | ✅ (partial — not all 3 modes) |
| Knowledge Pack · citations · Operator Brief | ✅ |
| `POST /api/warroom/run` | ✅ |
| Notion page create FIRST | ✅ |
| Execute Plan · InfinityCMD MCP | ✅ |
| SSE Agent Stream | ✅ |
| Cloud Run ADK 2.0 · Parallel · Sequential · Gemini 2.5 Pro | ✅ |
| KMS · GCS · `/audit/verify` | ✅ |
| Supabase | ✅ |
| Notion LIVE · Slack LIVE | ✅ |
| InfinityCMD hybrid · UIHub fallback | ✅ |
| Demo corpus | ✅ |

| **Missing from diagram (in docs/code)** | Severity |
|-------------------------------------------|----------|
| Mode 1 `/contingency` · `POST /api/crisis/run` | High |
| Mode 3 `/compliance` · governance scan | High |
| Gemini 2.0 Flash on BFF | Medium |
| BFF preview MCP (Telemetry/Analytics/Control) | High |
| `/executive` InfinityCXO | Medium |
| A2A agent mesh on showcase | Low |
| 10× synthetic MCP registry (Phase A, migration 012) | Medium |
| ADK stub default vs optional `ADK_LLM_EXECUTION` | Medium |
| NotebookLM URL grounding (consumer) | Low |

---

## 3) Future / planned — documentation

| Item | Where documented | Target |
|------|------------------|--------|
| **R-11 full** prompt-defined MCP orchestration (11.A/B/C) | ROADMAP_POST_2026-06-27 | Post 2026-06-27 |
| ADK live for Crisis + Governance modes | ROADMAP_POST_2026-06-27 | Post-challenge |
| Live UIHub MCP HTTP swap (replace BFF preview) | UIHUB_MCP_PHASE_B, IMMEDIATE_IMPLEMENTATION_PLAN | Phase B |
| NotebookLM Enterprise API (Tier B) | SUBMISSION_DEVPOST, NOTEBOOKLM_DEMO_SETUP | Post-challenge |
| Codex Sites CXO portal (Layer 2) | CODEX_SITES_CXO_PORTAL | Post-challenge |
| 14 independent specialist Python classes | remaining_gaps §1 | Post-challenge (scope C) |
| Independent A2A servers per agent | remaining_gaps §3 | Post-challenge |
| Monte Carlo uncertainty pipeline | remaining_gaps §4 | Post-challenge |
| PagerDuty / SMS notifications | remaining_gaps §5 | Post-challenge |
| Cloud Scheduler governance cron | remaining_gaps §6 | Optional B → C |
| Multi-tenant RPC hardening + customer SSO | SUBMISSION_DEVPOST | GA pilot 8–12 weeks |
| Ops review gates on by default | — | **Not planned** (opt-in only) |

---

## 4) Future / planned — diagram (after update)

Planned items appear in **dashed “Roadmap” subgraph** only — not wired as live edges:

- Codex Sites CXO portal  
- NotebookLM Enterprise API  
- Live UIHub MCP full HTTP swap  
- R-11 full prompt-defined orchestration  
- ADK live Crisis/Governance modes  

---

## 5) Sync actions taken

| Action | File |
|--------|------|
| Rebuilt diagram with 3 modes, BFF preview MCP, Gemini Flash, CXO, A2A, synthetic registry, stub/live ADK | `architecture-diagram.mmd` |
| Regenerated PNG from mmd | `architecture-diagram.png` |
| Updated submission architecture narrative | `SUBMISSION_ARCHITECTURE.md` |
| This audit | `ARCHITECTURE_AUDIT.md` |

**Regenerate PNG:**

```bash
npx @mermaid-js/mermaid-cli -i docs/submission/architecture-diagram.mmd -o docs/submission/architecture-diagram.png -b white -w 1600
```
