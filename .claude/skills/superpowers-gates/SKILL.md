---
name: superpowers-gates
description: >
  Vide-Coder enterprise gates attached to the Superpowers loop (discovery, impact, ADR, spec, Jira breakdown,
  consistency gate, measured coverage, Semgrep, semantic commit, knowledge update). Use WHENEVER a Superpowers skill
  runs — brainstorming, writing-plans, using-git-worktrees, executing-plans, subagent-driven-development,
  verification-before-completion, requesting-code-review, finishing-a-development-branch — or the user asks to build,
  fix, change, or refactor anything in workspace/.
license: MIT
metadata: { author: vide-coder, version: "1.0" }
---

# Superpowers Gates

Superpowers owns the process. This skill tells you which Vide-Coder gate to run **at each Superpowers step**.
Full table: `.agent/rules/00-ai-workflow.md`.

## Before anything
- Superpowers not available (no `brainstorming` / `writing-plans` skill)? **STOP** and tell the user to install it
  (`/plugin install superpowers@claude-plugins-official`). Do not improvise the loop.
- Source lives in `workspace/<project-name>/`. Constraints live in `docs/CONSTITUTION.md` (or `docs/specs/<name>/CONSTITUTION.md`).

## Gates per Superpowers step

| When Superpowers runs… | Also do (Vide-Coder) |
| :-- | :-- |
| `brainstorming` | **G1** read `docs/client-requirements/`, `docs/basic-design/`, or `docs/specs/_baseline/`; resolve blockers with `clarify-requirements`; save the design to `docs/discovery/discovery-YYYYMMDD-<feature>.md` (not `docs/superpowers/`). **G2** `impact-analysis` before the design is approved. **G3** `architecture-decision` (ADR) if the architecture changes. **G4** `write-spec` once approved. |
| `using-git-worktrees` | Branch `feature\|fix\|refactor\|hotfix/PROJECT-XXX-desc` (rule 03). |
| `writing-plans` | Save to `plans/yyyy-mm-dd-<feature>.md`. **G5** `task-breakdown` → `tasks/backlog/PROJECT-XXX.md`. **G6** `analyze-consistency` — any 🔴 BLOCKER ⇒ do not execute. |
| `subagent-driven-development` / `executing-plans` | Move task to `tasks/in-progress/`. Add `@SpecRef` (`code-traceability`). FE ⇒ `ui-ux-promax`. Dispatch personas from `.claude/agents/`. |
| `verification-before-completion` | **G7** run the stack's coverage tool and report the measured % (≥80%), plus lint, typecheck, Playwright E2E (rule 04). Persona `e2e-runner`; on build errors `build-error-resolver`. |
| `requesting-code-review` | **G8** persona `security-reviewer` + Semgrep: 0 High/Critical. An unrun scan is not a clean scan. |
| `finishing-a-development-branch` | **G9** commit via `semantic-commit`; PR with `.github/pull_request_template.md`; after merge `knowledge-update`. |

## Mode C (version upgrade X → XX)
Task is an upgrade ⇒ also load skill `upgrade-migration`: profile in `docs/specs/<name>/upgrades/<module>/PROFILE.md`,
X baseline locked before any code change, G7 also needs `upgrade-compare.sh compare` = 0, G8 also needs a rollback rehearsal.

## HARD-GATES
G1 blockers open, G2 blast radius missing, G6 🔴, G7 red, G8 High/Critical ⇒ **STOP and report**, never continue silently.
