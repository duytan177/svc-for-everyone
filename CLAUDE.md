# CLAUDE.md — Entry point for Claude Code

> This is a **pointer** file. The single source of truth for the workflow is
> [`.agent/rules/00-ai-workflow.md`](.agent/rules/00-ai-workflow.md). Do not copy the workflow content here — just point to it.

## MUST READ BEFORE DOING ANYTHING

1. The workflow (Superpowers loop + Vide-Coder gates): [`.agent/rules/00-ai-workflow.md`](.agent/rules/00-ai-workflow.md)
2. Code style: [`.agent/rules/01-code-style.md`](.agent/rules/01-code-style.md)
3. Architecture principles: [`.agent/rules/02-architecture-principles.md`](.agent/rules/02-architecture-principles.md)
4. Git/Jira workflow: [`.agent/rules/03-git-jira-workflow.md`](.agent/rules/03-git-jira-workflow.md)
5. Testing/QA: [`.agent/rules/04-testing-qa.md`](.agent/rules/04-testing-qa.md)

## THE PROCESS (summary — see the source file for details)

**Superpowers is the process** (hard dependency — `/plugin install superpowers@claude-plugins-official`; `.claude/settings.json` enables it):

`brainstorming → using-git-worktrees → writing-plans → subagent-driven-development / executing-plans (+ test-driven-development) → verification-before-completion → requesting-code-review → finishing-a-development-branch`

Vide-Coder adds **gates** at each step (skill [`superpowers-gates`](.claude/skills/superpowers-gates/SKILL.md)):
G1 Discovery/Clarify · G2 Impact · G3 ADR · G4 Spec · G5 Jira breakdown · G6 `/analyze` · G7 measured coverage ≥80% · G8 Semgrep · G9 commit + knowledge update.

- **Never skip** G1 Discovery, G2 Impact Analysis, G7 Self-Validation.
- Save artifacts to `docs/discovery/`, `docs/specs/`, `plans/`, `tasks/` — not `docs/superpowers/`.

## GATE COMMANDS

[`.claude/commands/`](.claude/commands/): `/clarify`, `/impact`, `/architecture`, `/spec`, `/breakdown`, `/analyze`, `/ai-review`, `/commit`, `/knowledge-update`, `/fe`, `/ui`.

## SUBAGENTS & SKILLS

- Subagents: [`.claude/agents/`](.claude/agents/) (architect, planner, security-reviewer, e2e-runner, build-error-resolver); persona text for other agents in [`.agent/agents/`](.agent/agents/).
- Vide-Coder skills (SKILL.md standard): [`.claude/skills/`](.claude/skills/) (mirrored to `.agents/skills/` for Antigravity).
- Plugin / MCP matrix + token budgeting: [`.agent/plugins/README.md`](.agent/plugins/README.md).

## SOURCE LOCATION

The target project's source lives in **`workspace/<project-name>/`** (fully gitignored — see [`workspace/README.md`](workspace/README.md)). Read/edit/test code HERE, not in the base root.

## MCP

The MCP config for Claude Code is in [`.mcp.json`](.mcp.json) (the filesystem server points to `./workspace`). Only enable MCP per phase (see token budgeting in plugins/README.md).
