#!/usr/bin/env bash
# runway-drift v3 (plugin-owned SessionStart advisory)
# Compares four files placed in the consumer repo with the shipped assets by
# content, and the doc-skeleton fingerprint in the runway receipt with the
# installed assets' (below). Each condition that holds prints its own ONE line
# routing to the re-run that re-syncs them, so up to two lines print. Whole-file:
#   runway files differ from the shipped assets: <placed paths> — run /super-bootstrap:harness-bootstrap
# On a legacy repo (placed harness.md absent) it prints a different ONE line,
# naming the re-run as the migration (legacy keeps priority over the fresh-repo line):
#   CLAUDE.md holds the plugin's workflow sections in the pre-split shape — run /super-bootstrap:harness-bootstrap to migrate them into .claude/rules/harness.md
#
#   placed (under $CLAUDE_PROJECT_DIR)             shipped (under $CLAUDE_PLUGIN_ROOT/skills/harness-bootstrap/assets/)
#   .claude/rules/harness.md                       harness.md
#   .claude/hooks/commit-channel.sh                hooks/commit-channel.sh
#   .claude/hooks/consult-check-sessionstart.sh    hooks/consult-check-sessionstart.sh
#   .claude/hooks/consult-check-check.sh           hooks/consult-check-check.sh
#
# No version is read. For these four the placed file is a verbatim copy of the
# asset (hooks-ensure-infra.md: scripts are copied, never templated), so content
# equality is the whole signal. Plugin-owned, not placed — hooks/hooks.json runs
# this from ${CLAUDE_PLUGIN_ROOT}, so it updates with the plugin.
#
# Doc skeletons (same split state, after the four pairs) render per repo and may be
# declined on purpose, so placed text is never compared with them. Instead the
# receipt .claude/super-bootstrap-runway.json holds `skeleton_fingerprint`, written
# at the last sync by assets/skeleton-fingerprint.sh; this hook runs the same script
# on the installed assets and, when the values differ, prints ONE line:
#   shipped doc skeletons changed since the last runway sync — run /super-bootstrap:harness-bootstrap
# A receipt without the field (written before the field existed) prints ONE line:
#   the runway receipt records no doc-skeleton fingerprint — run /super-bootstrap:harness-bootstrap
# Receipt absent or unreadable, script absent or failing -> silent. With the
# whole-file line, up to two lines print, each its own condition.
#
# Gate: placed .claude/rules/harness.md absent -> no pair is compared. Legacy =
# CLAUDE.md exists and at least TWO of its lines each equal (CR stripped, whole
# line, literal) a `## ` line of the shipped harness.md asset -> the migration line
# above. Two, not one: a generic heading like `## Git Notes` alone would fire on a
# hand-written repo. Owned headings are read from the asset at run time, no list
# here. Any other absent-harness state (no CLAUDE.md, <2 owned headings, asset
# missing) is NOT legacy and falls to the fresh-repo check: when the project's
# .claude/settings.json pins "super-bootstrap@super-bootstrap": true (whitespace
# variants tolerated, `false` never matches) it prints ONE line routing to setup:
#   no harness placed in this repo — run /super-bootstrap:setup to install the runway
# No pin (or no settings.json) is silent.
#
# A pair is compared only when both sides exist. Every failure path is silent:
# exit 0, no output. Never a JSON
# `decision` — a SessionStart hook's plain stdout on exit 0 reaches the session
# context; the model relays it.
#
# Comparison ignores CR (CRLF checkout vs LF asset). Files are read with
# `$(<file)` — a bash builtin, no fork — and CR stripped by parameter expansion,
# because this fires at every session start. Command substitution also drops
# trailing newlines, so a pair differing only in trailing newlines compares equal
# (accepted: harmless drift, and the re-run copies whole files anyway).
#
# Dialect: POSIX-style bash 3.2-safe, no jq, no per-file subprocess; the skeleton
# check costs one script run (a fixed handful of forks, none per asset).
set +e

[ -n "${CLAUDE_PLUGIN_ROOT:-}" ] || exit 0
ROOT="${CLAUDE_PROJECT_DIR:-$PWD}"
ASSETS="$CLAUDE_PLUGIN_ROOT/skills/harness-bootstrap/assets"
CR=$'\r'

if [ ! -f "$ROOT/.claude/rules/harness.md" ]; then
  if [ -f "$ROOT/CLAUDE.md" ] && [ -f "$ASSETS/harness.md" ]; then
    md="$(<"$ROOT/CLAUDE.md")" 2>/dev/null || md=""
    shipped="$(<"$ASSETS/harness.md")" 2>/dev/null || shipped=""
    md="${md//$CR/}"
    shipped="${shipped//$CR/}"
    # owned = newline-delimited `## ` lines of the asset; matched below as a quoted
    # (literal) substring, so `—`, `&`, `(`, `)` in headings are never pattern chars.
    owned=$'\n'
    while IFS= read -r line; do
      case "$line" in "## "*) owned="$owned$line"$'\n' ;; esac
    done <<<"$shipped"
    hits=0
    while IFS= read -r line; do
      case "$line" in
        "## "*) case "$owned" in *$'\n'"$line"$'\n'*) hits=$((hits+1)) ;; esac ;;
      esac
    done <<<"$md"
    if [ "$hits" -ge 2 ]; then
      printf '%s\n' "CLAUDE.md holds the plugin's workflow sections in the pre-split shape — run /super-bootstrap:harness-bootstrap to migrate them into .claude/rules/harness.md"
      exit 0
    fi
  fi
  # Fresh repo: project settings.json pins the plugin enabled. All whitespace is
  # stripped (builtin pattern expansion) so `"k" : true`, `"k":true` and a value
  # on the next line all match; `false` never does.
  [ -f "$ROOT/.claude/settings.json" ] || exit 0
  st="$(<"$ROOT/.claude/settings.json")" 2>/dev/null || exit 0
  st="${st//[[:space:]]/}"
  case "$st" in
    *'"super-bootstrap@super-bootstrap":true'*)
      printf '%s\n' "no harness placed in this repo — run /super-bootstrap:setup to install the runway" ;;
  esac
  exit 0
fi
drift=""
# <placed relative path>|<shipped relative path>; paths carry no '|' by construction.
for pair in \
  ".claude/rules/harness.md|harness.md" \
  ".claude/hooks/commit-channel.sh|hooks/commit-channel.sh" \
  ".claude/hooks/consult-check-sessionstart.sh|hooks/consult-check-sessionstart.sh" \
  ".claude/hooks/consult-check-check.sh|hooks/consult-check-check.sh"
do
  placed_rel="${pair%%|*}"
  shipped_rel="${pair#*|}"
  [ -f "$ROOT/$placed_rel" ] && [ -f "$ASSETS/$shipped_rel" ] || continue
  a="$(<"$ROOT/$placed_rel")" 2>/dev/null || continue
  b="$(<"$ASSETS/$shipped_rel")" 2>/dev/null || continue
  a="${a//$CR/}"
  b="${b//$CR/}"
  [ "$a" = "$b" ] || drift="${drift:+$drift, }$placed_rel"
done

[ -z "$drift" ] || printf '%s\n' "runway files differ from the shipped assets: $drift — run /super-bootstrap:harness-bootstrap"

# Doc-skeleton fingerprint: the receipt's skeleton_fingerprint (written at the last
# sync) vs the value for the installed assets. Receipt or script absent, receipt
# unreadable, or the script failing -> silent.
RECEIPT="$ROOT/.claude/super-bootstrap-runway.json"
FP="$ASSETS/skeleton-fingerprint.sh"
[ -f "$RECEIPT" ] && [ -f "$FP" ] || exit 0
rec="$(<"$RECEIPT")" 2>/dev/null || exit 0
now="$(bash "$FP" "$ROOT" 2>/dev/null)" || exit 0
case "$now" in *"fingerprint "*) now="${now##*fingerprint }" ;; *) exit 0 ;; esac
[ -n "$now" ] || exit 0
rec="${rec//[[:space:]]/}"
case "$rec" in
  *'"skeleton_fingerprint":"'*)
    was="${rec#*\"skeleton_fingerprint\":\"}"
    was="${was%%\"*}"
    [ "$was" = "$now" ] || printf '%s\n' "shipped doc skeletons changed since the last runway sync — run /super-bootstrap:harness-bootstrap" ;;
  *)
    printf '%s\n' "the runway receipt records no doc-skeleton fingerprint — run /super-bootstrap:harness-bootstrap" ;;
esac
exit 0
