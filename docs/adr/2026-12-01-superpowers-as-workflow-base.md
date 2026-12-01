# ADR-001: Superpowers is the workflow backbone; Vide-Coder only adds gates

- **Status**: Accepted
- **Proposed by**: AI Agent (Claude Code), approved by the base maintainer
- **Date**: `2026-12-01`

---

## 📋 1. CONTEXT & PROBLEM STATEMENT
Vide-Coder defined its own 11-step workflow (`.agent/rules/00-ai-workflow.md`) **and** told agents to use Superpowers
for steps 1/5/7/8/9. Six Vide-Coder skills (`discovery-brainstorm`, `plan-implementation`, `git-worktree-flow`,
`tdd-workflow`, `code-review`, `skill-creator`) were thin wrappers around Superpowers skills (`brainstorming`,
`writing-plans`, `using-git-worktrees`, `test-driven-development`, `requesting-code-review`, `writing-skills`).
Agents received two sets of instructions for the same job and followed them inconsistently. Superpowers was also
assumed to be installed without anything checking it.

## 💡 2. CONSIDERED OPTIONS

### Option A: Keep the 11-step workflow, keep the wrapper skills
- **Pros**: no migration.
- **Cons**: two sources of truth; wrappers drift from upstream Superpowers; agents pick whichever triggers first.

### Option B: Superpowers is the workflow; Vide-Coder contributes only gates
- **Pros**: one process for every prompt; upstream improvements arrive for free; the base only owns what Superpowers
  lacks (spec/ADR/Jira/traceability/security/knowledge).
- **Cons**: Superpowers becomes a hard dependency, installed per agent.

## ✅ 3. DECISION
**Option B.** Every task follows the Superpowers loop
(`brainstorming → using-git-worktrees → writing-plans → subagent-driven-development/executing-plans → test-driven-development
→ verification-before-completion → requesting-code-review → finishing-a-development-branch`).
Vide-Coder attaches **gates** to specific points of that loop (see `.agent/rules/00-ai-workflow.md` and the
`superpowers-gates` skill). The six wrapper skills and the `/discovery`, `/plan`, `/implement`, `/validate` commands are removed;
their unique content (coverage commands per stack, branch naming, Semgrep gate) moves into the gate table and rules 03/04.

## 📈 4. CONSEQUENCES
- **Positive**: single process; fewer skills (16 → 11); the SessionStart hook warns when Superpowers is missing;
  `.claude/settings.json` enables the plugin for everyone who opens the repo in Claude Code.
- **Negative / Risks to watch**: each agent must install Superpowers separately (Cursor: `/add-plugin superpowers`,
  Antigravity: `agy plugin install https://github.com/obra/superpowers`). Discovery / Impact / Self-Validation are kept,
  now as gates G1/G2/G7 — the Constitution's "never skip" rule still applies.
