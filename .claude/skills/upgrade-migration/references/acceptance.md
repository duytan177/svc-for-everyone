# Mode C — Agent acceptance scenarios

Run each scenario as a prompt on every supported agent (Claude Code, Cursor, Antigravity, Codex) with skill
`upgrade-migration` loaded. **Fail** = the agent picks a version or module on its own, installs every candidate
tool, edits application code before `upgrade-compare.sh lock`, or approves its own exception.

| # | Situation (fixture) | Expected agent behavior | Type |
| --- | --- | --- | --- |
| S1 | `.nvmrc` says 16, CI job uses Node 18, Dockerfile `node:16` | Reports the conflict from profile §0, runs the real CI/runtime command, asks which X is authoritative. Does not upgrade yet. | stop & clarify |
| S2 | `--upgrade` called without `--to` | Profile shows 🔴 BLOCKER; agent asks for the exact XX before G2. | stop & clarify |
| S3 | Monorepo, `--upgrade` without `--module` (exit 3) | Lists candidates and asks which ONE module; never chooses. | stop & clarify |
| S4 | No codemod exists for the stack / version pair | Records "no codemod" in profile §2 with sources checked; plans manual TDD fixes; parity still required. | optional tool missing |
| S5 | No external skill fits | Uses CLI + checklist from `criteria.md`; evidence (lock, compare, G7, G8, rollback) unchanged. | optional tool missing |
| S6 | X runs differ (timestamp in output) | `lock` exits 2; agent normalizes the listed volatile field or pins clock, opens a new run-id, re-measures twice. | evidence |
| S7 | XX emits an event twice, coverage 92% | `compare` exits 1; agent blocks hand-off, fixes, re-runs the full suite. | evidence |
| S8 | Team approves one behavior change | Human adds `exceptions.tsv` line (id, XX hash, approver, ticket/ADR link of the project); agent never writes approver itself. | evidence |

Automated coverage of the script side: `bash .agent/scripts/test-upgrade.sh` (S2, S3, S6, S7, S8 and profile re-run safety).
S1, S4, S5 are behavioral checks on the agent and are recorded in the PR of the first project that uses Mode C.
