# InfinityGuardian — feature overview (judges)

**One sentence:** Agentic mission control for SEV1 critical infrastructure — parallel Google ADK investigators, grounded runbooks, human approval gates, and KMS-verifiable audit.

**Production:** https://infinityguardian.infinityomina.com/showcase (no login)

---

## Problem

When a UPS battery degrades during a heat wave at a Tier-4 data center, SLA penalties can reach **$120,000 per minute** while operators still correlate network, application, and facilities signals manually. The same pattern appears in petrochemical, healthcare, and hospitality — but response is often chat-based with weak audit evidence.

---

## Solution — one agent mesh, three modes

| Mode | What it does | Route |
|------|--------------|-------|
| **Contingency Hub** | Crisis countdown, parallel impact modeling, HITL decision packet | `/contingency` |
| **Operations Hub** | Knowledge Pack → AI lenses → war room → Execute Plan | `/operations` |
| **Governance** | QHSE compliance scanning + flags | `/compliance` |

---

## Submission golden path (UPS @ NEOM)

1. **Knowledge Pack** — 4 pre-seeded runbooks (battery, SLA matrix, thermal log, heat protocol)  
2. **Execute** — Gemini-powered lenses with **citation chips** (v0.5.21)  
3. **War room** — ADK ParallelAgent investigators (Network / App / Infra) on Cloud Run  
4. **Notion artifact** — war room page created on BFF before ADK dispatch  
5. **HITL** — rank root cause → approve → **Execute Plan**  
6. **Operator Brief** — $/min SLA exposure for operators  
7. **CXO Deep Dive** — executive portfolio view (`/executive/{runId}`)  
8. **Audit** — KMS-signed receipts at `/audit/verify`

---

## Google Cloud / AI stack

| Component | Role |
|-----------|------|
| **Google ADK 2.0** | ParallelAgent + SequentialAgent on Cloud Run |
| **Gemini 2.5 Pro** | Orchestrator + investigators (runtime) |
| **Gemini 2.0 Flash** | Operations lenses, Operator Brief (BFF) |
| **Cloud KMS + GCS** | Signed audit receipts |
| **MCP** | Notion + Slack live; InfinityCMD hybrid incident create |

---

## Honest scope (builds trust)

| Area | Status |
|------|--------|
| Specialist agents | 9/14 live (remainder documented) |
| MCP integrations | 2 live + InfinityCMD hybrid + BFF preview tools |
| Multi-vertical demos | UPS (P0), healthcare, hospitality, petrochemical war rooms |
| NotebookLM Enterprise API | Post-challenge; URL grounding live today |

---

## Architecture

- **Diagram:** `architecture-diagram.png`  
- **Audit (code ↔ docs ↔ diagram):** `ARCHITECTURE_AUDIT.md`  
- **Narrative:** `SUBMISSION_ARCHITECTURE.md`

## Links

- **Code:** https://github.com/mPowerKriya/v0-infinityguardian-system-build  
- **Testing:** `JUDGE_TESTING_ACCESS.md`  
- **E2E proof:** `E2E_PROD_STATUS.md`
