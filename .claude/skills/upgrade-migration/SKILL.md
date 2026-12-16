---
name: upgrade-migration
description: >
  Mode C — upgrade ONE module of a workspace project from language/runtime/framework version X straight to XX
  (e.g. PHP 7.4→8.4, Java 8→21, Python 3.8→3.12, Node 16→22, .NET Framework→.NET 8). Lock X behavior first,
  convert with external codemods + AI fixes, then prove parity on XX. Use WHEN the user says "upgrade", "migrate
  version", "nâng version", "nâng cấp ngôn ngữ", "X → XX", or a docs/specs/<name>/upgrades/*/PROFILE.md exists.
license: MIT
metadata: { author: vide-coder, version: "1.1", criteria: "references/criteria.md" }
---

# Upgrade Migration (Mode C)

Mode C is **not a separate loop**: it runs inside the Superpowers loop and the normal gates (`superpowers-gates`).
It adds one rule — **no application code changes until the X baseline is locked** — and one artifact per module:
`docs/specs/<project>/upgrades/<module-id>/PROFILE.md`. Full criteria: `references/criteria.md`; agent scenarios: `references/acceptance.md`.

## 0 · Setup (once per module)

```bash
bash .agent/scripts/workspace-setup.sh --upgrade <project> --module <path> --to <XX> [--framework <name>@<XX|keep>]...
# e.g. --to 8.3 --framework laravel@11      ·  --to 21 --framework spring-boot@3.3
```
- `--to` is the **language/runtime** target. Each framework gets its own `--framework` (`keep` = stays at X).
- Exit **3** = several (or no) module candidates → **ask the team which one**; never pick yourself.
- Profile §0 holds **hints** (manifests, version files, Dockerfile, CI, detected framework versions, candidate
  tools from `references/tool-hints.tsv` keyed by stack **and** framework). Re-running never overwrites the
  profile — edit it, don't regenerate it.
- XX missing ⇒ 🔴 BLOCKER ⇒ ask. Framework detected without `--framework` ⇒ 🟡 DECISION (keep or upgrade) ⇒ ask
  before G2. Unknown stack ⇒ fill language/build/test commands manually.
- A project copied into `workspace/` without its own `.git` has **no SHA** — record the source snapshot by hand;
  never use the base repo's commit.

## 0b · Language + framework together

- Fill profile §1 "Ngôn ngữ ↔ framework": both directions of support (framework XX on language XX, and kept
  framework on language XX) with official sources (framework upgrade guide, its minimum-language table).
- Decide the order from those tables — usually: language to a version the **current** framework still supports →
  framework one major at a time → language to final XX. Write it down; do not improvise mid-way.
- Every intermediate major is internal only (never released) but gets a **parity checkpoint** against the same
  locked X baseline: `record` into `target/run.tsv` → `compare` → keep `report.md` as `report-step-<n>.md`.
  A checkpoint that is not 0 stops the next step.

## 1 · Steps → gates

| Step | Gate | Do | Stop if |
| :-- | :-- | :-- | :-- |
| Verify X / XX | G0–G1 | Run the real runtime (CI job, container, `<tool> --version`) and record exact X. Resolve conflicts between manifest, CI and prod. Confirm exact XX. | X conflicting/unknown, XX not exact |
| Breaking changes + deps | G2–G4 | Read **official** release/migration notes for every version in X→XX (context7 MCP, links in hints). Fill the dependency matrix: keep/upgrade/replace/drop + source. `impact-analysis` for callers, jobs, data, consumers. ADR if a dependency is replaced or a transition rule needs a constitution exception. | a blocking dependency has no option; no way to build X or roll back |
| Pick tools | G4 | For each role in profile §2 choose a tool/skill, **pin its version**, record source URL, permissions, data leaving the machine, and an install-check command. Prefer what CI already uses. No codemod? → TDD by hand. No skill? → CLI + checklist. Optional tools may be missing; **evidence may not**. | — |
| Plan | G5–G6 | One task per module; cases list + normalization rules + compare command in the plan. `analyze-consistency`. | any 🔴 |
| **Lock X** | before code | Write characterization tests in a separate suite on X. Harness writes **one normalized output file per case** (name = case id) incl. side effects (DB diff, files, events, outbound calls). Fix clock/TZ/locale/seed, reset DB, mock externals. Run X twice from the same clean SHA, then `upgrade-compare.sh record` ×2 + `lock`. | lock fails (unstable/missing/duplicate case) |
| Convert | execute | Worktree from the measured SHA. Run codemods in preview/dry-run first, review diff, then apply. Bump runtime, deps, lockfile, CI, Docker image. Remaining failures: Superpowers `systematic-debugging` + `test-driven-development`, one failing test per fix. Tools may step through intermediate majors **internally**; release only XX. | — |
| Prove parity | G7 | Same cases/fixtures/rules on XX → `record` → `compare`. Then coverage ≥80% on XX (rule 04 §1b), build, unit, integration, lint, typecheck, E2E. | compare exit ≠ 0, any check red |
| Review + rollback | G8–G9 | Semgrep 0 High/Critical, review, **rehearse rollback** (X artifact + data) on a test env. Attach `report.md` + profile to the PR. After cut-over pin XX in project config. | rollback not proven |

## 2 · Parity tool (`.agent/scripts/upgrade-compare.sh`)

```bash
E=.agent/cache/upgrades/<project>/<module-id>/<run-id>     # raw evidence: gitignored
# cases.txt = required ids. Harness output dirs: one file per case id.
bash .agent/scripts/upgrade-compare.sh record "$E/raw/x1" "$E/baseline/run1.tsv"
bash .agent/scripts/upgrade-compare.sh record "$E/raw/x2" "$E/baseline/run2.tsv"
bash .agent/scripts/upgrade-compare.sh lock    "$E"          # refuses unstable X; never overwrites
bash .agent/scripts/upgrade-compare.sh record "$E/raw/xx" "$E/target/run.tsv"
bash .agent/scripts/upgrade-compare.sh compare "$E"          # 0 parity · 1 regression · 2 invalid
```
- Approved behavior change = one line in `$E/exceptions.tsv`: `id<TAB>expected-XX-sha256<TAB>approver<TAB>reason/link`.
  **You never approve an exception yourself**; a human approver + ADR/ticket link is required.
- Changed cases, fixtures, SHA or normalization ⇒ new `<run-id>` and a new X lock. Never edit a locked baseline to go green.
- `report.md` holds hashes only; copy its summary (not raw outputs) into profile §4.

## 3 · Never
- Guess X or XX, or pick the module for the team.
- Install every candidate tool "just in case" — only what profile §2 pins.
- Run commands copied verbatim from Markdown without checking cwd/env.
- Count coverage as parity: 98/100 matched + 92% coverage with one duplicate event is still **blocked**.
