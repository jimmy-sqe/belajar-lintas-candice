#!/usr/bin/env bash
#
# install.sh — role-based tooling installer for this lintas service repo.
#
# Sets up the starter artifacts and Claude Code helpers that a given
# role needs to be productive in this repository. Safe to re-run: existing
# files are left untouched unless --force is passed.
#
# Usage:
#   ./install.sh --role <role> [--force] [--dry-run]
#   ./install.sh --list
#   ./install.sh --help
#
# Roles:
#   pm         Product Manager — PRD / tech-spec / test-plan templates + /prd command
#   backend    Go service developer — pointers to backend/ tooling
#   frontend   Next.js developer — pointers to frontend/ tooling
#   qa         QA automation — pointers to qa-test/ tooling
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_ROOT"

ROLE=""
FORCE=0
DRY_RUN=0

# --- output helpers ---------------------------------------------------------
c_reset=$'\033[0m'; c_bold=$'\033[1m'; c_green=$'\033[32m'
c_yellow=$'\033[33m'; c_blue=$'\033[34m'; c_red=$'\033[31m'
info()  { printf '%s\n' "${c_blue}==>${c_reset} $*"; }
ok()    { printf '%s\n' "${c_green}  ok${c_reset} $*"; }
skip()  { printf '%s\n' "${c_yellow}  skip${c_reset} $*"; }
warn()  { printf '%s\n' "${c_yellow}warn:${c_reset} $*" >&2; }
die()   { printf '%s\n' "${c_red}error:${c_reset} $*" >&2; exit 1; }

usage() {
  sed -n '3,18p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

list_roles() {
  cat <<'EOF'
Available roles:
  pm         Product Manager — PRD / tech-spec / test-plan templates + /prd command
  backend    Go service developer
  frontend   Next.js developer
  qa         QA automation
EOF
}

# Write $2 (heredoc content on stdin) to path $1, honoring --force / --dry-run.
write_file() {
  local dest="$1"
  local content
  content="$(cat)"
  if [[ -e "$dest" && "$FORCE" -ne 1 ]]; then
    skip "$dest (already exists — use --force to overwrite)"
    return 0
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    ok "would write $dest"
    return 0
  fi
  mkdir -p "$(dirname "$dest")"
  printf '%s\n' "$content" > "$dest"
  ok "wrote $dest"
}

# --- role installers --------------------------------------------------------
install_pm() {
  info "Installing Product Manager (pm) role tooling"

  write_file "docs/pm/README.md" <<'EOF'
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
EOF

  write_file "docs/pm/templates/PRD.md" <<'EOF'
# PRD — <Feature name>

- **Ticket:** <TICKET-ID>
- **Author:** <name>
- **Status:** Draft | In review | Approved
- **Last updated:** <YYYY-MM-DD>

## 1. Problem

What user or business problem are we solving? Who is affected, and how do
we know it matters (data, support tickets, interviews)?

## 2. Goals & non-goals

**Goals**
- <measurable outcome>

**Non-goals**
- <explicitly out of scope>

## 3. Success metrics

| Metric | Baseline | Target |
|---|---|---|
| <e.g. conversion> | <x> | <y> |

## 4. User stories

- As a <persona>, I want <capability> so that <benefit>.

## 5. Requirements

### Functional
- [ ] <requirement>

### Non-functional
- [ ] Performance / availability / security / accessibility constraints.

## 6. Scope & phasing

- **MVP:** <smallest shippable slice>
- **Later:** <follow-ups>

## 7. Open questions

- <question> — owner: <name>

## 8. References

- Designs, research, related tickets.
EOF

  write_file "docs/pm/templates/tech-spec.md" <<'EOF'
# Tech Spec — <Feature name>

- **Ticket:** <TICKET-ID>
- **PRD:** <link to PRD>
- **Author(s):** <engineering owner>
- **Status:** Draft | In review | Approved

## 1. Summary

One paragraph: what we are building and the chosen approach.

## 2. Context & constraints

Existing architecture touched, axis options in play (see
`backend/docs/ADAPTERS.md`), and constraints (deadlines, compliance).

## 3. Proposed design

- Data model / schema changes
- API contract changes (link `api-contract.yaml`)
- Sequence of key flows

## 4. Alternatives considered

| Option | Pros | Cons | Decision |
|---|---|---|---|

## 5. Rollout & migration

Feature flags, data migration, backward compatibility.

## 6. Observability

Metrics, logs, alerts to add.

## 7. Risks

- <risk> → mitigation.
EOF

  write_file "docs/pm/templates/test-plan.md" <<'EOF'
# Test Plan — <Feature name>

- **Ticket:** <TICKET-ID>
- **PRD:** <link>

## Acceptance criteria

- [ ] Given <state>, when <action>, then <outcome>.

## Test scenarios

| # | Scenario | Type | Priority | Expected result |
|---|---|---|---|---|
| 1 | <happy path> | E2E | P0 | <result> |
| 2 | <edge case> | Integration | P1 | <result> |

## Out of scope

- <not covered by this plan>
EOF

  write_file ".claude/commands/prd.md" <<'EOF'
---
description: Draft or review a Product Requirements Document from a short brief.
---

You are helping a Product Manager on this lintas service repo.

Follow `docs/pm/templates/PRD.md` as the required structure. Given the brief
below, produce a complete PRD draft. Keep the PRD content in English (repo
convention); you may discuss and clarify in Bahasa Indonesia.

If the brief is thin, ask up to 3 clarifying questions first, then draft.
Save the result to `docs/pm/<TICKET-ID>/PRD.md` when the user is happy.

Brief:
$ARGUMENTS
EOF

  info "PM role installed. Next steps:"
  printf '  • %s\n' \
    "Copy a template: cp docs/pm/templates/PRD.md docs/pm/<TICKET-ID>/PRD.md" \
    "Draft a PRD in Claude Code: /prd <one-line brief>"
}

install_pointer_role() {
  local role="$1" folder="$2"
  info "Installing $role role tooling"
  if [[ ! -d "$folder" ]]; then
    warn "$folder/ not present in this repo — skipping $role pointers."
    return 0
  fi
  ok "$role works out of $folder/"
  printf '  • %s\n' \
    "Rules:   $folder/CLAUDE.md" \
    "Readme:  $folder/README.md"
}

# --- arg parsing ------------------------------------------------------------
[[ $# -eq 0 ]] && { usage; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --role) ROLE="${2:-}"; shift 2 || die "--role needs a value" ;;
    --role=*) ROLE="${1#*=}"; shift ;;
    --force) FORCE=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --list) list_roles; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done

[[ -n "$ROLE" ]] || die "no role given. Try: ./install.sh --list"

case "$ROLE" in
  pm)       install_pm ;;
  backend)  install_pointer_role backend backend ;;
  frontend) install_pointer_role frontend frontend ;;
  qa)       install_pointer_role qa qa-test ;;
  *)        die "unknown role: '$ROLE'. Run ./install.sh --list to see roles." ;;
esac

info "Done."
