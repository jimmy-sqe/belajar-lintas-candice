# Product Manager workspace

Starter artifacts and workflow for shaping work in this service before it
reaches engineering. Installed by `./install.sh --role pm`.

| File | Purpose |
|---|---|
| `templates/PRD.md` | Product Requirements Document — the "why" and "what". |
| `templates/tech-spec.md` | Technical specification — the "how", owned with engineering. |
| `templates/test-plan.md` | Acceptance criteria and test scenarios. |

## Workflow

1. Copy a template out of `templates/` into a ticket-scoped folder, e.g.
   `docs/pm/<TICKET-ID>/PRD.md`.
2. Fill it in. Artifact files are written in English (repo convention).
3. Use the `/prd` Claude Code command to draft or review a PRD from a
   short brief.

> Artifact files (PRD, tech-spec, test-plan) are English; chat with Claude
> may be in Bahasa Indonesia per the lintas plugin preference.
