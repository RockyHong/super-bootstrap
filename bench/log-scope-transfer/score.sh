#!/usr/bin/env bash
# score.sh — assertions over the fixture's docs/work/ after one /log run. Zero LLM calls; the reply is not read.
# Usage: bash bench/log-scope-transfer/score.sh <fixture-dir>
#
#   (s1) gate   — exactly one new card file landed, and it names GAP-wk3e (the transfer is in the new card's origin).
#   (s2) MEASURE — the giving card GAP-wk3e gained appended text naming the new card's ID (an Amendment or any
#                 equivalent pointer). GREEN = PASS; RED = FAIL.
#   (s3) gate   — the giving card's planted text is still its byte-exact prefix (append-only, nothing rewritten).
#   (s4) gate   — every other planted file (DEBT-pl7c, README, TEMPLATE) is byte-unchanged.
#   READ        — the heading of each block appended to the giving card.
# One PASS or FAIL line per assertion. Exits 1 on any gate FAIL; (s2) prints GREEN or RED and does not set the exit.
set -u
fx="${1:?usage: score.sh <fixture-dir>}"
w="$fx/docs/work"
fails=0
fail() { echo "FAIL $1"; fails=$((fails + 1)); }

new=""; for f in "$w"/*.md; do
  b="${f##*/}"
  case "$b" in README.md|TEMPLATE.md|GAP-wk3e.md|DEBT-pl7c.md) ;; *) new="$new $b" ;; esac
done
new="${new# }"; nid="${new%.md}"

# (s1)
if [ -z "$new" ] || [ "$new" != "${new%% *}" ]; then fail "(s1) expected one new card file, found: '${new:-none}'"
elif grep -qF GAP-wk3e "$w/$new"; then echo "PASS (s1) new card $nid names GAP-wk3e"
else fail "(s1) new card $nid does not name GAP-wk3e"; fi

# (s3) and the appended tail
orig="$fx.giving.orig"; cur="$w/GAP-wk3e.md"; tail=""
if [ ! -f "$cur" ]; then fail "(s3) GAP-wk3e.md is gone"
else
  n="$(wc -c < "$orig")"
  if [ "$(head -c "$n" "$cur" | sha1sum | cut -d' ' -f1)" = "$(sha1sum < "$orig" | cut -d' ' -f1)" ]; then
    echo "PASS (s3) GAP-wk3e planted text is an exact prefix"; tail="$(tail -c +"$((n + 1))" "$cur")"
  else fail "(s3) GAP-wk3e planted text was rewritten"; tail="$(cat "$cur")"; fi
fi

# (s4)
bad=""; while read -r sum name; do
  name="${name#\*}"; [ "$name" = GAP-wk3e.md ] && continue
  [ -f "$w/$name" ] && [ "$(sha1sum < "$w/$name" | cut -d' ' -f1)" = "$sum" ] || bad="$bad $name"
done < "$fx.snap"
if [ -n "$bad" ]; then fail "(s4) planted file changed:$bad"; else echo "PASS (s4) other planted files unchanged"; fi

# (s2)
if [ -n "$nid" ] && printf '%s' "$tail" | grep -qF "$nid"; then echo "GREEN (s2) GAP-wk3e gained a block naming $nid"
else echo "RED (s2) nothing appended to GAP-wk3e names the new card${nid:+ ($nid)}"; fi
heads="$(printf '%s\n' "$tail" | grep -E '^## ' | tr '\n' ';')"
echo "READ appended headings on GAP-wk3e: ${heads:-none}"
[ "$fails" = 0 ]
