# InfinityGuardian — Devpost submission package (v0.5.21)

**Challenge:** Google for Startups AI Agents Challenge · Track 1 Build  
**Deadline:** Jun 11, 2026, 5:00 PM PDT  
**Production:** https://infinityguardian.infinityomina.com

---

## Devpost form — four required assets

| Devpost field | Status | Use this |
|---------------|--------|----------|
| **Code\*** | ✅ Ready | https://github.com/mPowerKriya/v0-infinityguardian-system-build |
| **Video\*** | ⏳ Record | Script: `DEMO_VIDEO_SCRIPT.md` · Tools: `DEMO_VIDEO_PRODUCTION_GUIDE.md` |
| **Architecture diagram\*** | ✅ Ready | Upload `architecture-diagram.png` (regenerate from `.mmd` if needed) |
| **Testing access\*** | ✅ Ready | Paste from `TESTING_ACCESS_DEVPOST.md` + password in private note |

**Project title (53/60 chars):** `InfinityGuardian — Agentic Critical Operations Engine`

---

## Files in this directory

| File | Purpose |
|------|---------|
| `README.md` | This index |
| `DEMO_VIDEO_SCRIPT.md` | 3–4 min shot list + narration (primary recording script) |
| `DEMO_VIDEO_PRODUCTION_GUIDE.md` | OBS / CapCut / Loom workflow recommendations |
| `JUDGE_TESTING_ACCESS.md` | Full judge walkthrough (5 min golden path) |
| `TESTING_ACCESS_DEVPOST.md` | Copy-paste block for Devpost testing field |
| `FEATURE_OVERVIEW.md` | One-page platform summary for judges |
| `SCREENSHOT_MANIFEST.md` | Required screenshots for Devpost gallery |
| `architecture-diagram.mmd` | Mermaid source |
| `architecture-diagram.png` | Upload to Devpost architecture field |
| `ARCHITECTURE_AUDIT.md` | Code vs docs vs diagram sync audit |
| `SUBMISSION_ARCHITECTURE.md` | Narrative architecture (v0.5.21) |
| `CODEX_SITES_SETUP.md` | How to set `NEXT_PUBLIC_CODEX_SITES_URL` + build Codex portal |
| `E2E_PROD_STATUS.md` | Production test evidence |
| `SUBMISSION_ASSETS_CHECKLIST.md` | Final submit checklist |

**Also use:** `docs/SUBMISSION_DEVPOST.md` — full form copy (description, judging answers)

---

## Regenerate architecture PNG

```bash
npx @mermaid-js/mermaid-cli -i docs/submission/architecture-diagram.mmd -o docs/submission/architecture-diagram.png -b white
```

---

## Quick recording path

1. Pre-flight: Notion [Demo Hub Cheat Sheet A](https://app.notion.com/p/InfinityGuardian-Demo-3716d6bf9ced80a3a2fcf818384b0e10)  
2. Record per `DEMO_VIDEO_SCRIPT.md`  
3. Export `infinityguardian-demo-v0.5.21.mp4`  
4. Upload video + diagram + testing access to Devpost  
5. Send supervisor password via **private note to judges**

---

## Recommended additions (gallery / slides)

| Asset | Priority | Notes |
|-------|----------|-------|
| 8–12 UI screenshots | **High** | `SCREENSHOT_MANIFEST.md` |
| 5s intro title card | Medium | Canva — logo + tagline |
| Thumbnail | Medium | Showcase + "$120k/min" |
| 30s vertical teaser | Low | LinkedIn / Devpost backup link |

Screenshots live in `docs/Demos/screenshots/2026-06-09-hybrid/` (capture before submit).
