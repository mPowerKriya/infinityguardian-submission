# InfinityGuardian — Public Submission Repository

**Google for Startups AI Agents Challenge · Track 1: Build (Not-Now Agents)**  
**Release:** v0.5.22 · **Deadline:** Jun 11, 2026

This is the **public proof-of-stack** repository for [InfinityGuardian](https://infinityguardian.infinityomina.com) — agentic mission control for critical infrastructure.

> **Full product repo is private (Wisebound IP).**  
> This repository contains the **Google ADK agent mesh**, **BFF orchestration layer**, **database schema**, and **submission documentation** judges need to verify the technical implementation. The complete Next.js UX application, customer integrations, and proprietary InfinityOmnia wiring remain in the private product monorepo.

---

## Live verification (no clone required)

| Asset | URL |
|-------|-----|
| **Showcase** | https://infinityguardian.infinityomina.com/showcase |
| **Agent mesh (A2A)** | https://infinityguardian.infinityomina.com/.well-known/agent-mesh.json |
| **Runtime health** | https://infinityguardian.infinityomina.com/api/agent/health |
| **Audit verify** | https://infinityguardian.infinityomina.com/audit/verify |

Authenticated golden path: see [`docs/submission/JUDGE_TESTING_ACCESS.md`](docs/submission/JUDGE_TESTING_ACCESS.md).

---

## What's in this repo

| Path | Purpose |
|------|---------|
| [`agents/`](agents/) | **Python ADK 2.0 runtime** on Cloud Run — ParallelAgent + SequentialAgent, MCP tools, KMS audit |
| [`lib/agent-engine/`](lib/agent-engine/) | **Framework-agnostic BFF adapter** — dispatches to ADK / LangGraph / OpenAI / Claude at runtime |
| [`lib/types.ts`](lib/types.ts) | Shared TypeScript contracts (modes, run state, agent events) |
| [`lib/demo/agent-mesh-catalog.ts`](lib/demo/agent-mesh-catalog.ts) | A2A mesh catalog served at `/.well-known/agent-mesh.json` |
| [`bff-reference/`](bff-reference/) | Read-only BFF route excerpts (full app is private) |
| [`supabase/migrations/`](supabase/migrations/) | Postgres schema `infinity_guardian` — runs, agent_events, orchestrator config |
| [`docs/submission/`](docs/submission/) | Architecture diagrams, judge walkthrough, Devpost copy |
| [`docs/remaining_gaps.md`](docs/remaining_gaps.md) | Honest whitepaper vs implementation scope |

See [`REPO_SCOPE.md`](REPO_SCOPE.md) for inclusion/exclusion rationale.

---

## Architecture (one sentence)

**Parallel Google ADK investigators** on grounded runbooks → **human approval** before irreversible actions → **KMS-signed audit trail** — orchestrated by a Next.js BFF (private) dispatching to Python on **Google Cloud Run**.

Diagrams: [`docs/submission/architecture-diagram.png`](docs/submission/architecture-diagram.png) · [`docs/submission/architecture-technical.png`](docs/submission/architecture-technical.png)

---

## Google stack proof

| Layer | Implementation |
|-------|----------------|
| **Orchestration** | Google ADK 2.0 (`agents/frameworks/google_adk.py`) |
| **Model** | Gemini 2.5 Pro (runtime) · Gemini 2.0 Flash (BFF lenses) |
| **Deploy** | Cloud Run (`agents/Dockerfile`, `agents/main.py`) |
| **MCP** | Model Context Protocol tool plane (Notion, Slack live) |
| **Audit** | Cloud KMS + GCS (`agents/tools/audit_scribe.py`) |
| **Telemetry** | Append-only `agent_events` via `logAgentStep()` contract |

---

## Run the ADK runtime locally

```bash
cd agents
uv venv && .venv\Scripts\activate    # Windows
uv pip install -e .
cp .env.example .env                 # Fill SUPABASE_*, GOOGLE_CLOUD_*, AUDIT_*
uvicorn agents.main:app --port 8080 --reload
```

Smoke-test dispatch:

```bash
curl -X POST http://localhost:8080/api/v1/agent/run \
  -H "Content-Type: application/json" \
  -d '{"run_id":"test-123","mode":"CRISIS","framework":"GOOGLE_ADK","model":"gemini-2.5-pro","scenario_id":"demo-1","facility_id":"f47ac10b-58cc-4372-a567-0e02b2c3d479","parameters":{}}'
```

Full loop requires the private BFF + Supabase — use the **live URL** for end-to-end judging.

---

## Private product repository

The full InfinityGuardian application (Next.js UI, Operations Hub, InfinityOmnia integrations) is maintained in a **private** Wisebound repository. Judges needing full UX source access may request collaborator invite via the Devpost private note.

---

## License

MIT — see [LICENSE](LICENSE).
