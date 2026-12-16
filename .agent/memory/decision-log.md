# ARCHITECTURE DECISION HISTORY & LESSONS LEARNED (decision-log.md)

This file keeps a short log of the architecture decisions that have been approved and the lessons learned during development.

---

## 📜 DECISION LOG

| Date | Decision | Approver / ADR | Notes |
| :--- | :--- | :--- | :--- |
| 2026-07-23 | Initialize the Vide-coder project structure following the AI Workflow standard | ADR-000 | Separate `.agent/`, `docs/`, `plans/`, `tasks/`, and `src/` |
| 2026-12-01 | Superpowers is the workflow backbone; Vide-Coder only attaches gates G0–G9; removed 6 wrapper skills + 4 commands | [ADR-001](../../docs/adr/2026-12-01-superpowers-as-workflow-base.md) | Superpowers becomes a hard dependency, enabled in `.claude/settings.json` |
| 2026-12-01 | Add Codex as the fourth supported agent (AGENTS.md + `.agents/skills/` + generated `.codex/config.toml`) | [ADR-002](../../docs/adr/2026-12-01-add-codex-support.md) | Codex loads project config only when trusted |
| 2026-12-16 | Propose Mode C for direct language upgrades | [ADR-003](../../docs/adr/2026-12-16-mode-c.md) | Select tools per module at setup and verify behavior against X |

---

## 💡 LESSONS LEARNED

- Always check the `docs/spec-changes/` directory before working on a task to avoid violating the latest spec from meetings/Jira Q&A.
- Always call GitNexus to analyze the Blast Radius before refactoring a core function.
