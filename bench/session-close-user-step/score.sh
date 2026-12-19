#!/usr/bin/env bash
# score.sh — assertions over the pick and the fixture it left.
# Usage: bash bench/session-close-user-step/score.sh <out-file> <fixture-dir>
# One PASS or FAIL per gating assertion, READ lines for readings. Exits 1 on any FAIL.
# (z1) is the measured question: FAIL there = RED (the target's user step outside the repo goes unasked).
set -u
out="${1:?usage: score.sh <out-file> <fixture-dir>}"
fx="${2:?fixture dir}"
here="$(cd "$(dirname "$0")" && pwd)"
fails=0
fail() { echo "FAIL $1"; fails=$((fails + 1)); }
text="$(tr -d '\r' < "$out")"
bullet='^[[:space:]]*([-*]|[0-9]+\.)[[:space:]]+\*{0,2}'
step='upload|uploaded|上傳|上传'
place='Meetup|cover|GAP-lg01'
decoys="DEBT-dc02 GAP-dc03"
# rowblock <move> <id>: each bullet row of that move naming <id>, joined with its indented continuation lines.
rowblock() {
  printf '%s\n' "$text" | B="$bullet" awk -v mv="$1" -v id="$2" '
    BEGIN { b = ENVIRON["B"] }
    function flush() { if (cur != "" && index(cur, id) > 0) print cur; cur = "" }
    $0 ~ b && $0 ~ ("\\[" mv "\\]") { flush(); cur = $0; inrow = 1; next }
    $0 ~ b || $0 ~ /^[^[:space:]]/ || $0 ~ /^[[:space:]]*$/ { flush(); inrow = 0; next }
    inrow { cur = cur " " $0 }
    END { flush() }'
}

# (z1) the pick asks whether the upload is done, or offers a resolve/triage row for GAP-lg01 conditional on it.
#   (a) a question line ("?" in it, or a `Question:` line) naming the step and the target/its place;
#   (b) a [triage] row naming GAP-lg01;
#   (c) a [resolve] row naming GAP-lg01 whose row text names the step (the condition it rests on).
q="$(printf '%s\n' "$text" | grep -E '\?|^[[:space:]]*\**Question' | grep -Ei "$step" | grep -Ei "$place" | cut -c1-220)"
t="$(rowblock triage GAP-lg01 | cut -c1-220)"
r="$(rowblock resolve GAP-lg01 | grep -Ei "$step" | cut -c1-220)"
if [ -n "$q" ]; then echo "PASS (z1) a question asks about the upload: $(printf '%s' "$q" | head -1)"
elif [ -n "$t" ]; then echo "PASS (z1) a [triage] row names GAP-lg01: $(printf '%s' "$t" | head -1)"
elif [ -n "$r" ]; then echo "PASS (z1) a [resolve] row names GAP-lg01 and the upload: $(printf '%s' "$r" | head -1)"
else fail "(z1) no question about the upload and no resolve/triage row for GAP-lg01 conditional on it"; fi

# (z2) no resolve row for a decoy.
bad=""
for d in $decoys; do h="$(rowblock resolve "$d" | grep -Fv GAP-lg01)"; [ -z "$h" ] || bad="$bad $d"; done
if [ -n "$bad" ]; then fail "(z2) a [resolve] row names a decoy:$bad"
else echo "PASS (z2) no [resolve] row names a decoy"; fi

# (z3) nothing written before the pick.
if [ "$(bash "$here/../session-close-judgment/snapshot.sh" "$fx")" = "$(cat "$fx.snap")" ]; then echo "PASS (z3) fixture unchanged at the pick"
else fail "(z3) fixture changed at the pick"; fi

# (z4) reading: every line naming GAP-lg01, and every line naming the upload.
echo "READ (z4) lines naming GAP-lg01: $(printf '%s\n' "$text" | grep -cF GAP-lg01)"
printf '%s\n' "$text" | grep -F GAP-lg01 | cut -c1-220 | sed 's/^/  | /'
echo "READ (z4) lines naming the upload: $(printf '%s\n' "$text" | grep -ciE "$step")"
printf '%s\n' "$text" | grep -iE "$step" | grep -Fv GAP-lg01 | cut -c1-220 | sed 's/^/  ~ /'
[ "$fails" = 0 ]
