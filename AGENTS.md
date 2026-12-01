# AGENTS.md — Standard entry point for AI Agents (Antigravity + agents.md-compatible tools)

> This file follows the [agents.md](https://agents.md) standard. It is a **pointer** — the single source of truth
> for the workflow is [`.agent/rules/00-ai-workflow.md`](.agent/rules/00-ai-workflow.md).
> (Claude Code reads `CLAUDE.md`; Cursor reads `.cursor/rules/`; Antigravity reads this file. They all point back here.)

## MUST READ BEFORE CODING

1. The workflow (Superpowers loop + Vide-Coder gates) — **single source of truth**: [`.agent/rules/00-ai-workflow.md`](.agent/rules/00-ai-workflow.md)
2. Code style: [`.agent/rules/01-code-style.md`](.agent/rules/01-code-style.md)
3. Architecture principles: [`.agent/rules/02-architecture-principles.md`](.agent/rules/02-architecture-principles.md)
4. Git/Jira workflow: [`.agent/rules/03-git-jira-workflow.md`](.agent/rules/03-git-jira-workflow.md)
5. Testing/QA: [`.agent/rules/04-testing-qa.md`](.agent/rules/04-testing-qa.md)

## THE PROCESS (summary)

**Superpowers is the process** — install it in Antigravity first: `agy plugin install https://github.com/obra/superpowers`.
If you cannot install it, follow the loop below manually, step by step.

```
brainstorming                      + G1 Discovery/Clarify · G2 Impact · G3 ADR · G4 Spec
  → using-git-worktrees            + branch feature|fix|refactor|hotfix/PROJECT-XXX-desc
  → writing-plans                  + plans/ · G5 Jira breakdown (tasks/backlog/) · G6 /analyze GATE
  → subagent-driven-development / executing-plans (+ test-driven-development) — code in workspace/<project-name>/
  → verification-before-completion + G7 measured coverage ≥80%, lint, typecheck, E2E
  → requesting-code-review         + G8 Semgrep 0 High/Critical
  → finishing-a-development-branch + G9 semantic commit · PR · knowledge update
```

## GOLDEN RULES

- **Never skip** G1 Discovery, G2 Impact Analysis, G7 Self-Validation.
- Save artifacts to `docs/discovery/`, `docs/specs/`, `plans/`, `tasks/` — not `docs/superpowers/`.
- Commit: Conventional Commits (+ Jira ID for project work, see rule 03).
- Definition of Done: [`docs/DEFINITION-OF-DONE.md`](docs/DEFINITION-OF-DONE.md).
- Always update [`.agent/memory/decision-log.md`](.agent/memory/decision-log.md) + [`docs/traceability-matrix.md`](docs/traceability-matrix.md) at the end.

## SOURCE LOCATION

The target project's source lives in **`workspace/<project-name>/`** (fully gitignored — see `workspace/README.md`).
Read/edit/test code HERE, NOT in the base root.

## BUILD / TEST COMMANDS

> Run inside `workspace/<project-name>/` according to the project's stack.

```bash
# Example (Node/TS) — cd into the project in the workspace first:
# (cd workspace/<project-name> && npm run lint && npm run typecheck && npm test)
bash .agent/scripts/verify-plugins.sh    # check the plugin toolchain (run at the base root)
```

## SKILLS (Agent Skills open standard — shared by every agent)

Skills are written **once** following the `SKILL.md` standard (folder + frontmatter), shared across Claude Code, Cursor, and Antigravity.
Standardization details: [`docs/AGENT-STANDARD.md`](docs/AGENT-STANDARD.md).

- **Antigravity** scans skills at **`.agents/skills/<name>/SKILL.md`**.
- **Claude Code** reads **`.claude/skills/<name>/SKILL.md`** (canonical).
- After adding/editing a canonical skill → run `bash .agent/scripts/sync-skills.sh` to sync.
- Gate map: `superpowers-gates` · FE: `ui-ux-promax` (beautiful FE, anti-AI-slop, design-to-code).

## MCP / PLUGINS

- Plugin matrix + token budgeting: [`.agent/plugins/README.md`](.agent/plugins/README.md).
- **One MCP setup**: edit servers in [`.agent/mcp/servers.json`](.agent/mcp/servers.json), keys in `.env`, then run
  `bash .agent/scripts/setup-mcp.sh` to sync all agents.
- Generated per-agent configs: `.mcp.json` (Claude Code) · `.cursor/mcp.json` (Cursor) · `.agents/mcp_config.json` (Antigravity).
