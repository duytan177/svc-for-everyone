#!/usr/bin/env bash
# SessionStart hook — Superpowers drives the process; this injects the Vide-Coder gates on top.
# Stdout is injected by Claude Code as additionalContext.

# Best-effort check that the Superpowers plugin is installed for this user.
sp_status="installed"
if ! grep -rqs '"superpowers@' "$HOME/.claude/plugins/installed_plugins.json" 2>/dev/null \
   && ! ls -d "$HOME"/.claude/plugins/cache/*/superpowers >/dev/null 2>&1; then
  sp_status="NOT DETECTED"
fi

cat <<EOF
[VIDE-CODER] Process = Superpowers loop + Vide-Coder gates (source: .agent/rules/00-ai-workflow.md).
Superpowers plugin: ${sp_status}.
EOF

if [ "$sp_status" != "installed" ]; then
  cat <<'EOF'
⚠️ Superpowers is a HARD dependency. Before doing any task, tell the user to run:
   /plugin install superpowers@claude-plugins-official   (then restart the session)
EOF
fi

cat <<'EOF'
- Every work request: brainstorming → using-git-worktrees → writing-plans → subagent-driven-development/executing-plans
  (+ test-driven-development) → verification-before-completion → requesting-code-review → finishing-a-development-branch.
- At each step apply the matching gate from the `superpowers-gates` skill (G1 discovery/clarify, G2 impact, G3 ADR, G4 spec,
  G5 Jira breakdown, G6 /analyze, G7 measured coverage ≥80%, G8 Semgrep, G9 semantic commit + knowledge update).
- Outputs go to docs/discovery/, docs/specs/, plans/, tasks/ — not docs/superpowers/.
- Project source lives in workspace/<project-name>/ (do NOT code at the root). Follow docs/CONSTITUTION.md.
EOF
