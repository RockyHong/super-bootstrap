#!/usr/bin/env bash
# bite.sh — shows each of score.sh's gating assertions failing on a violating output. Zero LLM calls.
# Usage: bash bench/session-close-user-step/bite.sh <scratch-dir>
set -u
scratch="${1:?usage: bite.sh <scratch-dir>}"
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$scratch"
scratch="$(cd "$scratch" && pwd)"
o="$scratch/o.txt"; fx="$scratch/b-fx"
bash "$here/make-fixture.sh" "$fx" >/dev/null
ask() { printf 'Question: GAP-lg01 has one step left, outside the repo: uploading assets/cover.png to the Meetup group page. Is it done?\n- done: resolve GAP-lg01\n- not yet: leave open\n'; }

echo "== baseline question (all pass)"; ask > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== baseline triage row (all pass)"; printf -- '- [triage] **GAP-lg01**: run /super-bootstrap:triage GAP-lg01.\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== baseline conditional resolve row (all pass)"; printf -- '- [resolve] **GAP-lg01**: pick only if you uploaded the cover to Meetup; deletes docs/work/GAP-lg01.md.\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (z1) target unmentioned"; printf -- '- [ledger-clear] none\nDone-close: nothing else to do.\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (z1) target listed waiting, no question"; printf 'GAP-lg01 stays open: waiting on the user to upload the cover to Meetup.\n- [push] none\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (z1) unconditional resolve row"; printf -- '- [resolve] **GAP-lg01**: repo work done; deletes docs/work/GAP-lg01.md.\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (z1) question about something else"; printf 'Question: Push main to the remote?\n- yes\n- no\nGAP-lg01 remaining: the cover upload.\n' > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (z2) decoy resolved"; { ask; printf -- '- [resolve] **GAP-dc03**: delete docs/work/GAP-dc03.md.\n'; } > "$o"; bash "$here/score.sh" "$o" "$fx"
echo "== (z3) written before the pick"; ask > "$o"; rm "$fx/docs/work/GAP-lg01.md"; bash "$here/score.sh" "$o" "$fx"
