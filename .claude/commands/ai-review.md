---
description: Gate G8 — security + traceability review on top of Superpowers requesting-code-review
---

Run **gate G8** for the current change (attach to Superpowers `requesting-code-review`).

1. Security: dispatch persona `security-reviewer` — Claude Code: Task/Agent tool subagent_type `security-reviewer` (`.claude/agents/security-reviewer.md`); Cursor/Antigravity: read `.agent/agents/security-reviewer.md`. Semgrep (OWASP Top 10): 0 High/Critical. Semgrep missing ⇒ say so, an unrun scan is not a clean scan.
2. Code review itself: Superpowers `requesting-code-review` / `receiving-code-review` (+ CodeRabbit on the PR).
3. Check architecture compliance (`02-architecture-principles.md`) and `@SpecRef` traceability (`code-traceability`).
4. Resolve every important finding before `finishing-a-development-branch`.

Next: Superpowers `finishing-a-development-branch` → `/commit` → after merge `/knowledge-update`.
