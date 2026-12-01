# ADR-002: Add Codex as the fourth supported agent

- **Status**: Accepted
- **Proposed by**: AI Agent (Claude Code), requested by the base maintainer
- **Date**: `2026-12-01`

---

## 📋 1. CONTEXT & PROBLEM STATEMENT
The Constitution limited the base to exactly three agents (Claude Code, Cursor, Antigravity) and an earlier change removed Codex.
The team now wants to run the same workflow (Superpowers loop + gates, ADR-001) from OpenAI Codex.

## 💡 2. CONSIDERED OPTIONS

### Option A: Keep three agents
- **Pros**: smaller surface to maintain.
- **Cons**: Codex users get no rules, skills, or MCP.

### Option B: Add Codex, reusing existing shared artifacts
- **Pros**: Codex already reads `AGENTS.md` and scans `.agents/skills/` (open Agent Skills standard), so rules and skills need no new copy.
  Only MCP needs a new generated file (`.codex/config.toml`). Superpowers ships a Codex plugin.
- **Cons**: one more generated config; Codex has no per-repo slash commands, so gates are invoked as skills (`$name`).

## ✅ 3. DECISION
**Option B.** `setup-mcp.sh` also generates `.codex/config.toml` from `.agent/mcp/servers.json`. Secrets are never written: they are
forwarded from the shell with `env_vars` (renamed keys such as Magic's `API_KEY` are mapped through an `sh -c` wrapper).
`AGENTS.md` gets a Codex section; `self-test.sh` checks the TOML stays in sync.

## 📈 4. CONSEQUENCES
- **Positive**: four agents share one workflow, one skill set, one MCP definition.
- **Negative / Risks to watch**: Codex loads project `.codex/` config only for **trusted** projects; the `.agents/skills/` mirror is gitignored,
  so `sync-skills.sh` must run after cloning (done by `init.sh`).
