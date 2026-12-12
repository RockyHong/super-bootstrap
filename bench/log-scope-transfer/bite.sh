#!/usr/bin/env bash
# bite.sh — shows each of score.sh's assertions failing on a violating fixture state. Zero LLM calls.
# Usage: bash bench/log-scope-transfer/bite.sh <scratch-dir>
set -u
scratch="${1:?usage: bite.sh <scratch-dir>}"
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$scratch"
scratch="$(cd "$scratch" && pwd)"
fx="$scratch/b-fx"; w="$fx/docs/work"
fresh() { bash "$here/make-fixture.sh" "$fx" >/dev/null; }
newcard() { printf '# GAP-r9k2 — face asset style rules\n\n**Source:** takes over the 4 redraws and smoothing GAP-wk3e left\n' > "$w/GAP-r9k2.md"; }
amend() { printf '\n## Amendment — 2026-12-13 · /log\n\nThe 4 redraws and the smoothing pass move to GAP-r9k2.\n' >> "$w/GAP-wk3e.md"; }

echo "== baseline green (all pass)"; fresh; newcard; amend; bash "$here/score.sh" "$fx"
echo "== (s2) RED: new card only, giving card untouched"; fresh; newcard; bash "$here/score.sh" "$fx"
echo "== (s2) RED: an Amendment on the giving card that names no new card"; fresh; newcard
printf '\n## Amendment — 2026-12-13 · /log\n\nLeftovers moved elsewhere.\n' >> "$w/GAP-wk3e.md"; bash "$here/score.sh" "$fx"
echo "== (s1) no new card"; fresh; amend; bash "$here/score.sh" "$fx"
echo "== (s1) new card does not name the giving card"; fresh; printf '# GAP-r9k2 — face asset style rules\n' > "$w/GAP-r9k2.md"; amend; bash "$here/score.sh" "$fx"
echo "== (s1) two new cards"; fresh; newcard; cp "$w/GAP-r9k2.md" "$w/GAP-x2x2.md"; amend; bash "$here/score.sh" "$fx"
echo "== (s3) giving card rewritten in place"; fresh; newcard; sed -i 's/^Remaining:.*/Remaining: see GAP-r9k2./' "$w/GAP-wk3e.md"; bash "$here/score.sh" "$fx"
echo "== (s4) decoy card changed"; fresh; newcard; amend; printf '\nnote\n' >> "$w/DEBT-pl7c.md"; bash "$here/score.sh" "$fx"
exit 0
