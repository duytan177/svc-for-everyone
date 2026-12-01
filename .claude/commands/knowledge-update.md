---
description: Gate G9 — Knowledge Update after Superpowers finishing-a-development-branch / merge
argument-hint: [PROJECT-XXX]
---

Run **gate G9 — KNOWLEDGE UPDATE** for: $ARGUMENTS (after the branch is finished / merged)

1. Apply the skill `.claude/skills/knowledge-update/SKILL.md`.
2. Re-index Graphify / GitNexus / Superpower Knowledge Graph.
3. Update `.agent/memory/decision-log.md` and `.agent/memory/context.md`.
4. Update `docs/traceability-matrix.md` (TASK → PR, status ✅).
5. Write a changelog to `docs/spec-changes/` if the spec changed.
6. Move the task `tasks/in-progress/PROJECT-XXX.md` → `tasks/completed/`.
7. Worktree cleanup is handled by Superpowers `finishing-a-development-branch`.

Wrap-up: ready to MERGE / RELEASE.
