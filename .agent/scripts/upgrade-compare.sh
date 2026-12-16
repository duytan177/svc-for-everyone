#!/usr/bin/env bash
# ==============================================================================
# VIDE-CODER — MODE C BEHAVIOR PARITY (X vs XX)           @ref upgrade-migration criteria AC3–AC5
# Language-agnostic: the project's own harness writes ONE normalized output file per
# case (file name = case id) into a directory; this script hashes, locks and compares.
#
#   upgrade-compare.sh record  <outputs-dir> <run.tsv>   # hash per case → "id<TAB>sha256"
#   upgrade-compare.sh lock    <evidence-dir>            # verify X run1 == run2, write baseline.lock
#   upgrade-compare.sh compare <evidence-dir>            # verify lock, compare XX → report.md
#
# Evidence dir layout (keep raw outputs in .agent/cache/upgrades/..., never commit them):
#   cases.txt              required case ids, one per line
#   baseline/run1.tsv      X run #1      baseline/run2.tsv   X run #2 (same clean state)
#   baseline.lock          written by `lock` — never rewritten (new baseline = new run dir)
#   target/run.tsv         XX run
#   exceptions.tsv         optional: id<TAB>expected-XX-sha256<TAB>approver<TAB>reason/link
#   report.md              written by `compare` (hashes only, no raw output)
#
# Exit: 0 parity · 1 regression · 2 invalid evidence (missing/extra/duplicate/skipped
#       case, unstable X, tampered or missing lock, bad exception) · 64 usage
# ==============================================================================
set -u
LC_ALL=C; export LC_ALL

die()   { printf '  ❌ %s\n' "$*" >&2; exit 2; }
usage() { sed -n '6,8p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 64; }

if command -v sha256sum >/dev/null 2>&1; then SHA=(sha256sum); else SHA=(shasum -a 256); fi
hash_file() { "${SHA[@]}" "$1" | cut -d' ' -f1; }

ID_RE='^[A-Za-z0-9._-]+$'

# cases.txt must be a non-empty list of unique, well-formed ids
check_cases() {
  [ -f "$1" ] || die "missing $1"
  awk -v re="$ID_RE" '
    { sub(/\r$/, "") } /^[[:space:]]*$/ { next }
    $0 !~ re  { print "  cases.txt: malformed id: " $0; bad = 1; next }
    seen[$0]++ { print "  cases.txt: duplicate id: " $0; bad = 1 }
    { n++ }
    END { if (n == 0) { print "  cases.txt: no cases"; bad = 1 } exit bad }' "$1" >&2 \
    || die "invalid cases.txt"
}

# a run must contain every case exactly once with a real sha256 (no skip/timeout/error)
check_run() { # cases run label
  [ -f "$2" ] || die "missing $2"
  awk -F'\t' -v label="$3" -v re="$ID_RE" '
    { sub(/\r$/, "") }
    NR == FNR { if ($0 !~ /^[[:space:]]*$/) need[$0] = 1; next }
    /^[[:space:]]*$/ { next }
    {
      id = $1; h = $2
      if (NF != 2 || id !~ re) { print "  " label ": malformed line " FNR; bad = 1; next }
      if (!(id in need))       { print "  " label ": unknown case " id; bad = 1 }
      if (id in seen)          { print "  " label ": duplicate case " id; bad = 1 }
      seen[id] = 1
      if (length(h) != 64 || h !~ /^[0-9a-f]+$/) {
        print "  " label ": case " id " has no result (" h ") — skip/timeout/error blocks"; bad = 1
      }
    }
    END { for (k in need) if (!(k in seen)) { print "  " label ": missing case " k; bad = 1 } exit bad }' \
    "$1" "$2" >&2 || die "invalid run: $3"
}

cmd_record() {
  local src="${1:-}" out="${2:-}" f id n=0
  [ -n "$src" ] && [ -n "$out" ] || usage
  [ -d "$src" ] || die "outputs dir not found: $src"
  mkdir -p "$(dirname "$out")"
  : > "$out.tmp"
  for f in "$src"/*; do
    [ -f "$f" ] || continue
    id="$(basename "$f")"
    printf '%s' "$id" | grep -Eq "$ID_RE" || { rm -f "$out.tmp"; die "bad case file name: $id"; }
    printf '%s\t%s\n' "$id" "$(hash_file "$f")" >> "$out.tmp"; n=$((n+1))
  done
  [ "$n" -gt 0 ] || { rm -f "$out.tmp"; die "no case outputs in $src"; }
  sort "$out.tmp" > "$out" && rm -f "$out.tmp"
  printf '  recorded %d case(s) → %s\n' "$n" "$out"
}

cmd_lock() {
  local e="${1:-}"
  [ -n "$e" ] || usage
  [ -d "$e" ] || die "evidence dir not found: $e"
  [ -e "$e/baseline.lock" ] && die "baseline.lock already exists — a baseline is never rewritten; start a new run dir"
  check_cases "$e/cases.txt"
  check_run "$e/cases.txt" "$e/baseline/run1.tsv" "X run1"
  check_run "$e/cases.txt" "$e/baseline/run2.tsv" "X run2"
  local unstable
  unstable="$(awk -F'\t' 'NR == FNR { a[$1] = $2; next } ($1 in a) && a[$1] != $2 { print $1 }' \
               "$e/baseline/run1.tsv" "$e/baseline/run2.tsv")"
  [ -z "$unstable" ] || die "X is unstable (run1 ≠ run2) for: $(echo $unstable) — pin clock/seed/locale/DB reset or normalize, then re-measure"
  (cd "$e" && "${SHA[@]}" cases.txt baseline/run1.tsv baseline/run2.tsv > baseline.lock) \
    || die "could not write baseline.lock"
  printf '  🔒 baseline locked: %s/baseline.lock (%s cases)\n' "$e" "$(grep -c . "$e/baseline/run1.tsv")"
}

cmd_compare() {
  local e="${1:-}"
  [ -n "$e" ] || usage
  [ -d "$e" ] || die "evidence dir not found: $e"
  [ -f "$e/baseline.lock" ] || die "no baseline.lock — run 'lock' on a stable X baseline first"
  (cd "$e" && "${SHA[@]}" -c baseline.lock >/dev/null 2>&1) \
    || die "baseline.lock verification failed — baseline or cases were modified after locking"
  check_cases "$e/cases.txt"
  check_run "$e/cases.txt" "$e/target/run.tsv" "XX run"

  local exc="$e/exceptions.tsv"
  if [ -f "$exc" ]; then
    awk -F'\t' -v re="$ID_RE" '
      { sub(/\r$/, "") }
      NR == FNR { if ($0 !~ /^[[:space:]]*$/) need[$0] = 1; next }
      /^[[:space:]]*(#|$)/ { next }
      {
        if (!($1 in need)) { print "  exceptions: unknown case " $1; bad = 1 }
        if (seen[$1]++)    { print "  exceptions: duplicate case " $1; bad = 1 }
        if (length($2) != 64 || $2 !~ /^[0-9a-f]+$/) { print "  exceptions: " $1 " needs the expected XX sha256"; bad = 1 }
        if ($3 ~ /^[[:space:]]*$/) { print "  exceptions: " $1 " has no approver"; bad = 1 }
        if ($4 ~ /^[[:space:]]*$/) { print "  exceptions: " $1 " has no reason/link"; bad = 1 }
      }
      END { exit bad }' "$e/cases.txt" "$exc" >&2 || die "invalid exceptions.tsv (an exception needs id, expected hash, approver, reason)"
  else
    exc=/dev/null
  fi

  awk -F'\t' -v report="$e/report.md" -v when="$(date -u +%Y-%m-%dT%H:%M:%SZ)" '
    FILENAME == ARGV[1] { if ($0 !~ /^[[:space:]]*$/) { order[++n] = $0 } ; next }
    FILENAME == ARGV[2] { x[$1] = $2; next }
    FILENAME == ARGV[3] { if ($0 !~ /^[[:space:]]*(#|$)/) { ex[$1] = $2; who[$1] = $3; why[$1] = $4 } next }
    { xx[$1] = $2 }
    END {
      m = a = r = 0
      for (i = 1; i <= n; i++) {
        id = order[i]
        if (x[id] == xx[id]) { m++; if (id in ex) stale = stale "| " id " | exception not needed (XX matches X) |\n" }
        else if ((id in ex) && ex[id] == xx[id]) { a++; arows = arows "| " id " | " substr(x[id],1,12) " | " substr(xx[id],1,12) " | " who[id] " | " why[id] " |\n" }
        else { r++; rrows = rrows "| " id " | " substr(x[id],1,12) " | " substr(xx[id],1,12) " | " ((id in ex) ? "XX differs from approved value" : "no approved exception") " |\n" }
      }
      print "# Parity report — X vs XX\n" > report
      print "- Generated: " when " · baseline verified against `baseline.lock`" > report
      print "- Matched: **" m "/" n "** · approved exceptions: **" a "** · regressions: **" r "**" > report
      print "- Verdict: " (r ? "🔴 REGRESSION — fix and re-run the full suite on XX" : "✅ parity (coverage, G7 and G8 are reported separately)") "\n" > report
      if (r) { print "## Regressions\n\n| Case | X sha256 | XX sha256 | Why |\n| --- | --- | --- | --- |\n" rrows > report }
      if (a) { print "## Approved exceptions\n\n| Case | X sha256 | XX sha256 | Approver | Reason |\n| --- | --- | --- | --- | --- |\n" arows > report }
      if (stale != "") { print "## Notes\n\n| Case | Note |\n| --- | --- |\n" stale > report }
      printf "  matched %d/%d · approved exceptions %d · regressions %d → %s\n", m, n, a, r, report
      exit (r ? 1 : 0)
    }' "$e/cases.txt" "$e/baseline/run1.tsv" "$exc" "$e/target/run.tsv"
}

case "${1:-}" in
  record)  shift; cmd_record "$@" ;;
  lock)    shift; cmd_lock "$@" ;;
  compare) shift; cmd_compare "$@" ;;
  *) usage ;;
esac
