# STANDARDIZED PROGRAMMING WORKFLOW FOR AI AGENTS (00-ai-workflow.md)

This document is the **SINGLE SOURCE OF TRUTH** for the workflow. All AI Agents (Claude Code, Cursor, Antigravity, Codex) **MUST comply 100%**.

Vide-Coder is a **workflow overlay base** — it layers on top of any repo (new or existing) **without touching the target project's source**.
Decision record: [`ADR-001`](../../docs/adr/2026-12-01-superpowers-as-workflow-base.md).

---

## 🛑 GOLDEN RULES

1. **SUPERPOWERS IS THE PROCESS**: every prompt that asks for work (feature, bug, change, refactor) runs through the
   [Superpowers](https://github.com/obra/superpowers) loop below. Vide-Coder does **not** define a parallel process — it only adds **gates**.
2. **SUPERPOWERS MUST BE INSTALLED**: it is a hard dependency, installed per agent (see [`superpowers.md`](../plugins/superpowers.md)).
   If it is missing, STOP and tell the user how to install it — do not improvise the loop from memory.
3. **THE BASE IS AN OVERLAY**: the target project's source lives in `workspace/<project-name>/` (fully gitignored) — read/edit code HERE, not at the root.
4. **NEVER SKIP** gates G1 (Discovery), G2 (Impact) and G7 (Self-Validation).
5. **ENTERPRISE ARTIFACTS GO TO VIDE-CODER FOLDERS**: Superpowers' default output paths are overridden —
   designs → `docs/discovery/` + `docs/specs/`, plans → `plans/`, tasks → `tasks/`.

---

## 🔄 THE LOOP (Superpowers) + GATES (Vide-Coder)

```mermaid
flowchart TD
    P[User prompt: feature / bug / change] --> B[brainstorming]
    B --> G1{{G1 Discovery+Clarify}} --> G2{{G2 Impact}} --> G3{{G3 ADR if architecture changes}} --> G4{{G4 Spec}}
    G4 --> W[using-git-worktrees]
    W --> PL[writing-plans]
    PL --> G5{{G5 Task breakdown}} --> G6{{G6 Analyze GATE}}
    G6 --> E[subagent-driven-development / executing-plans<br/>+ test-driven-development + systematic-debugging]
    E --> V[verification-before-completion] --> G7{{G7 Self-validation}}
    G7 --> R[requesting-code-review / receiving-code-review] --> G8{{G8 Security + traceability}}
    G8 --> F[finishing-a-development-branch] --> G9{{G9 Commit + PR + Knowledge}}
```

| # | Attached to Superpowers skill | Vide-Coder gate | Skill / command | Blocks when |
| :-- | :-- | :-- | :-- | :-- |
| G0 | *(before the loop, brownfield only)* | Onboarding: index + baseline + constitution | `onboard-existing.sh` | — |
| G1 | `brainstorming` | Read `docs/client-requirements/`, `docs/basic-design/` or `docs/specs/_baseline/`; record the design in `docs/discovery/`; resolve blockers | `clarify-requirements` · `/clarify` | blocker questions open |
| G2 | `brainstorming` (before design approval) | Blast radius via Graphify/GitNexus | `impact-analysis` · `/impact` | blast radius not listed |
| G3 | `brainstorming` | ADR/RFC for architecture changes; persona `architect` | `architecture-decision` · `/architecture` | major change without ADR |
| G4 | after design approval | Functional + technical spec `docs/specs/SPEC-XXX.md` | `write-spec` · `/spec` | — |
| — | `using-git-worktrees` | Branch `feature\|fix\|refactor\|hotfix/PROJECT-XXX-desc` (rule 03) | — | — |
| G5 | `writing-plans` | Save plan to `plans/yyyy-mm-dd-<feature>.md`; Jira tasks in `tasks/backlog/` | `task-breakdown` · `/breakdown` | — |
| G6 | before execution | Consistency REQ↔SPEC↔ADR↔PLAN↔TASK + `docs/CONSTITUTION.md` | `analyze-consistency` · `/analyze` | any 🔴 BLOCKER |
| — | `subagent-driven-development` / `executing-plans` | Code in `workspace/<name>/`; `@SpecRef` traceability; FE via `ui-ux-promax` | `code-traceability`, `ui-ux-promax` · `/fe` | — |
| G7 | `verification-before-completion` | **Measured** coverage ≥ 80% + lint + typecheck + E2E (rule 04); personas `e2e-runner`, `build-error-resolver` | rule 04 | any check red |
| G8 | `requesting-code-review` | Semgrep 0 High/Critical; persona `security-reviewer`; CodeRabbit | `/ai-review` | High/Critical open |
| G9 | `finishing-a-development-branch` | Semantic commit; PR template + CODEOWNERS; knowledge update | `semantic-commit` · `/commit`, `knowledge-update` · `/knowledge-update` | — |

The `superpowers-gates` skill carries this table into the agent's context so the gates trigger at the right moment.

---

## 👥 PERSONAS / SUBAGENTS

`architect` (G3), `planner` (G5), `e2e-runner` + `build-error-resolver` (G7), `security-reviewer` (G8).
**Claude Code** dispatches them as real subagents (`.claude/agents/<name>.md`), typically from `subagent-driven-development`.
**Cursor / Antigravity / Codex**: read `.agent/agents/<name>.md` and role-play the persona in-session.

---

## 🧭 ENTRY POINTS

- **New project (greenfield)**: drop the BRD into `docs/client-requirements/` (+ Excel into `docs/basic-design/`), fill `docs/CONSTITUTION.md`, then just describe the work — `brainstorming` starts the loop.
- **Existing project (brownfield)**: run G0 once (`onboard-existing.sh workspace/<name>`), then each change request / bug enters the loop at `brainstorming`.
- **Language/runtime upgrade X → XX (Mode C)**: project onboarded as brownfield, then
  `workspace-setup.sh --upgrade <name> --module <path> --to <XX> [--framework <fw>@<XX|keep>]` and skill `upgrade-migration` ([SPEC-003](../../docs/specs/SPEC-003.md)).
  Same loop and gates, plus one hard rule: **no application code changes before the X baseline is locked**
  (`upgrade-compare.sh lock`), and G7 additionally requires `upgrade-compare.sh compare` exit 0.
- **Bugs**: Superpowers `systematic-debugging` runs inside the loop; G2 and G7 still apply.
