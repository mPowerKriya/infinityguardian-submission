# Screenshot manifest — Devpost gallery (v0.5.22)

**Captured:** 2026-06-10 · **Production:** https://infinityguardian.infinityomina.com  
**Output folder:** `docs/Demos/screenshots/2026-06-10-v0.5.22/`  
**Regenerate:** `pnpm run capture:screenshots` (reads `E2E_SUPERVISOR_*` + `BASE_URL` from `.env.local`, tenant `wisebound-test`)

---

## Required (8) — minimum viable gallery

| # | Filename | Capture moment | Devpost use | Captured |
|---|----------|----------------|-------------|----------|
| 1 | `01-showcase-header.png` | `/showcase` — compact header + interactive pipeline top | Hero / gallery | ✅ |
| 2 | `03-knowledge-panel.png` | UPS workspace — Configuration open, **4 ready** sources | Knowledge Pack proof | ✅ |
| 3 | `04-lens-citations.png` | Execute — lenses + citation chips visible | v0.5.21+ differentiator | ✅ |
| 4 | `05-investigation-board.png` | War room board — 3 domains after Start investigation | ADK parallel investigators | ✅ |
| 5 | `06-agent-stream-notion.png` | Stream filtered `notion` | MCP + artifact | ✅ |
| 6 | `08-operator-brief.png` | Operator Brief — $120k/min SLA | Business case | ☐ runtime-dependent |
| 7 | `09-cxo-deep-dive.png` | `/executive/{runId}` portfolio view | InfinityCXO | ☐ after full run |
| 8 | `12-audit-verify.png` | `/audit/verify` page load | Trust / compliance | ✅ |

---

## Agent mesh + health + stream (submission proof)

| # | Filename | URL | Devpost use | Captured |
|---|----------|-----|-------------|----------|
| 16 | `16-agent-mesh-json.png` | `/.well-known/agent-mesh.json` | A2A discovery (15 agents) | ✅ |
| 17 | `17-runtime-health.png` | `/api/agent/health` | Cloud Run ADK connected | ✅ |
| 18 | `18-agent-stream-panel.png` | UPS workspace — Agent Stream during investigation | Live SSE mesh | ✅ |
| 1b | `01b-showcase-agent-mesh.png` | `/showcase` scrolled to agent mesh table | Gallery / architecture | ✅ |

---

## Recommended (+4) — stronger demo score

| # | Filename | Capture moment | Captured |
|---|----------|----------------|----------|
| 9 | `02-dashboard.png` | `/dashboard` after login — integrations online | ✅ |
| 10 | `07-rca-remediation.png` | Ranked RCA + remediation plan | ☐ manual after synthesis |
| 11 | `11-run-complete.png` | Run Complete banner | ☐ after Execute Plan |
| 12 | `10-infinitycmd-stream.png` | Agent Stream `infinitycmd` or Execute Plan | ☐ optional |
| — | `04b-scenarios-ranked.png` | Ranked scenarios before Start investigation | ✅ |
| — | `12b-codex-sites-sample.png` | `/codex-sites-sample` customer portal | ✅ |

---

## Optional B-roll stills

| Filename | Moment | Captured |
|----------|--------|----------|
| `13-contingency.png` | `/contingency` workspace | ✅ |
| `14-compliance.png` | `/compliance` QHSE | ✅ |
| `15-admin-integrations.png` | `/admin/integrations` MCP registry | ☐ admin login |

---

## Capture settings

| Setting | Value |
|---------|-------|
| Viewport | 1920×1080 |
| Theme | Dark (`colorScheme: 'dark'`) |
| Login | `supervisor@wisebound-test.com` (password in `.env.local` `E2E_SUPERVISOR_PASSWORD`) |
| UPS workspace | `/operations/993b9a3a-630f-4fe9-8815-3ed6926919e0/workspace?fresh=1` |
| Pre-flight | Open **Configuration** → **Load demo sources** if not 4× ready |

---

## Manual captures still needed

1. **`08-operator-brief.png`** — complete investigation through synthesis; expand Operator Brief ($120k/min).  
2. **`09-cxo-deep-dive.png`** — click CXO Deep Dive from brief → `/executive/{runId}`.  
3. **`07-rca-remediation.png`** — rank root cause #1 + remediation plan visible.  
4. **`11-run-complete.png`** — after Execute Plan + Run Complete banner.

Use Cheat Sheet A in [Notion Demo Hub](https://app.notion.com/p/InfinityGuardian-Demo-3716d6bf9ced80a3a2fcf818384b0e10) for the golden-path close.

---

## Sign-off

| # | File captured | Status |
|---|---------------|--------|
| 1–5, 8, 16–18 | Core automated set | ✅ |
| 6–7, 10–11 | Post-synthesis manual | ☐ |
| Uploaded to Devpost gallery | | ☐ |
