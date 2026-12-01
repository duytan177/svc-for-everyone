# SUPERPOWERS — METHODOLOGY ENGINE (superpowers.md)

**Priority level**: ⭐⭐⭐⭐⭐
**Source**: https://github.com/obra/superpowers
**Role**: **Skill/workflow engine** — a set of self-activating skills that handle the "skilled developer" part:
brainstorming, writing-plans, using-git-worktrees, subagent-driven-development, executing-plans,
test-driven-development, verification-before-completion, requesting/receiving-code-review,
finishing-a-development-branch, systematic-debugging, dispatching-parallel-agents, writing-skills, using-superpowers.

> ⚠️ **Don't confuse** this with [`superpower.md`](superpower.md) = "Superpower **code-graph**" (a different symbol-indexing tool). They are completely different things.

---

## 🧩 POSITION IN THE VIDE-CODER WORKFLOW

**Superpowers IS the process** for every task (ADR-001). Vide-Coder only attaches gates G0–G9 to its steps — see
[`.agent/rules/00-ai-workflow.md`](../rules/00-ai-workflow.md) and the `superpowers-gates` skill.

| Superpowers Skill | Vide-Coder gates attached |
| :-- | :-- |
| `brainstorming` | G1 Discovery/Clarify · G2 Impact · G3 ADR · G4 Spec |
| `writing-plans` | G5 Jira breakdown · G6 /analyze |
| `using-git-worktrees`, `subagent-driven-development`, `executing-plans` | branch naming · traceability · FE skill |
| `test-driven-development`, `verification-before-completion` | G7 measured coverage ≥80% |
| `requesting-code-review`, `receiving-code-review` | G8 Semgrep + security-reviewer |
| `finishing-a-development-branch` | G9 commit · PR · knowledge update |

---

## 📦 INSTALLATION (each agent installs SEPARATELY — the plugin does not transfer between harnesses)

| Agent | How to install |
| :-- | :-- |
| **Claude Code** | `/plugin install superpowers@claude-plugins-official` (already enabled in `.claude/settings.json`; alt: `/plugin marketplace add obra/superpowers-marketplace` → `/plugin install superpowers@superpowers-marketplace`) |
| **Cursor** | `/add-plugin superpowers` in Agent chat |
| **Antigravity** | `agy plugin install https://github.com/obra/superpowers` |
| **Codex** | CLI: `/plugins` → search `superpowers` → *Install Plugin* · App: Plugins → Coding → Superpowers → `+` |

After installation, the skills **self-activate** (session-start hook + contextual detection) — no command needed.

## 🔗 INTEGRATION NOTES
- User instruction > Superpowers skill > default behavior.
- Process-skills (brainstorm/plan) run before implementation-skills.
- If an agent cannot install Superpowers → follow the loop described in `AGENTS.md` manually, keeping every gate.
- Superpowers' default output paths (`docs/superpowers/…`) are overridden to `docs/discovery/`, `docs/specs/`, `plans/`.
