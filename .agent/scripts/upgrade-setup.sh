#!/usr/bin/env bash
# ==============================================================================
# VIDE-CODER — MODE C (language upgrade X → XX) SETUP          @ref upgrade-migration criteria AC1
# Pick ONE module of a workspace project, collect X-version clues, and scaffold its
# upgrade profile from docs/specs/upgrade-profile-template.md.
#
# Usage (normally via workspace-setup.sh --upgrade):
#   bash .agent/scripts/upgrade-setup.sh <project> [--module <path>] [--to <XX>] [--framework <name>@<XX|keep>]...
#   bash .agent/scripts/upgrade-setup.sh <project> --list      # only list module candidates
#   --to = target of the LANGUAGE/RUNTIME; each framework gets its own --framework (e.g. laravel@11, spring-boot@keep)
#
# Writes (only for the selected module, never overwritten on re-run):
#   docs/specs/<project>/upgrades/<module-id>/PROFILE.md   (tracked, sanitized summary)
#   .agent/cache/upgrades/<project>/<module-id>/            (raw evidence, gitignored)
#
# Clues are HINTS: the agent must verify X on the real runtime/CI and confirm XX with
# the team. It never installs tools, never edits project source, never commits.
#
# Exit: 0 ok/kept · 2 invalid input · 3 a choice is needed (module) · 64 usage
# ==============================================================================
set -u

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WS="$ROOT/workspace"
TEMPLATE="$ROOT/docs/specs/upgrade-profile-template.md"
HINTS="$ROOT/.claude/skills/upgrade-migration/references/tool-hints.tsv"

info() { printf '  %s\n' "$*"; }
warn() { printf '  ⚠️ %s\n' "$*" >&2; }
usage() { sed -n '6,11p' "$0" | sed 's/^# \{0,1\}//'; exit 64; }

# ---------------------------------------------------------------- args -------
NAME=""; MODULE=""; TARGET=""; LIST=0; FW_REQ=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --module) MODULE="${2:-}"; shift 2 ;;
    --to)     TARGET="${2:-}"; shift 2 ;;
    --framework)
      printf '%s' "${2:-}" | grep -Eq '^[a-z0-9][a-z0-9._-]*@[A-Za-z0-9.^~*_-]+$' \
        || { warn "invalid --framework '${2:-}' — expected <name>@<XX|keep>, e.g. laravel@11"; exit 2; }
      FW_REQ="$FW_REQ${FW_REQ:+$'\n'}${2}"; shift 2 ;;
    --list)   LIST=1; shift ;;
    -h|--help) usage ;;
    -*) warn "unknown option: $1"; usage ;;
    *)  [ -z "$NAME" ] && NAME="$1" || { warn "unexpected argument: $1"; usage; }; shift ;;
  esac
done
[ -n "$NAME" ] || usage
case "$NAME" in */*|.*|"") warn "invalid project name: $NAME"; exit 2 ;; esac
P="$WS/$NAME"
[ -d "$P" ] || { warn "workspace/$NAME not found — run workspace-setup.sh <repo> first"; exit 2; }

# ------------------------------------------------------- module discovery ----
# Directories (relative to the project) holding a language manifest. Vendored /
# build dirs are pruned so dependencies never show up as modules.
candidates() {
  (cd "$P" && find . -maxdepth 4 \
      \( -type d \( -name node_modules -o -name vendor -o -name .git -o -name dist -o -name build \
         -o -name target -o -name out -o -name .venv -o -name venv -o -name __pycache__ -o -name .next \
         -o -name .gradle -o -name bin -o -name obj \) -prune \) -o \
      \( -type f \( -name package.json -o -name pyproject.toml -o -name requirements.txt \
         -o -name setup.py -o -name go.mod -o -name pom.xml -o -name build.gradle \
         -o -name build.gradle.kts -o -name composer.json -o -name Cargo.toml \
         -o -name Gemfile -o -name '*.csproj' -o -name '*.sln' \) -print \) 2>/dev/null) \
    | sed -E 's#/[^/]+$##; s#^\./##; s#^\.$#.#' | sort -u
}

stack_of() { # dir → space-separated stacks
  local d="$1" s=""
  [ -f "$d/package.json" ] && s="$s node"
  { [ -f "$d/pyproject.toml" ] || [ -f "$d/requirements.txt" ] || [ -f "$d/setup.py" ]; } && s="$s python"
  [ -f "$d/go.mod" ] && s="$s go"
  { [ -f "$d/pom.xml" ] || [ -f "$d/build.gradle" ] || [ -f "$d/build.gradle.kts" ]; } && s="$s java"
  [ -f "$d/composer.json" ] && s="$s php"
  [ -f "$d/Cargo.toml" ] && s="$s rust"
  [ -f "$d/Gemfile" ] && s="$s ruby"
  ls "$d"/*.csproj "$d"/*.sln >/dev/null 2>&1 && s="$s dotnet"
  printf '%s' "${s# }"
}

if [ "$LIST" = 1 ]; then
  candidates | while read -r m; do
    dd="$P"; [ "$m" = . ] || dd="$P/$m"
    printf '%s\t%s\n' "$m" "$(stack_of "$dd")"
  done
  exit 0
fi

if [ -z "$MODULE" ]; then
  CANDS="$(candidates)"
  n="$(printf '%s' "$CANDS" | grep -c . || true)"
  if [ "$n" = 1 ]; then
    MODULE="$CANDS"
    info "single module detected → '$MODULE'"
  else
    if [ "$n" = 0 ]; then
      warn "no known manifest in workspace/$NAME (unknown stack). Ask the team which directory to upgrade, then:"
    else
      warn "workspace/$NAME has $n module candidates — ask the team which ONE to upgrade, then re-run with --module:"
      printf '%s\n' "$CANDS" | while read -r m; do
        dd="$P"; [ "$m" = . ] || dd="$P/$m"
        printf '    - %s  (%s)\n' "$m" "$(stack_of "$dd")" >&2
      done
    fi
    warn "  bash .agent/scripts/workspace-setup.sh --upgrade $NAME --module <path> --to <XX>"
    exit 3
  fi
fi

# ------------------------------------------------------- module validation ---
MODULE="${MODULE#./}"; MODULE="${MODULE%/}"; [ -z "$MODULE" ] && MODULE="."
case "$MODULE" in
  /*|..|../*|*/..|*/../*) warn "module must be a path inside workspace/$NAME: $MODULE"; exit 2 ;;
esac
D="$P"; [ "$MODULE" = . ] || D="$P/$MODULE"
[ -d "$D" ] || { warn "module dir not found: workspace/$NAME/$MODULE"; exit 2; }
if [ "$MODULE" = . ]; then MID="root"; else MID="$(printf '%s' "$MODULE" | tr '/' '-' | tr -c 'A-Za-z0-9._\n-' '_')"; fi

OUTDIR="$ROOT/docs/specs/$NAME/upgrades/$MID"
PROFILE="$OUTDIR/PROFILE.md"
EVID="$ROOT/.agent/cache/upgrades/$NAME/$MID"
mkdir -p "$EVID"

if [ -f "$PROFILE" ]; then
  info "profile exists → kept as-is: docs/specs/$NAME/upgrades/$MID/PROFILE.md"
  [ -n "$TARGET" ] && info "(--to $TARGET ignored on re-run — edit the profile to change XX)"
  exit 0
fi
[ -f "$TEMPLATE" ] || { warn "template missing: docs/specs/upgrade-profile-template.md"; exit 2; }

# ------------------------------------------------------------ X clues --------
first() { sed -n '/[^[:space:]]/{s/^[[:space:]]*//;s/[[:space:]]*$//;p;q;}' "$1" 2>/dev/null; }
clue() { [ -n "$2" ] && printf -- '  - `%s`: %s\n' "$1" "$(printf '%s' "$2" | tr '\n' ' ' | sed 's/ *$//' | cut -c1-160)"; }

collect_clues() {
  local d="$1" rel="$2" f
  for f in .nvmrc .node-version .python-version runtime.txt .ruby-version .java-version .go-version \
           rust-toolchain; do
    [ -f "$d/$f" ] && clue "$rel$f" "$(first "$d/$f")"
  done
  [ -f "$d/rust-toolchain.toml" ] && clue "${rel}rust-toolchain.toml" "$(grep -E '^[[:space:]]*channel' "$d/rust-toolchain.toml")"
  [ -f "$d/.tool-versions" ] && clue "${rel}.tool-versions" "$(grep -v '^#' "$d/.tool-versions")"
  [ -f "$d/package.json" ] && clue "${rel}package.json engines" \
    "$(tr -d '\n' < "$d/package.json" | grep -oE '"engines"[[:space:]]*:[[:space:]]*\{[^}]*\}')"
  [ -f "$d/pyproject.toml" ] && clue "${rel}pyproject.toml" \
    "$(grep -E '^[[:space:]]*(requires-python|python)[[:space:]]*=' "$d/pyproject.toml")"
  [ -f "$d/setup.py" ] && clue "${rel}setup.py" "$(grep -oE 'python_requires[^,)]*' "$d/setup.py")"
  [ -f "$d/go.mod" ] && clue "${rel}go.mod" "$(grep -E '^(go|toolchain)[[:space:]]' "$d/go.mod")"
  [ -f "$d/pom.xml" ] && clue "${rel}pom.xml" \
    "$(grep -oE '<(java\.version|maven\.compiler\.(source|target|release)|release)>[^<]*' "$d/pom.xml" | sort -u)"
  for f in build.gradle build.gradle.kts; do
    [ -f "$d/$f" ] && clue "$rel$f" \
      "$(grep -E 'sourceCompatibility|targetCompatibility|JavaLanguageVersion|jvmToolchain' "$d/$f")"
  done
  [ -f "$d/composer.json" ] && clue "${rel}composer.json require.php" \
    "$(grep -oE '"php"[[:space:]]*:[[:space:]]*"[^"]*"' "$d/composer.json")"
  [ -f "$d/Cargo.toml" ] && clue "${rel}Cargo.toml" "$(grep -E '^(rust-version|edition)[[:space:]]*=' "$d/Cargo.toml")"
  [ -f "$d/Gemfile" ] && clue "${rel}Gemfile" "$(grep -E '^[[:space:]]*ruby[[:space:]]' "$d/Gemfile")"
  [ -f "$d/global.json" ] && clue "${rel}global.json" "$(grep -oE '"version"[[:space:]]*:[[:space:]]*"[^"]*"' "$d/global.json")"
  for f in "$d"/*.csproj; do
    [ -f "$f" ] && clue "$rel$(basename "$f")" "$(grep -oE '<TargetFrameworks?>[^<]*' "$f")"
  done
  for f in "$d"/Dockerfile*; do
    [ -f "$f" ] && clue "$rel$(basename "$f")" "$(grep -iE '^[[:space:]]*FROM[[:space:]]' "$f")"
  done
}

collect_ci() { # CI files only live at the project root
  local f
  for f in "$P"/.github/workflows/*.yml "$P"/.github/workflows/*.yaml; do
    [ -f "$f" ] && clue ".github/workflows/$(basename "$f")" \
      "$(grep -E '(node|python|go|java|php|ruby|dotnet|rust)-version:|image:' "$f" | sed 's/^[[:space:]]*//' | sort -u)"
  done
  [ -f "$P/.gitlab-ci.yml" ] && clue ".gitlab-ci.yml" "$(grep -E '^[[:space:]]*image:' "$P/.gitlab-ci.yml" | sort -u)"
}

STACK="$(stack_of "$D")"
REL=""; [ "$MODULE" = . ] || REL="$MODULE/"
CLUES="$(collect_clues "$D" "$REL")"
[ "$MODULE" = . ] || CLUES="$CLUES${CLUES:+$'\n'}$(collect_clues "$P" "")"
CI="$(collect_ci)"
# only the project's OWN repo counts — a copied project must not inherit the base repo's SHA
own_repo() {
  local top; top="$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)" || return 1
  [ "$(cd "$1" && pwd -P)" = "$(cd "$top" && pwd -P)" ]
}
SHA="not a git repo — record the source snapshot manually"; DIRTY=""
if own_repo "$P" && git -C "$P" rev-parse --verify HEAD >/dev/null 2>&1; then
  SHA="$(git -C "$P" rev-parse --short HEAD)"
  [ -n "$(git -C "$P" status --porcelain 2>/dev/null)" ] && DIRTY=" ⚠️ working tree is dirty — measure X from a clean SHA"
fi

# ------------------------------------------------------ framework clues -----
# One line per framework found: name<TAB>source<TAB>version clue. Names match tool-hints.tsv keys.
json_dep() { tr -d '\n' < "$1" | grep -oE "\"$2\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" | head -1; }
fw_line() { [ -n "$3" ] && printf '%s\t%s\t%s\n' "$1" "$2" "$(printf '%s' "$3" | tr '\n' ' ' | sed 's/ *$//' | cut -c1-120)"; }
fw_clues() {
  local d="$1" rel="$2" f n
  if [ -f "$d/composer.json" ]; then
    fw_line laravel "${rel}composer.json" "$(json_dep "$d/composer.json" 'laravel/framework')"
    fw_line symfony "${rel}composer.json" "$(json_dep "$d/composer.json" 'symfony/(framework-bundle|symfony)')"
  fi
  if [ -f "$d/package.json" ]; then
    fw_line angular "${rel}package.json" "$(json_dep "$d/package.json" '@angular/core')"
    fw_line next    "${rel}package.json" "$(json_dep "$d/package.json" 'next')"
    fw_line nuxt    "${rel}package.json" "$(json_dep "$d/package.json" 'nuxt')"
    fw_line nestjs  "${rel}package.json" "$(json_dep "$d/package.json" '@nestjs/core')"
    fw_line react   "${rel}package.json" "$(json_dep "$d/package.json" 'react')"
    fw_line vue     "${rel}package.json" "$(json_dep "$d/package.json" 'vue')"
  fi
  for f in requirements.txt pyproject.toml; do
    [ -f "$d/$f" ] || continue
    for n in django flask fastapi; do
      fw_line "$n" "$rel$f" "$(grep -iE "^[[:space:]\"']*$n([^a-z0-9_-]|\$)" "$d/$f" | head -1)"
    done
  done
  [ -f "$d/pom.xml" ] && fw_line spring-boot "${rel}pom.xml" \
    "$(tr -d '\n' < "$d/pom.xml" | grep -oE 'spring-boot-starter-parent</artifactId>[[:space:]]*<version>[^<]*|<spring-boot\.version>[^<]*' | head -1)"
  for f in build.gradle build.gradle.kts; do
    [ -f "$d/$f" ] && fw_line spring-boot "$rel$f" "$(grep -E 'org\.springframework\.boot.*version' "$d/$f" | head -1)"
  done
  [ -f "$d/Gemfile" ] && fw_line rails "${rel}Gemfile" "$(grep -E "^[[:space:]]*gem[[:space:]]+['\"]rails['\"]" "$d/Gemfile" | head -1)"
  return 0
}

FWD="$(fw_clues "$D" "$REL")"
[ "$MODULE" = . ] || FWD="$FWD${FWD:+$'\n'}$(fw_clues "$P" "")"
FWD="$(printf '%s\n' "$FWD" | grep . | sort -u)"
FW_NAMES="$({ printf '%s\n' "$FWD" | cut -f1; printf '%s\n' "$FW_REQ" | sed 's/@.*//'; } | grep . | sort -u)"
fw_target() { printf '%s\n' "$FW_REQ" | grep "^$1@" | tail -1 | sed 's/^[^@]*@//'; }

framework_lines() {
  local n t c
  for n in $FW_NAMES; do
    c="$(printf '%s\n' "$FWD" | awk -F'\t' -v n="$n" '$1==n { printf "%s`%s`: %s", (k++ ? "; " : ""), $2, $3 }')"
    t="$(fw_target "$n")"
    if [ -z "$t" ]; then
      printf -- '  - `%s` — X: %s → **🟡 DECISION — keep at X or upgrade?** Ask the team before G2, then record it in §1.\n' "$n" "${c:-not detected}"
    elif [ "$t" = keep ]; then
      printf -- '  - `%s` — X: %s → **keep** (verify X supports the target language/runtime)\n' "$n" "${c:-not detected — verify}"
    else
      printf -- '  - `%s` — X: %s → XX: **%s**\n' "$n" "${c:-not detected — verify}" "$t"
    fi
  done
}

tool_hints() {
  [ -f "$HINTS" ] || { echo "  - (tool-hints.tsv missing — research tools manually)"; return; }
  local s fws
  # frameworks explicitly kept need no codemods
  fws="$(for s in $FW_NAMES; do [ "$(fw_target "$s")" = keep ] || echo "$s"; done)"
  for s in $STACK $fws '*'; do
    awk -F'\t' -v s="$s" '$1==s { printf "  - [%s] %s — %s\n", $2, $3, $4 }' "$HINTS"
  done
}

# ------------------------------------------------------------ write ----------
mkdir -p "$OUTDIR"
TMP="$(mktemp "$OUTDIR/.PROFILE.XXXXXX")"
{
  echo "# Upgrade profile — $NAME / $MODULE"
  echo ""
  echo "> Scaffolded by \`upgrade-setup.sh\` on $(date +%Y-%m-%d). Follows [Mode C criteria](../../../../../.claude/skills/upgrade-migration/references/criteria.md) and skill \`upgrade-migration\`."
  echo "> Section 0 contains **hints only** — verify each one, then fill sections 1–4. Re-running setup never overwrites this file."
  echo ""
  echo "## 0 · Auto-detected hints (verify before use)"
  echo ""
  echo "- Module: \`$MODULE\` → \`workspace/$NAME/$MODULE\` · module id \`$MID\`"
  echo "- Source commit: \`$SHA\`$DIRTY"
  if [ -n "$STACK" ]; then
    echo "- Detected stack: **$STACK**"
  else
    echo "- Detected stack: **unknown — manual entry required** (language, runtime, compiler, build and test commands)"
  fi
  if [ -n "$TARGET" ]; then
    echo "- Target language/runtime XX (\`--to\`): **$TARGET** (confirm the exact version string with the team)"
  else
    echo "- Target language/runtime XX: **🔴 BLOCKER — not provided.** Ask the team for the exact target version before G2."
  fi
  if [ -n "$FW_NAMES" ]; then
    echo "- Frameworks (one release target each; fill the language ↔ framework table in §1):"
    framework_lines
  else
    echo "- Frameworks: none detected — if the module uses one, add it to §1 and decide keep or upgrade"
  fi
  echo "- X clues from manifests / version files (may disagree — the runtime in CI/prod wins):"
  if [ -n "$CLUES$CI" ]; then printf '%s\n' "$CLUES" "$CI" | grep .; else echo "  - none found — determine X by running the real runtime/CI"; fi
  echo "- Candidate tools & skills (UNPINNED — confirm support for this exact X→XX, then pin in §2):"
  tool_hints
  echo "- Raw evidence (gitignored): \`.agent/cache/upgrades/$NAME/$MID/\`"
  echo "- Parity: \`bash .agent/scripts/upgrade-compare.sh record|lock|compare .agent/cache/upgrades/$NAME/$MID/<run-id>\`"
  echo ""
  sed -n '/^## 1 ·/,$p' "$TEMPLATE"
} > "$TMP" && mv "$TMP" "$PROFILE" || { rm -f "$TMP"; warn "could not write profile"; exit 2; }

info "wrote docs/specs/$NAME/upgrades/$MID/PROFILE.md (stack: ${STACK:-unknown}, XX: ${TARGET:-BLOCKER}, frameworks: $(echo ${FW_NAMES:-none}))"
info "raw evidence dir: .agent/cache/upgrades/$NAME/$MID/"
info "next: skill 'upgrade-migration' — verify X, pin tools, lock the X baseline before any code change"
exit 0
