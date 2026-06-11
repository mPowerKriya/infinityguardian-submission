# Devpost final submit checklist

**Deadline:** Jun 11, 2026, 5:00 PM PDT  
**Release:** v0.5.21

---

## Required assets (form sidebar)

| Field | Action | Done |
|-------|--------|------|
| **Project title** | `InfinityGuardian — Agentic Critical Operations Engine` (53 chars) | ☐ |
| **Code\*** | Link: https://github.com/mPowerKriya/v0-infinityguardian-system-build | ☐ |
| **Video\*** | Upload MP4 from `DEMO_VIDEO_SCRIPT.md` recording | ☐ |
| **Architecture diagram\*** | Upload `docs/submission/architecture-diagram.png` | ☐ |
| **Testing access\*** | Paste `TESTING_ACCESS_DEVPOST.md` + password in private note | ☐ |

---

## Pre-submit verification

| Check | Command / URL | Expected | Done |
|-------|---------------|----------|------|
| Production health | `/api/agent/health` | `runtime_status: ok` | ☐ |
| E2E API | `pnpm run e2e:prod` | 29/29 PASS | ☐ |
| E2E browser | `pnpm run e2e:browser` | 35/35 PASS | ☐ |
| UPS knowledge | UPS workspace | ≥3 ready sources | ☐ |
| Showcase | `/showcase` | 200, no login | ☐ |
| Vercel flags | Dashboard env | MOCK=false, OPS_*=false | ☐ |

---

## Content fields (from `docs/SUBMISSION_DEVPOST.md`)

| Section | Source | Done |
|---------|--------|------|
| Problem to solve | SUBMISSION_DEVPOST.md | ☐ |
| Our solution | SUBMISSION_DEVPOST.md | ☐ |
| Technologies used | SUBMISSION_DEVPOST.md | ☐ |
| Data sources | SUBMISSION_DEVPOST.md | ☐ |
| Findings / learnings | SUBMISSION_DEVPOST.md | ☐ |
| Third-party integrations | SUBMISSION_DEVPOST.md | ☐ |
| Judge questions (1–5 scales) | SUBMISSION_DEVPOST.md | ☐ |
| Team members | Nivedita + Murali | ☐ |
| Status | In development → **Beta** when video attached | ☐ |

---

## Gallery / optional

| Asset | Done |
|-------|------|
| Screenshots 1–8 (`SCREENSHOT_MANIFEST.md`) | ☐ |
| Thumbnail / title card | ☐ |
| Unlisted YouTube backup link | ☐ |

---

## Post-submit

| Action | Done |
|--------|------|
| Notify judges password sent via private note | ☐ |
| Update Notion Demo Hub with video link | ☐ |
| Tag git `v0.5.21-submission` (optional) | ☐ |
