# Judge testing access — InfinityGuardian (v0.5.22)

**Live app:** https://infinityguardian.infinityomina.com  
**Release:** v0.5.22 · **Demo flags OFF** on production

---

## No-login paths (start here)

| # | URL | What judges see |
|---|-----|-----------------|
| 1 | https://infinityguardian.infinityomina.com/showcase | Track 1 story, agent mesh, MCP honesty matrix |
| 2 | https://infinityguardian.infinityomina.com/.well-known/agent-mesh.json | A2A agent catalog (15 agents) |
| 3 | https://infinityguardian.infinityomina.com/audit/verify | KMS receipt verification UI (paste sample receipt → Verify OK) |
| 4 | https://infinityguardian.infinityomina.com/codex-sites-sample | Customer-branded executive portal (third audience) |
| 5 | https://infinityguardian.infinityomina.com/api/agent/health | Cloud Run ADK runtime connected |

**Vision diagrams (no login):**
- Architecture: https://infinityguardian.infinityomina.com/submission/architecture-blueprint.png
- Role visibility: https://infinityguardian.infinityomina.com/submission/role-visibility-16x9.png

---

## Authenticated demo

| Field | Value |
|-------|-------|
| Login URL | https://infinityguardian.infinityomina.com/auth/login |
| Email | `supervisor@wisebound-test.com` |
| Password | Provided in **Devpost private note** to judges (team vault: `E2E_SUPERVISOR_PASSWORD`) |
| Tenant | `wisebound-test` |
| Admin (optional) | `admin@wisebound-test.com` — same password pattern |

**Auth provider:** Supabase tab (default) or UIHUB if configured.

---

## Golden path — 5 minutes (UPS vertical)

**War room:** UPS Battery Degradation — NEOM DC · **SLA hook:** $120,000/min

**One sentence:** *Parallel Google ADK investigators on grounded runbooks, humans in the loop, KMS-signed audit trail.*

**Direct workspace:** https://infinityguardian.infinityomina.com/operations/993b9a3a-630f-4fe9-8815-3ed6926919e0/workspace?fresh=1

1. Login → `/dashboard` — confirm System Status integrations online  
2. **Operations Hub** → **UPS Battery Degradation — NEOM DC** → **Open War Room**  
3. **Knowledge panel** — **≥3 ready** demo sources (battery runbook, SLA matrix, thermal log)  
4. Click sample prompt / war room scenario chip → **Execute**  
5. Expand lenses — **citation chips** on each lens  
6. Select top scenario → **Start investigation**  
7. **Agent Stream** → filter `notion` → **Open in Notion** (one success; no false error)  
8. Wait for synthesis → **Rank root cause #1** → **Execute Plan**  
9. **Operator Brief** — note $/min SLA exposure → **CXO Deep Dive** (`/executive/{runId}`)  
10. **Close (no login):** `/audit/verify` → paste sample receipt → **Verify OK**  
11. **Close (no login):** `/codex-sites-sample` — customer-branded portal (or **Open full portfolio on Codex Sites** from CXO page)

**If knowledge panel empty:** click **Load demo sources** (fallback — still valid demo).

---

## Three operating modes (extended tour)

| Mode | Route | Signature |
|------|-------|-----------|
| 1 Contingency | `/contingency` | Specialist progress stepper + HITL decision packet |
| 2 Operations | `/operations` → workspace | Knowledge → lenses → war room → Execute Plan |
| 3 Governance | `/compliance` | QHSE flags + rescan |

**Also worth a look:** `/runs` — search and sort run history by date, state, duration, cost.

---

## Admin checks (optional)

Login as `admin@wisebound-test.com`:

- `/admin/orchestrator` — runtime status, framework badges  
- `/api/admin/prod-env-check` — env advisories (admin session)  
- `/api/admin/runtime-auth-check` — Vercel ↔ Cloud Run API key parity  

---

## Vertical alternates (same flow)

| Vertical | War room slug |
|----------|---------------|
| Healthcare | `oncology-linac-downtime` |
| Hospitality | `kitchen-chiller-failure` |
| Petrochemical | `compressor-failure` |

---

## Support

Report issues with:
- `run_id` from URL (`?run_id=` or `/executive/{runId}`)  
- Screenshot of Agent Stream  
- Role used (supervisor vs admin)

**Public submission repo (ADK + orchestration):** https://github.com/mPowerKriya/infinityguardian-submission  
**Full product repo:** private (Wisebound IP) — collaborator access on request via Devpost private note  
**Demo cheat sheets:** https://app.notion.com/p/InfinityGuardian-Demo-3716d6bf9ced80a3a2fcf818384b0e10
