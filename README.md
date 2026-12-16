# VIDE-CODER — AI AGENT WORKFLOW BASE (Overlay)

**Vide-Coder is NOT an app.** It is a reusable **workflow base / overlay** you drop into **any repo** to force
every supported AI Agent — **Claude Code · Cursor · Antigravity · Codex** — to follow **one unified workflow**:

> **the [Superpowers](https://github.com/obra/superpowers) loop** (brainstorm → plan → TDD → review → finish) **+ Vide-Coder enterprise gates** (spec, ADR, Jira, traceability, security, knowledge)

Skills/plugins reuse **well-known, off-the-shelf tools** (Superpowers, Graphify, GitNexus, Context7, Semgrep…) —
the base **orchestrates**, it does **not** rebuild them. The target project's source lives in `workspace/` and is never touched.

---

## ⚡ TL;DR — start here every time

```bash
# 0) One-shot bootstrap (hooks + plugins + skills + MCP wiring)
bash .agent/scripts/init.sh

# 1) Put your MCP keys in ONE place, then sync all four agents
cp .env.example .env      # fill GITHUB_/FIGMA_/TWENTYFIRST_/POSTGRES_ keys
bash .agent/scripts/setup-mcp.sh

# 2) Bring in the project source (auto-detects stack, configures MCP/skills per repo)
bash .agent/scripts/workspace-setup.sh <repo-url> <name>     # existing/customize project
#   └─ new project instead:  mkdir -p workspace/<name>       # then init your source there

# 3) Fill the project constitution, then run the workflow
#    install Superpowers (/plugin install superpowers@claude-plugins-official), edit docs/CONSTITUTION.md,
#    then just describe the task — Superpowers brainstorming starts the loop, gates G1–G9 attach to it

# Check the base is healthy any time:
bash .agent/scripts/self-test.sh
```

---

## 🚀 STARTING A PROJECT — step by step

Everything below runs **at the base root**. Source code always goes into `workspace/<project-name>/`.

### Mode A — NEW project (greenfield)

```bash
bash .agent/scripts/init.sh                       # bootstrap the base
cp .env.example .env && bash .agent/scripts/setup-mcp.sh   # keys + MCP
mkdir -p workspace/<name>                          # create the source here (npm init, etc.)
# Drop inputs:
#   docs/client-requirements/   ← BRD / PDF / Word / MD from the client
#   docs/basic-design/          ← .xlsx basic-design from PO/BA
# Fill docs/CONSTITUTION.md (tech stack, invariant constraints, quality thresholds)
```
→ Then describe the work — Superpowers `brainstorming` starts the loop (gate G1 reads these inputs).

### Mode B — EXISTING / CUSTOMIZE project (brownfield)

```bash
bash .agent/scripts/init.sh
cp .env.example .env && bash .agent/scripts/setup-mcp.sh

# Clone + auto-configure (stack detection → per-repo MCP/skills; auto old-code snapshot):
bash .agent/scripts/workspace-setup.sh <repo-url> <name> [branch]
#   many at once:  cp workspace/projects.example.txt workspace/projects.txt   (edit)
#                  bash .agent/scripts/workspace-setup.sh --manifest workspace/projects.txt

# Index the legacy code into a knowledge graph (all workspace projects):
bash .agent/scripts/graphify-setup.sh

# Onboarding: generate a current-state baseline for Impact Analysis:
bash .agent/scripts/onboard-existing.sh workspace/<name>
```
→ Each change (bug/feature) enters the loop at Superpowers `brainstorming` as a *change request* → G2 Impact Analysis on the code graph → continue.

> 🧭 **Customize projects get a read-only OLD-code snapshot** in `reference/<name>/` (auto-created for git repos with history).
> Trace before changing: `diff -ru reference/<name>/<path> workspace/<name>/<path>`. Refresh: `reference-snapshot.sh <name> --force`.

### Mode C — UPGRADE a language/runtime version (X → XX, one release)

```bash
# Project already in workspace/ via Mode B. Scaffold the profile for ONE module:
bash .agent/scripts/workspace-setup.sh --upgrade <name> --module <path> --to <XX> [--framework <fw>@<XX|keep>]
#   --to = language/runtime (e.g. 8.3) · --framework once per framework (e.g. laravel@11, spring-boot@keep)
#   exit 3 → several modules found: ask which one, re-run with --module
#   → docs/specs/<name>/upgrades/<module-id>/PROFILE.md   (X clues, candidate tools; never overwritten)

# Lock X behavior before touching code, then prove parity on XX:
bash .agent/scripts/upgrade-compare.sh record|lock|compare <evidence-dir>   # 0 parity · 1 regression · 2 invalid
```
→ Then describe the upgrade — skill `upgrade-migration` runs inside the normal loop: verify X/XX → breaking changes + deps →
pin tools (Rector, OpenRewrite, pyupgrade, `ng update`, …) → **lock X baseline** → codemod + AI fixes → parity + G7/G8 → rollback rehearsal.
Spec: [SPEC-003](docs/specs/SPEC-003.md) · decision: [ADR-003](docs/adr/2026-12-16-mode-c.md).

---

## 📂 BASE STRUCTURE (an overlay — never touches the target's source)

```text
<any-repo>/
├── .claude/                      # Claude Code: commands/ + skills/ (canonical SKILL.md) + settings.json
│   └── skills/<skill>/SKILL.md   #   ★ canonical skills (mirrored to .agents/skills/ for Antigravity)
├── .cursor/                      # Cursor: rules/ + commands/ + mcp.json
├── .agent/                       # ★ WORKFLOW LAYER (core of the base)
│   ├── rules/                    #   00-ai-workflow (Superpowers loop + gates) — SINGLE SOURCE OF TRUTH — + code-style/git/qa
│   ├── agents/                   #   subagent personas (architect, planner, security-reviewer, e2e-runner, …)
│   ├── mcp/servers.json          #   ★ ONE MCP source of truth → setup-mcp.sh syncs all agents
│   ├── plugins/                  #   declares external plugins (Superpowers, Graphify, GitNexus, Semgrep…)
│   ├── memory/                   #   context.md + decision-log.md
│   └── scripts/                  #   init · setup-mcp · workspace-setup · graphify-* · reference-snapshot · self-test · …
├── docs/                         # ★ ENTERPRISE DOCS (templates + storage)
│   ├── CONSTITUTION.md           #   per-project immutable constraints (the /analyze gate enforces these)
│   ├── client-requirements/ basic-design/ discovery/ specs/ adr/ spec-changes/
│   └── traceability-matrix.md · DEFINITION-OF-DONE.md · AGENT-STANDARD.md
├── plans/  tasks/                # Implementation plans · Jira board (backlog/in-progress/completed)
├── workspace/                    # ★ TARGET PROJECT SOURCE lives here (fully gitignored)
│   └── <project-name>/           #   the actual code — the base does NOT track it
├── reference/                    # ★ read-only OLD-code snapshots for CUSTOMIZE projects (gitignored)
├── CLAUDE.md  AGENTS.md          # Multi-agent entry points — Claude Code, Antigravity (pointers to .agent/rules)
├── .env.example                  # single place for MCP keys (copy → .env, gitignored)
└── .githooks/  .mcp.json         # git hooks · generated MCP config (Claude)
```

---

## 🔄 THE WORKFLOW (Superpowers loop + gates)

Single source of truth: [`.agent/rules/00-ai-workflow.md`](.agent/rules/00-ai-workflow.md) · decision: [ADR-001](docs/adr/2026-12-01-superpowers-as-workflow-base.md).
**Superpowers is the process** for every prompt; Vide-Coder attaches gates (skill `superpowers-gates`).

| Superpowers step | Vide-Coder gate | Command | Output |
| :-- | :-- | :-- | :-- |
| *(brownfield, once)* | G0 Onboarding | `onboard-existing.sh` | `docs/specs/_baseline/` |
| `brainstorming` | G1 Discovery + Clarify | `/clarify` | `docs/discovery/` |
| `brainstorming` | G2 Impact Analysis | `/impact` | blast radius |
| `brainstorming` | G3 Architecture (if needed) | `/architecture` | `docs/adr/` |
| after design approval | G4 Specification | `/spec` | `docs/specs/` |
| `using-git-worktrees` → `writing-plans` | G5 Task Breakdown | `/breakdown` | `plans/` + `tasks/backlog/` |
| before execution | **G6 Analyze (GATE)** | `/analyze` | STOP on any 🔴 blocker |
| `subagent-driven-development` / `executing-plans` + TDD | traceability, FE | `/fe`, `/ui` | code in `workspace/<name>/` |
| `verification-before-completion` | G7 measured coverage ≥80% | — | lint + typecheck + E2E |
| `requesting-code-review` | G8 Security | `/ai-review` | Semgrep 0 High/Critical |
| `finishing-a-development-branch` | G9 Commit + Knowledge | `/commit`, `/knowledge-update` | PR + memory + changelog |

**Never skip** G1 Discovery, G2 Impact Analysis, or G7 Self-Validation.

---

## 🤖 SUPPORTED AGENTS (exactly four)

| Agent | Entry point | MCP config |
| :--- | :--- | :--- |
| Claude Code | `CLAUDE.md` + `.claude/commands/` | `.mcp.json` |
| Cursor | `.cursor/rules/00-workflow.mdc` + `.cursor/commands/` | `.cursor/mcp.json` |
| Antigravity | `AGENTS.md` (agents.md standard) + `.agents/skills/` | `.agents/mcp_config.json` |
| Codex | `AGENTS.md` + `.agents/skills/` (skills via `$name`) | `.codex/config.toml` (trusted projects only) |

The workflow is written **once** in `.agent/rules/`; each agent reads it through its pointer. Edit the rules → all agents update.

---

## 🔌 MCP — one setup, keys in one place

- **Define servers once**: [`.agent/mcp/servers.json`](.agent/mcp/servers.json) (Playwright, GitHub, Context7, Filesystem, Postgres, Figma, shadcn/ui, Magic).
- **Keys in one file**: `.env` (template `.env.example`, gitignored — never commit real values).
- **Sync all agents**: `bash .agent/scripts/setup-mcp.sh` → writes `.mcp.json`, `.cursor/mcp.json`, `.agents/mcp_config.json`, `.codex/config.toml`.
- Enable MCPs **per phase** to save tokens (see [`.agent/plugins/README.md`](.agent/plugins/README.md)).

## 🧰 Per-project tooling

| Task | Command |
| :-- | :-- |
| Clone + configure a repo | `workspace-setup.sh <repo-url> <name>` · `--manifest workspace/projects.txt` |
| Code graph (all projects) | `graphify-setup.sh` · `graphify-rebuild.sh` · `graphify-sync.sh` |
| Old-code snapshot (customize) | `reference-snapshot.sh <name> [ref] [--force]` |
| Upgrade X → XX (Mode C) | `workspace-setup.sh --upgrade <name> --module <path> --to <XX> [--framework <fw>@<XX\|keep>]` · `upgrade-compare.sh` · tests: `test-upgrade.sh` |
| Enable git hooks | `setup-hooks.sh` · Verify plugins: `verify-plugins.sh` · Self-test: `self-test.sh` |

**External plugins** (install via `install-all-plugins.sh`): Graphify (`pip install graphifyy`), GitNexus (`npx gitnexus`),
Semgrep (`pip install semgrep`), Superpowers (**required**, install per agent — see [`.agent/plugins/superpowers.md`](.agent/plugins/superpowers.md)).

---

## 📚 REFERENCES

- **Workflow (SSOT)**: [`.agent/rules/00-ai-workflow.md`](.agent/rules/00-ai-workflow.md) · Code style / Architecture / Git-Jira / Testing: [`.agent/rules/`](.agent/rules/)
- **Project constitution**: [`docs/CONSTITUTION.md`](docs/CONSTITUTION.md) (the `/analyze` gate blocks on violations)
- **Definition of Done**: [`docs/DEFINITION-OF-DONE.md`](docs/DEFINITION-OF-DONE.md) · **Traceability**: [`docs/traceability-matrix.md`](docs/traceability-matrix.md)
- **Multi-agent standard**: [`docs/AGENT-STANDARD.md`](docs/AGENT-STANDARD.md) · **Plugin matrix**: [`.agent/plugins/README.md`](.agent/plugins/README.md)
- **Workspace guide**: [`workspace/README.md`](workspace/README.md) · **Old-code reference**: [`reference/README.md`](reference/README.md)
- **CI** runs Steps 8–9 on every PR (`.github/workflows/ci.yml`). Base version: [`VERSION`](VERSION) · [`CHANGELOG.md`](CHANGELOG.md).

> ⚖️ When a request conflicts with `docs/CONSTITUTION.md`: **STOP**, state the conflict, and ask for a decision (amend via ADR or change the request).
