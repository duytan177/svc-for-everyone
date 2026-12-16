#!/usr/bin/env bash
# ==============================================================================
# VIDE-CODER — MODE C (language upgrade X → XX) SETUP          @SpecRef SPEC-003 AC1
# Pick ONE module of a workspace project, collect X-version clues, and scaffold its
# upgrade profile from docs/specs/upgrade-profile-template.md.
#
# Usage (normally via workspace-setup.sh --upgrade):
#   bash .agent/scripts/upgrade-setup.sh <project> [--module <path>] [--to <XX>]
#   bash .agent/scripts/upgrade-setup.sh <project> --list      # only list module candidates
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
usage() { sed -n '6,10p' "$0" | sed 's/^# \{0,1\}//'; exit 64; }

# ---------------------------------------------------------------- args -------
NAME=""; MODULE=""; TARGET=""; LIST=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --module) MODULE="${2:-}"; shift 2 ;;
    --to)     TARGET="${2:-}"; shift 2 ;;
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
SHA="$(git -C "$P" rev-parse --short HEAD 2>/dev/null || echo 'not a git repo — record the source snapshot manually')"
DIRTY=""; git -C "$P" rev-parse HEAD >/dev/null 2>&1 && [ -n "$(git -C "$P" status --porcelain 2>/dev/null)" ] \
  && DIRTY=" ⚠️ working tree is dirty — measure X from a clean SHA"

tool_hints() {
  [ -f "$HINTS" ] || { echo "  - (tool-hints.tsv missing — research tools manually)"; return; }
  local s
  for s in $STACK '*'; do
    awk -F'\t' -v s="$s" '$1==s { printf "  - [%s] %s — %s\n", $2, $3, $4 }' "$HINTS"
  done
}

# ------------------------------------------------------------ write ----------
mkdir -p "$OUTDIR"
TMP="$(mktemp "$OUTDIR/.PROFILE.XXXXXX")"
{
  echo "# Upgrade profile — $NAME / $MODULE"
  echo ""
  echo "> Scaffolded by \`upgrade-setup.sh\` on $(date +%Y-%m-%d). Follows [SPEC-003](../../../SPEC-003.md) and skill \`upgrade-migration\`."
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
    echo "- Target XX requested: **$TARGET** (confirm the exact version string with the team)"
  else
    echo "- Target XX: **🔴 BLOCKER — not provided.** Ask the team for the exact target version before G2."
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

info "wrote docs/specs/$NAME/upgrades/$MID/PROFILE.md (stack: ${STACK:-unknown}, XX: ${TARGET:-BLOCKER})"
info "raw evidence dir: .agent/cache/upgrades/$NAME/$MID/"
info "next: skill 'upgrade-migration' — verify X, pin tools, lock the X baseline before any code change"
exit 0
