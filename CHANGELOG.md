# Changelog

All notable changes to the **Vide-Coder base** are recorded here.
Follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

> This is the version of the **workflow BASE**, not of the target project in `workspace/`.

## [Unreleased]

### Added — Mode C: language/runtime upgrade X → XX
- `workspace-setup.sh --upgrade <name> [--module <path>] [--to <XX>]` delegates to new `upgrade-setup.sh`: finds module candidates (vendored dirs pruned), asks (exit 3) when ambiguous, collects X clues (version files, manifests, Dockerfile, CI) and scaffolds `docs/specs/<name>/upgrades/<module-id>/PROFILE.md` — never overwritten on re-run; `SETUP.md` lists profiles.
- `upgrade-compare.sh record|lock|compare` — language-agnostic behavior parity: locks a stable X baseline (run1 = run2), verifies the lock, compares XX per case, honors only human-approved exceptions; exit 0 parity / 1 regression / 2 invalid evidence; `report.md` holds hashes only.
- Skill `upgrade-migration` (+ `references/tool-hints.tsv` candidate codemods per stack) and agent scenarios `references/acceptance.md`; Mode C entry in rule 00, `superpowers-gates`, README, AGENTS.md.
- `test-upgrade.sh` (setup + parity) wired into `self-test.sh`.

### Added — Mode C: language + framework upgrades
- `--framework <name>@<XX|keep>` (repeatable) next to `--to` (now explicitly the language/runtime target); malformed spec → exit 2.
- Profile §0 records framework X clues (Laravel, Symfony, Angular, Next, Nuxt, NestJS, React, Vue, Django, Flask, FastAPI, Spring Boot, Rails); a detected framework with no decision is flagged 🟡 DECISION.
- `tool-hints.tsv` keyed by framework too (rector-laravel, rector-symfony, OpenRewrite Spring Boot 3, django-upgrade, `rails app:update`, react-codemod, …); Angular/Next codemods no longer shown for every Node project.
- Template §1 "Ngôn ngữ ↔ framework" (mutual support, order, internal intermediate majors with a parity checkpoint each); skill `upgrade-migration` §0b.

### Removed
- The base's own process artifacts (ADR-001…003, REQ-003 discovery, PLAN-003, UPGRADE-003/004 backlog, their traceability rows and decision-log entries). `docs/`, `plans/`, `tasks/` now hold only templates, so a new project starts with empty matrices and no ID collisions. Mode C rules moved from `docs/specs/SPEC-003.md` to `.claude/skills/upgrade-migration/references/criteria.md` (+ `acceptance.md`).

### Fixed
- A `workspace/<name>` without its own `.git` inherited the base repo: `workspace-setup.sh` marked it `customize`, `reference-snapshot.sh` wrote an empty snapshot with the base origin/commit, and `upgrade-setup.sh` recorded the base SHA as X. All three now require the project to be the top of its own repo.

### Changed — Superpowers as the workflow base
- **Every task now follows the Superpowers loop** (brainstorming → worktrees → writing-plans → subagent-driven-development/executing-plans + TDD → verification → code review → finishing). `.agent/rules/00-ai-workflow.md` is rewritten from an 11-step process into a gate table (G0–G9) attached to Superpowers steps.
- New `superpowers-gates` skill; SessionStart hook detects whether Superpowers is installed and warns if not; `.claude/settings.json` enables `superpowers@claude-plugins-official`.
- Coverage-per-stack commands moved into rule 04 §1b (gate G7); gate commands (`/clarify`, `/impact`, `/architecture`, `/spec`, `/breakdown`, `/analyze`, `/ai-review`, `/knowledge-update`) re-labelled as gates.

### Added — Codex support
- Codex is the fourth supported agent: reads `AGENTS.md` + `.agents/skills/` (gates invoked as `$skill`); `setup-mcp.sh` now generates `.codex/config.toml` (secrets forwarded via `env_vars`, never written); `self-test.sh` checks it stays in sync; Superpowers install steps for Codex documented.

### Removed
- Wrapper skills duplicating Superpowers: `discovery-brainstorm`, `plan-implementation`, `git-worktree-flow`, `tdd-workflow`, `code-review`, `skill-creator`.
- Commands `/discovery`, `/plan`, `/implement`, `/validate` (Claude + Cursor) — replaced by Superpowers `brainstorming`, `writing-plans`, `executing-plans`, `verification-before-completion`.

### Added
- **One MCP setup, keys in one place**: canonical `.agent/mcp/servers.json` + secrets in `.env`; `setup-mcp.sh` generates `.mcp.json` (Claude Code), `.cursor/mcp.json` (Cursor), `.agents/mcp_config.json` (Antigravity).
- `workspace-setup.sh` — clone related repos into `workspace/`, auto-detect stack, and configure recommended MCP/skills per repo (writes `docs/specs/<name>/SETUP.md` + `.mcp.suggested.json`).
- Graphify code-graph scripts for all workspace projects: `graphify-setup.sh` (index), `graphify-rebuild.sh`, `graphify-sync.sh`.
- `reference/` folder + `reference-snapshot.sh` — read-only OLD-code snapshots for **customize/brownfield** projects (trace before changing); auto-created by `workspace-setup.sh` for existing-git projects.

### Changed
- **Scoped supported agents to exactly three: Claude Code · Cursor · Antigravity.** Entire base translated to English.
- Fixed broken links in docs (absolute `file:///` paths and malformed `file:` prefixes); `setup-hooks.sh` no longer marks `README.md` executable.

### Removed
- Dropped support/config for **Windsurf, GitHub Copilot, Gemini, Codex**: deleted `.windsurf/`, `GEMINI.md`, `.github/copilot-instructions.md`, and the redundant `mcp-config.json.template`.

### Added (earlier)
- **Multi-agent standardization per the Agent Skills open standard** (`docs/AGENT-STANDARD.md`): 15 skills moved to `.claude/skills/*/SKILL.md` (standard frontmatter), synced to `.agents/skills/` for Antigravity via `sync-skills.sh`; AGENTS.md declares the discovery location. Supports Claude/Cursor/Antigravity from a single skill source.
- `ui-ux-promax` skill (SKILL.md standard) infused with the anti-"AI-slop" philosophy of frontend-design (Anthropic) + MCP Magic (21st.dev).
- `fe-ui-craft` skill + `/fe` command (build beautiful/aesthetic FE, design-to-code) + MCP Figma & shadcn/ui (`.agent/plugins/figma.md`).
- `semantic-commit-render` skill + `/commit` command (render commits per Conventional/SemVer, tied to task/spec).
- `/analyze` gate — cross-consistency review of REQ↔SPEC↔ADR↔PLAN↔TASK before Implementation (learned from spec-kit).
- `/clarify` step — clarify ambiguous requirements between Discovery and Spec (learned from spec-kit).
- `docs/CONSTITUTION.md` — per-project immutable constitution (learned from spec-kit).
- Per-project template overrides mechanism (`.agent/templates/`).
- Repo hygiene files: LICENSE, CONTRIBUTING, .editorconfig, .gitattributes, ISSUE_TEMPLATE, bootstrap `init.sh`.

- **SessionStart hook** (`.claude/settings.json` + `session-start.sh`) loads the workflow from the first message; `skill-creator` skill; `validate-skills.sh` + a CI job to validate SKILL.md.

### Changed
- **Consolidated skills into a single canonical layer** `.claude/skills/*/SKILL.md` (self-contained, 16/16 valid); REMOVED `.agent/skills/core/` (flat) + `.agent/contexts/` (orphaned); gitignore the `.agents/` mirror; migrated all references.
- The base moved to a **pure overlay**: removed `src/` at the root, the project source lives in `workspace/` (gitignored).
- Flexible workflow entry point (greenfield/brownfield) + role split between Superpowers (engine) and Vide-Coder (enterprise).

## [0.1.0] - 2026-07-23
### Added
- The 11-step workflow framework, rules, skills, agents, plugin matrix, multi-agent entry points, CI, git hooks.
