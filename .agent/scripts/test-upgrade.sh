#!/usr/bin/env bash
# ==============================================================================
# TEST — Mode C (language upgrade X → XX) scripts. Runs in throw-away temp dirs;
# never touches the real workspace/ or docs/.  @SpecRef SPEC-003 · PLAN-003 C1/C3
#
#   bash .agent/scripts/test-upgrade.sh            # all
#   bash .agent/scripts/test-upgrade.sh setup      # C1 — module selection + profile scaffold
#   bash .agent/scripts/test-upgrade.sh framework  # C1b — own-repo detection + language/framework pair
#   bash .agent/scripts/test-upgrade.sh parity     # C3 — baseline lock + X/XX comparison
# ==============================================================================
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ✅ %s\n' "$*"; }
bad() { FAIL=$((FAIL+1)); printf '  ❌ %s\n' "$*"; }
sect(){ printf '\n▶ %s\n' "$*"; }
expect_code() { # expected actual label
  if [ "$1" = "$2" ]; then ok "$3 (exit $2)"; else bad "$3 — expected exit $1, got $2"; fi
}
sum() { sha256sum "$1" 2>/dev/null | cut -d' ' -f1 || shasum -a 256 "$1" | cut -d' ' -f1; }

TMPS=()
cleanup() { for t in "${TMPS[@]:-}"; do [ -n "$t" ] && rm -rf "$t"; done; }
trap cleanup EXIT
mktmp() { local t; t="$(mktemp -d)"; TMPS+=("$t"); printf '%s' "$t"; }

# ------------------------------------------------------------------ setup ----
# Build a fake base root (a git repo) holding copies of the scripts under test.
make_base() {
  local b; b="$(mktmp)"
  mkdir -p "$b/.agent/scripts" "$b/docs/specs" "$b/workspace" \
           "$b/.claude/skills/upgrade-migration/references"
  cp "$SRC_ROOT/.agent/scripts/workspace-setup.sh" "$b/.agent/scripts/"
  for f in upgrade-setup.sh upgrade-compare.sh reference-snapshot.sh; do
    [ -f "$SRC_ROOT/.agent/scripts/$f" ] && cp "$SRC_ROOT/.agent/scripts/$f" "$b/.agent/scripts/"
  done
  cp "$SRC_ROOT/docs/specs/upgrade-profile-template.md" "$b/docs/specs/"
  [ -f "$SRC_ROOT/.claude/skills/upgrade-migration/references/tool-hints.tsv" ] && \
    cp "$SRC_ROOT/.claude/skills/upgrade-migration/references/tool-hints.tsv" \
       "$b/.claude/skills/upgrade-migration/references/"
  echo "0.0.0-test" > "$b/VERSION"
  git -C "$b" init -q
  printf '%s' "$b"
}
ws() { (cd "$1" && shift && bash .agent/scripts/workspace-setup.sh "$@") >"$LOG" 2>&1; echo $?; }

test_setup() {
  sect "C1 · setup — module selection & upgrade profile"
  local B; B="$(make_base)"; LOG="$B/.log"

  # single-module node repo (no git history → greenfield mode, no snapshot needed)
  mkdir -p "$B/workspace/app"
  echo '{"name":"app","engines":{"node":">=16"}}' > "$B/workspace/app/package.json"
  echo "16" > "$B/workspace/app/.nvmrc"
  # monorepo: python api + node web
  mkdir -p "$B/workspace/mono/services/api" "$B/workspace/mono/web"
  printf '[project]\nname="api"\nrequires-python=">=3.8"\n' > "$B/workspace/mono/services/api/pyproject.toml"
  echo "3.8.18" > "$B/workspace/mono/services/api/.python-version"
  echo '{"name":"web"}' > "$B/workspace/mono/web/package.json"
  mkdir -p "$B/workspace/mono/web/node_modules/x" && echo '{}' > "$B/workspace/mono/web/node_modules/x/package.json"
  # unknown stack
  mkdir -p "$B/workspace/legacy" && echo "IDENTIFICATION DIVISION." > "$B/workspace/legacy/MAIN.cob"

  # default setup must not create any upgrade profile
  expect_code 0 "$(ws "$B" --detect-only)" "default --detect-only still works"
  if find "$B/docs/specs" -path '*/upgrades/*' -type f | grep -q .; then bad "default setup created an upgrade profile"
  else ok "default setup creates no upgrade profile"; fi
  grep -q 'Mode C' "$B/docs/specs/app/SETUP.md" && ok "SETUP.md points to Mode C" || bad "SETUP.md lacks Mode C hint"

  # single module → auto-selected root, hints from .nvmrc + engines
  expect_code 0 "$(ws "$B" --upgrade app --to 22)" "--upgrade app --to 22"
  local P="$B/docs/specs/app/upgrades/root/PROFILE.md"
  [ -f "$P" ] && ok "profile created at upgrades/root/PROFILE.md" || bad "missing $P"
  grep -q 'node' "$P" 2>/dev/null && ok "profile records detected stack" || bad "stack not in profile"
  grep -q '\.nvmrc.*16' "$P" 2>/dev/null && ok "profile records X hint from .nvmrc" || bad ".nvmrc hint missing"
  grep -q 'engines' "$P" 2>/dev/null && ok "profile records X hint from engines" || bad "engines hint missing"
  grep -q '22' "$P" 2>/dev/null && ok "profile records target XX" || bad "XX missing"
  grep -q '## 1 ·' "$P" 2>/dev/null && ok "profile contains the shared template body" || bad "template body missing"
  grep -qi 'npm-check-updates\|ng update\|codemod' "$P" 2>/dev/null && ok "profile lists candidate tools for the stack" || bad "no tool hints"
  [ -d "$B/.agent/cache/upgrades/app/root" ] && ok "raw-evidence dir created under .agent/cache" || bad "evidence dir missing"
  grep -q 'upgrades/root/PROFILE.md' "$B/docs/specs/app/SETUP.md" && ok "SETUP.md lists the profile" || bad "SETUP.md does not list profile"

  # re-run keeps human edits byte-for-byte
  echo "- team note: verified X=16.20.2 in CI" >> "$P"
  local before; before="$(sum "$P")"
  expect_code 0 "$(ws "$B" --upgrade app --to 24)" "re-run --upgrade app"
  [ "$(sum "$P")" = "$before" ] && ok "re-run keeps profile checksum" || bad "re-run modified the profile"
  ws "$B" --detect-only >/dev/null
  [ "$(sum "$P")" = "$before" ] && ok "--detect-only keeps profile checksum" || bad "--detect-only modified the profile"
  grep -q 'upgrades/root/PROFILE.md' "$B/docs/specs/app/SETUP.md" && ok "SETUP.md still lists profile after re-scan" || bad "profile dropped from SETUP.md"

  # monorepo without --module → ambiguous, stop and list candidates, create nothing
  expect_code 3 "$(ws "$B" --upgrade mono --to 3.12)" "monorepo without --module asks to choose"
  grep -q 'services/api' "$LOG" && grep -q 'web' "$LOG" && ok "candidates listed" || bad "candidates not listed"
  grep -q 'node_modules' "$LOG" && bad "node_modules leaked into candidates" || ok "vendored dirs ignored"
  [ -d "$B/docs/specs/mono/upgrades" ] && bad "profile created despite ambiguity" || ok "no profile on ambiguity"

  # pick a module
  expect_code 0 "$(ws "$B" --upgrade mono --module services/api --to 3.12)" "--module services/api"
  local PA="$B/docs/specs/mono/upgrades/services-api/PROFILE.md"
  [ -f "$PA" ] && ok "module profile at upgrades/services-api/" || bad "missing $PA"
  grep -q 'python' "$PA" 2>/dev/null && grep -q '3.8.18' "$PA" 2>/dev/null && ok "python X hints recorded" || bad "python hints missing"
  [ -d "$B/docs/specs/mono/upgrades/web" ] && bad "unselected module got a profile" || ok "only selected module gets a profile"

  # bad module path
  expect_code 2 "$(ws "$B" --upgrade mono --module ../../etc --to 1)" "path escaping the project is rejected"
  expect_code 2 "$(ws "$B" --upgrade mono --module nope --to 1)" "missing module dir is rejected"

  # unknown stack → manual entry, still allowed with explicit module
  expect_code 3 "$(ws "$B" --upgrade legacy --to 6)" "unknown stack without --module asks to choose"
  expect_code 0 "$(ws "$B" --upgrade legacy --module . --to 6)" "unknown stack with --module ."
  grep -qi 'manual' "$B/docs/specs/legacy/upgrades/root/PROFILE.md" 2>/dev/null && ok "unknown stack flagged for manual entry" || bad "unknown stack not flagged"

  # missing target → profile marks XX as blocker
  rm -rf "$B/docs/specs/app/upgrades"
  expect_code 0 "$(ws "$B" --upgrade app)" "--upgrade without --to"
  grep -q 'BLOCKER' "$B/docs/specs/app/upgrades/root/PROFILE.md" 2>/dev/null && ok "missing XX marked as BLOCKER" || bad "missing XX not flagged"

  # unknown project
  expect_code 2 "$(ws "$B" --upgrade ghost --to 1)" "unknown project rejected"
}

# -------------------------------------------------------- repo + framework ---
test_framework() {
  sect "C1b · own-repo detection & language + framework upgrade"
  local B; B="$(make_base)"; LOG="$B/.log"
  # base WITH history: a project lacking its own .git must not inherit the base repo
  git -C "$B" -c user.email=t@t -c user.name=t commit -q --allow-empty -m base
  local BASE_SHA; BASE_SHA="$(git -C "$B" rev-parse --short HEAD)"

  # PHP + Laravel, copied in (no .git) — laravel-mix makes it look like node too
  mkdir -p "$B/workspace/lara"
  echo '{"require":{"php":"^7.4","laravel/framework":"^8.75"}}' > "$B/workspace/lara/composer.json"
  echo '{"devDependencies":{"laravel-mix":"^6.0"}}' > "$B/workspace/lara/package.json"
  expect_code 0 "$(ws "$B" --upgrade lara --to 8.3 --framework laravel@11)" "--upgrade lara --to 8.3 --framework laravel@11"
  local P="$B/docs/specs/lara/upgrades/root/PROFILE.md"
  grep -q 'not a git repo' "$P" 2>/dev/null && ok "non-git project: SHA marked for manual entry" || bad "non-git project SHA not flagged"
  grep -q "\`$BASE_SHA\`" "$P" 2>/dev/null && bad "profile recorded the BASE repo SHA" || ok "base repo SHA not inherited"
  grep -q 'mode=new' "$LOG" && ok "non-git project is not treated as customize" || bad "non-git project treated as customize"
  [ -e "$B/reference/lara" ] && bad "reference snapshot taken from the base repo" || ok "no snapshot for a project without its own repo"
  expect_code 1 "$( (cd "$B" && bash .agent/scripts/reference-snapshot.sh lara) >"$LOG" 2>&1; echo $?)" "reference-snapshot refuses a project without its own repo"

  grep -q 'laravel/framework.*8\.75' "$P" 2>/dev/null && ok "framework X clue recorded" || bad "framework X clue missing"
  grep -qi 'language/runtime.*8\.3' "$P" 2>/dev/null && ok "--to labelled as language/runtime target" || bad "--to not labelled"
  grep -q 'laravel.*→.*11' "$P" 2>/dev/null && ok "framework target recorded" || bad "framework target missing"
  grep -qi 'rector-laravel' "$P" 2>/dev/null && ok "framework-specific tools hinted" || bad "no framework tool hints"
  grep -q 'ng update\|@next/codemod' "$P" 2>/dev/null && bad "unrelated framework codemods hinted" || ok "no unrelated framework codemods"
  grep -q 'Ngôn ngữ ↔ framework' "$P" 2>/dev/null \
    && ok "profile has a language ↔ framework compatibility section" || bad "compatibility section missing"

  # Spring Boot detected but no --framework → decision required, not silently kept
  mkdir -p "$B/workspace/boot"
  printf '<project><parent><artifactId>spring-boot-starter-parent</artifactId>\n<version>2.7.18</version></parent>\n<properties><java.version>11</java.version></properties></project>\n' \
    > "$B/workspace/boot/pom.xml"
  expect_code 0 "$(ws "$B" --upgrade boot --to 21)" "--upgrade boot --to 21 (framework not specified)"
  local PB="$B/docs/specs/boot/upgrades/root/PROFILE.md"
  grep -q 'spring-boot.*2\.7\.18' "$PB" 2>/dev/null && ok "Spring Boot X clue recorded" || bad "Spring Boot clue missing"
  grep -q 'DECISION' "$PB" 2>/dev/null && ok "undecided framework flagged as DECISION" || bad "undecided framework not flagged"
  grep -qi 'UpgradeSpringBoot' "$PB" 2>/dev/null && ok "Spring Boot tools hinted" || bad "Spring Boot tools missing"

  # explicit keep
  rm -rf "$B/docs/specs/boot/upgrades"
  expect_code 0 "$(ws "$B" --upgrade boot --to 21 --framework spring-boot@keep)" "--framework spring-boot@keep"
  grep -q 'DECISION' "$B/docs/specs/boot/upgrades/root/PROFILE.md" 2>/dev/null && bad "kept framework still flagged" || ok "kept framework not flagged"
  grep -qi 'spring-boot.*keep' "$B/docs/specs/boot/upgrades/root/PROFILE.md" 2>/dev/null && ok "keep decision recorded" || bad "keep not recorded"

  # malformed framework spec is rejected before anything is written
  expect_code 2 "$(ws "$B" --upgrade boot --to 21 --framework 'spring boot')" "malformed --framework rejected"

  # project with its own repo → its own SHA
  mkdir -p "$B/workspace/own" && echo '{"name":"own"}' > "$B/workspace/own/package.json"
  git -C "$B/workspace/own" init -q && git -C "$B/workspace/own" add -A \
    && git -C "$B/workspace/own" -c user.email=t@t -c user.name=t commit -q -m init
  expect_code 0 "$(ws "$B" --upgrade own --to 22)" "--upgrade own (own git repo)"
  grep -q "\`$(git -C "$B/workspace/own" rev-parse --short HEAD)\`" "$B/docs/specs/own/upgrades/root/PROFILE.md" 2>/dev/null \
    && ok "own repo SHA recorded" || bad "own repo SHA missing"
}

# ----------------------------------------------------------------- parity ----
CMP="$SRC_ROOT/.agent/scripts/upgrade-compare.sh"
cmpc() { bash "$CMP" "$@" >"$LOG" 2>&1; echo $?; }

# evidence dir with cases c1..c3; outputs written as per-case files then recorded
make_evidence() {
  local e; e="$(mktmp)"
  mkdir -p "$e/raw/x1" "$e/raw/x2" "$e/raw/xx" "$e/baseline" "$e/target"
  printf 'c1\nc2\nc3\n' > "$e/cases.txt"
  for r in x1 x2 xx; do
    echo '{"status":200,"body":"ok"}'       > "$e/raw/$r/c1"
    echo '{"status":201,"events":["paid"]}' > "$e/raw/$r/c2"
    echo '{"status":404}'                   > "$e/raw/$r/c3"
  done
  printf '%s' "$e"
}
rec() { # evidence run-dir out
  bash "$CMP" record "$1/raw/$2" "$1/$3" >/dev/null 2>&1
}
standard() { # evidence → recorded + locked, target recorded
  rec "$1" x1 baseline/run1.tsv; rec "$1" x2 baseline/run2.tsv; rec "$1" xx target/run.tsv
}

test_parity() {
  sect "C3 · parity — lock baseline X, compare XX"
  [ -f "$CMP" ] || { bad "upgrade-compare.sh not found"; return; }
  local E h
  LOG="$(mktmp)/log"

  E="$(make_evidence)"; standard "$E"
  [ -s "$E/baseline/run1.tsv" ] && ok "record writes id<TAB>sha256 lines" || bad "record produced nothing"
  grep -qE '^c1	[0-9a-f]{64}$' "$E/baseline/run1.tsv" && ok "record format id<TAB>sha256" || bad "bad record format"
  expect_code 0 "$(cmpc lock "$E")" "lock stable baseline"
  expect_code 2 "$(cmpc lock "$E")" "lock refuses to overwrite an existing lock"
  expect_code 0 "$(cmpc compare "$E")" "identical XX → pass"
  [ -f "$E/report.md" ] && grep -q '3/3' "$E/report.md" && ok "report.md shows 3/3 matched" || bad "report missing/incorrect"

  E="$(make_evidence)"; rec "$E" x1 baseline/run1.tsv
  echo '{"status":200,"body":"ok","ts":1}' > "$E/raw/x2/c1"; rec "$E" x2 baseline/run2.tsv
  expect_code 2 "$(cmpc lock "$E")" "unstable X (run1≠run2) cannot be locked"
  rec "$E" xx target/run.tsv
  expect_code 2 "$(cmpc compare "$E")" "compare without a lock is invalid"

  E="$(make_evidence)"; standard "$E"; bash "$CMP" lock "$E" >/dev/null 2>&1
  sed -i.bak '/^c3/d' "$E/target/run.tsv"
  expect_code 2 "$(cmpc compare "$E")" "missing ID in XX is invalid"

  E="$(make_evidence)"; standard "$E"; bash "$CMP" lock "$E" >/dev/null 2>&1
  head -1 "$E/target/run.tsv" >> "$E/target/run.tsv"
  expect_code 2 "$(cmpc compare "$E")" "duplicate ID in XX is invalid"

  E="$(make_evidence)"; standard "$E"; bash "$CMP" lock "$E" >/dev/null 2>&1
  printf 'c4\t%064d\n' 0 >> "$E/target/run.tsv"
  expect_code 2 "$(cmpc compare "$E")" "extra ID in XX is invalid"

  E="$(make_evidence)"; standard "$E"; bash "$CMP" lock "$E" >/dev/null 2>&1
  sed -i.bak 's/^c2\t.*/c2\tSKIPPED/' "$E/target/run.tsv"
  expect_code 2 "$(cmpc compare "$E")" "skipped/timeout case is invalid"

  E="$(make_evidence)"; standard "$E"; bash "$CMP" lock "$E" >/dev/null 2>&1
  printf 'c1\t%064d\n' 1 > "$E/baseline/run1.tmp"; sed -n '2,$p' "$E/baseline/run1.tsv" >> "$E/baseline/run1.tmp"
  mv "$E/baseline/run1.tmp" "$E/baseline/run1.tsv"
  expect_code 2 "$(cmpc compare "$E")" "tampered baseline is invalid"

  # duplicate event emitted on XX → regression
  E="$(make_evidence)"; echo '{"status":201,"events":["paid","paid"]}' > "$E/raw/xx/c2"
  standard "$E"; bash "$CMP" lock "$E" >/dev/null 2>&1
  expect_code 1 "$(cmpc compare "$E")" "duplicate event on XX → regression"
  grep -q 'c2' "$E/report.md" && ok "report names the regressed case" || bad "regressed ID not reported"
  grep -q 'paid' "$E/report.md" && bad "report leaks raw output" || ok "report contains hashes only"

  # approved exception for exactly that case and value → pass
  h="$(awk -F'\t' '$1=="c2"{print $2}' "$E/target/run.tsv")"
  printf 'c2\t%s\tlead@example\tADR-123 event now idempotent-key based\n' "$h" > "$E/exceptions.tsv"
  expect_code 0 "$(cmpc compare "$E")" "approved exception with matching XX hash → pass"
  grep -qi 'exception' "$E/report.md" && ok "report separates approved exceptions" || bad "exceptions not reported"

  # exception exists but another case also changed → regression
  echo '{"status":500}' > "$E/raw/xx/c3"; rec "$E" xx target/run.tsv
  expect_code 1 "$(cmpc compare "$E")" "change outside the exception → regression"

  # exception without approver → invalid
  printf 'c2\t%s\t\treason\n' "$h" > "$E/exceptions.tsv"
  expect_code 2 "$(cmpc compare "$E")" "exception without approver is invalid"

  # baseline files untouched by compare
  E="$(make_evidence)"; standard "$E"; bash "$CMP" lock "$E" >/dev/null 2>&1
  local b1; b1="$(sum "$E/baseline.lock")"; bash "$CMP" compare "$E" >/dev/null 2>&1
  [ "$(sum "$E/baseline.lock")" = "$b1" ] && ok "compare never rewrites the lock" || bad "lock changed by compare"

  expect_code 64 "$(cmpc)" "no args → usage"
}

case "${1:-all}" in
  setup)     test_setup ;;
  framework) test_framework ;;
  parity)    test_parity ;;
  all)       test_setup; test_framework; test_parity ;;
  *) echo "usage: $0 [setup|parity|all]"; exit 64 ;;
esac

echo ""
if [ "$FAIL" = 0 ]; then echo "✅ test-upgrade: $PASS passed"; exit 0
else echo "❌ test-upgrade: $FAIL failed, $PASS passed"; exit 1; fi
