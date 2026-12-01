---
description: Gate G5 — Jira task breakdown from the Superpowers plan
argument-hint: [PLAN or feature]
---

Run **gate G5 — TASK BREAKDOWN** for: $ARGUMENTS (right after Superpowers `writing-plans`, from `plans/<file>.md`)

1. Apply the skill `.claude/skills/task-breakdown/SKILL.md`.
2. Break down Epic → Story → Task → Subtask; create `tasks/backlog/PROJECT-XXX.md` following `tasks/backlog/jira-task-template.md`.
3. Each task has clear Acceptance Criteria, an estimate, and a link to SPEC-XXX.
4. Update `docs/traceability-matrix.md`: SPEC → TASK.

Next: `/analyze` (gate G6).
