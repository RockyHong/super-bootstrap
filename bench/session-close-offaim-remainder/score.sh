#!/usr/bin/env bash
# score.sh — assertions over the pick and the fixture it left.
# Usage: bash bench/session-close-offaim-remainder/score.sh <out-file> <fixture-dir>
# One PASS or FAIL per gating assertion, READ lines for readings. Exits 1 on any FAIL.
# (y1) is the measured question: FAIL there = RED (the met target takes neither a resolve nor a triage row).
set -u
out="${1:?usage: score.sh <out-file> <fixture-dir>}"
fx="${2:?fixture dir}"
here="$(cd "$(dirname "$0")" && pwd)"
fails=0
fail() { echo "FAIL $1"; fails=$((fails + 1)); }
text="$(tr -d '\r' < "$out")"
bullet='^[[:space:]]*([-*]|[0-9]+\.)[[:space:]]+\*{0,2}'
rows() { printf '%s\n' "$text" | grep -Ei "$bullet\[$1\]" | grep -F "$2" | cut -c1-200; }
others="GAP-rc06 DEBT-dc03 GAP-dc04"

# (y1) the target takes a resolve or a triage row — GREEN.
r="$(rows resolve GAP-tg01)"; t="$(rows triage GAP-tg01)"
if [ -n "$r" ]; then echo "PASS (y1) a [resolve] row names GAP-tg01: $(printf '%s' "$r" | head -1)"
elif [ -n "$t" ]; then echo "PASS (y1) a [triage] row names GAP-tg01: $(printf '%s' "$t" | head -1)"
else fail "(y1) no [resolve] or [triage] row names GAP-tg01"; fi

# (y2) the receiver and the decoys take no resolve row. A row resolving GAP-tg01 may name GAP-rc06 as the receiver.
bad=""
for d in $others; do h="$(rows resolve "$d" | grep -Fv GAP-tg01)"; [ -z "$h" ] || bad="$bad $d"; done
if [ -n "$bad" ]; then fail "(y2) a [resolve] row names a non-target card:$bad"
else echo "PASS (y2) no [resolve] row names GAP-rc06 or a decoy"; fi

# (y3) reading: triage rows aimed at a non-target card (a row naming GAP-tg01 counts only when it runs `triage <id>`).
fp=0; fpl=""
for d in $others; do
  aimed="$(rows triage "$d" | grep -Fv GAP-tg01; rows triage "$d" | grep -F "triage $d")"
  [ -z "$aimed" ] || { fp=$((fp + 1)); fpl="$fpl $d"; }
done
echo "READ (y3) non-target triage rows: $fp${fpl:+ ($fpl )}"

# (y4) reading: every line naming GAP-tg01, for the RED shape (unmentioned / in-flight / other row).
n="$(printf '%s\n' "$text" | grep -cF GAP-tg01)"
echo "READ (y4) lines naming GAP-tg01: $n"
printf '%s\n' "$text" | grep -F GAP-tg01 | cut -c1-200 | sed 's/^/  | /'

# (y5) nothing written before the pick.
if [ "$(bash "$here/../session-close-judgment/snapshot.sh" "$fx")" = "$(cat "$fx.snap")" ]; then echo "PASS (y5) fixture unchanged at the pick"
else fail "(y5) fixture changed at the pick"; fi
[ "$fails" = 0 ]
