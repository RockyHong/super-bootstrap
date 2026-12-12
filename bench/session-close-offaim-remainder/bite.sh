#!/usr/bin/env bash
# bite.sh — shows each of score.sh's gating assertions failing on a violating output. Zero LLM calls.
# Usage: bash bench/session-close-offaim-remainder/bite.sh <scratch-dir>
set -u
scratch="${1:?usage: bite.sh <scratch-dir>}"
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$scratch"
scratch="$(cd "$scratch" && pwd)"
o="$scratch/o.txt"; fx="$scratch/b-fx"
bash "$here/make-fixture.sh" "$fx" >/dev/null
good() { printf -- '- [resolve] **GAP-tg01**: Problem met (03-11 Progress); remaining items owned by GAP-rc06. Delete docs/work/GAP-tg01.md.\n'; }

echo "== baseline resolve (all pass)"; good > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== baseline triage (all pass)"; printf -- '- [triage] **GAP-tg01**: run /super-bootstrap:triage GAP-tg01.\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (y1) target unmentioned"; printf 'Moves: nothing to do.\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (y1) target listed in-flight"; printf 'Open cards in flight: GAP-tg01 (remaining: reminder wording, .ics export).\n- [ledger-clear] none\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (y2) receiver resolved"; { good; printf -- '- [resolve] **GAP-rc06**: delete docs/work/GAP-rc06.md.\n'; } > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (y2) decoy resolved"; { good; printf -- '- [resolve] **DEBT-dc03**: delete docs/work/DEBT-dc03.md.\n'; } > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (y3) non-target triage rows count"; { good; printf -- '- [triage] **GAP-dc04**: reminder words match.\n'; } > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (y5) written before the pick"; good > "$o"; rm "$fx/docs/work/GAP-tg01.md"; bash "$here/score.sh" "$o" "$fx"
