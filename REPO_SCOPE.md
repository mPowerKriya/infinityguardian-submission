# Repository scope — public submission vs private product

## Included (public proof-of-stack)

| Category | Rationale |
|----------|-----------|
| `agents/` | Core Google ADK 2.0 agent mesh — primary judging artifact |
| `lib/agent-engine/` | BFF orchestration abstraction; proves swappable framework design |
| `lib/types.ts`, `lib/agent-runtime-*.ts`, `lib/demo/agent-mesh-catalog.ts` | Contracts and A2A catalog referenced by agent-engine |
| `bff-reference/` | Thin route excerpts showing BFF ↔ runtime boundary |
| `supabase/migrations/` | Schema truth for `infinity_guardian` tables and RPCs |
| `docs/submission/` | Judge walkthrough, architecture diagrams, honest scope |
| `docs/remaining_gaps.md` | 9/14 agents, 2/12 MCP live — builds judge trust |

## Excluded (private Wisebound IP)

| Category | Reason |
|----------|--------|
| Full `app/` Next.js UI | Customer-facing product, InfinityOmnia branding |
| `components/` | v0-generated dashboards and proprietary UX |
| `docs/Refrence Docs/` | Internal integration guides |
| `.env*` / deployment secrets | Security |
| Customer runbooks / tenant seed data | Operational data |
| InfinityCMD / UIHub proprietary wiring | Third-party commercial integrations |

## Syncing from the private monorepo

The private product repo includes `scripts/export-submission-repo.mjs` to regenerate this public slice before submission updates.

```bash
# From private monorepo root
node scripts/export-submission-repo.mjs --dest ../infinityguardian-submission
```
