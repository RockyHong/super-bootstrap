#!/usr/bin/env bash
# skeleton-fingerprint — one fingerprint over the shipped doc-skeleton assets a repo
# is synced against.
#
# Usage: bash skeleton-fingerprint.sh <repo root>
#
# Writer and reader share this one script: harness-bootstrap § 2c Receipt write
# stores the value as `skeleton_fingerprint` in .claude/super-bootstrap-runway.json,
# and the plugin's SessionStart hook (hooks/runway-drift.sh) compares it with the
# value for the installed assets. A different value means a shipped skeleton moved
# since the last sync.
#
# Output (stdout), one line per counted asset, then the fingerprint last:
#   pair <gate path> <asset path>
#   fingerprint <crc>-<bytes>
#
# Gated list: each asset counts only when its gate — a path under the repo root —
# exists, the same gates § Pipeline-owned applies (scale module on docs/parked.md,
# CODING_STANDARDS.md on its presence, a seeded rule on its placed file). A gate
# listing several space-separated paths opens when any one exists. An asset absent
# from the plugin is skipped. Out of the list: harness.md and hooks/* (the hook
# compares those whole), claude-md-skeleton.md (CLAUDE.md is seed-once), scripts.
# In the list though not a doc skeleton: rename-map.md, which the re-run's rot scan
# reads — a change to it is a reason to re-run too.
#
# Hash: the counted assets in list order, each led by a `== <asset path>` line, CR
# stripped, through POSIX `cksum` (CRC + byte count — change detection, not
# security). The gate set is part of the input: a repo that gains a gated file
# gets a new value, so the next sync checks that file.
#
# Exit 0 with the fingerprint; exit 1 with no output when the root is not a
# directory or a tool fails. Dialect: POSIX-style bash 3.2-safe, portable awk
# under LC_ALL=C, a fixed handful of forks whatever the list length.
set +e
set -o pipefail

ROOT="${1:-}"
[ -n "$ROOT" ] && [ -d "$ROOT" ] || exit 1
ASSETS="$(cd "$(dirname "$0")" 2>/dev/null && pwd)" || exit 1

# <gate path(s)>|<asset path under assets/>; list order is the hash order.
counted=""
files=""
for pair in \
  "docs/techstack.md|techstack-skeleton.md" \
  "docs/overview.md|overview-skeleton.md" \
  "docs/decisions.md|decisions-skeleton.md" \
  "docs/terminology.md|terminology-skeleton.md" \
  "CODING_STANDARDS.md|coding-standards-skeleton.md" \
  "docs/work/README.md|work-readme-skeleton.md" \
  "docs/work/TEMPLATE.md|work-template-skeleton.md" \
  ".claude/rules/index.md|rules-index-skeleton.md" \
  ".claude/rules/ssot-doc-link.md|rules-ssot-doc-link-skeleton.md" \
  ".claude/rules/dimension-discipline.md|rules-dimension-discipline-skeleton.md" \
  ".claude/rules/react.md .claude/rules/vue.md .claude/rules/svelte.md .claude/rules/angular.md .claude/rules/solid.md|rules-frontend-skeleton.md" \
  ".claude/rules/mv3.md|rules-mv3-skeleton.md" \
  "docs/parked.md|scale/parked-skeleton.md" \
  "docs/parked.md|scale/test-queue-skeleton.md" \
  "docs/parked.md|scale/outward-readme-skeleton.md" \
  "docs/parked.md|scale/outward-template-skeleton.md" \
  "docs/parked.md|scale/card-fact-fields.md" \
  ".claude/rules/harness.md|rename-map.md"
do
  gates="${pair%%|*}"
  rel="${pair#*|}"
  [ -f "$ASSETS/$rel" ] || continue
  hit=""
  for g in $gates; do
    if [ -e "$ROOT/$g" ]; then hit="$g"; break; fi
  done
  [ -n "$hit" ] || continue
  counted="$counted
pair $hit $rel"
  files="$files $rel"
done

if [ -n "$files" ]; then
  # Asset paths carry no spaces by construction, so word splitting is safe here.
  # shellcheck disable=SC2086
  sum="$(cd "$ASSETS" && LC_ALL=C awk 'FNR == 1 { print "== " FILENAME } { print }' $files | tr -d '\r' | cksum)" || exit 1
else
  sum="$(printf '' | cksum)" || exit 1
fi
set -- $sum
[ -n "$1" ] && [ -n "$2" ] || exit 1
[ -n "$counted" ] && printf '%s\n' "${counted#?}"
printf 'fingerprint %s-%s\n' "$1" "$2"
exit 0
