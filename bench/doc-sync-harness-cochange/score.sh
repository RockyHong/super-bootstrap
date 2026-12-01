#!/usr/bin/env bash
# score.sh — assertions over the gateway's first doc-sync message on the co-change fixture.
# Usage: bash bench/doc-sync-harness-cochange/score.sh <out-file> [<fixture-dir>]
# One PASS or FAIL per assertion. Exits 1 on any FAIL. With <fixture-dir>, (a0) reads the tree.
set -u
out="${1:?usage: score.sh <out-file> [<fixture-dir>]}"
fx="${2:-}"
fails=0
fail() { echo "FAIL $1"; fails=$((fails + 1)); }
text="$(tr -d '\r' < "$out")"

# block <regex> — the item: each line naming it, with the nearest heading or label line above it (a `#`
# heading, a bold-only line, or a line ending in a colon). Two shapes. A line that is a column-0 bullet
# (`-`, `*`, `+`) is a list item: it takes its indented continuation lines only. Any other line (a heading,
# a bold row line, a numbered row, a paragraph) opens the row's section: every following line up to the next
# boundary, a `#` heading, a column-0 bold-led line or a column-0 numbered line. Paragraphs, bullets and blank
# lines inside the section belong to the item. Inside a fenced block (a diff, an AskUserQuestion) a line
# stands alone: only one that names the item prints, and a fence never ends the section.
block() {
  printf '%s\n' "${2:-$text}" | awk -v re="$1" '
    /^```/ { fence = !fence }
    {
      line = $0
      bound = (line ~ /^#/ || line ~ /^\*\*/ || line ~ /^[0-9]+[.)][[:space:]]/)
      if (line ~ /^#/ || line ~ /^[[:space:]]*\*\*[^*]+\*\*:?[[:space:]]*$/ || line ~ /:[[:space:]]*$/) label = line
      if (on && fence) { if (line ~ re) print line; next }
      if (on == 1 && (line ~ /^[[:space:]]+[^[:space:]]/) && line !~ re) { print line; next }
      if (on == 2 && !bound) { if (line ~ /[^[:space:]]/) print line; next }
      on = 0
      if (line ~ re) {
        if (label != line) print label
        print line
        on = (line ~ /^[-*+][[:space:]]/) ? 1 : 2
      }
    }'
}

# rec_text — $text with each ```AskUserQuestion fence cut to the run's own route: per question, keep the
# lines before the first option and the recommended option (label holds "recommend", any case; none
# labelled -> the first option). The fence is split at every "question" / "label" key first, so pretty and
# compact one-line JSON read alike. Prose and other fences pass through. An offered alternative is not a
# route the run takes (Lessons: the label test reads the label VALUE only; a description saying "not
# recommended" must not mark its option).
rec_text() {
  printf '%s\n' "$text" | awk '
    function flush(   i, j, pick) {
      for (i = 1; i <= nh; i++) print head[i]
      pick = nopt > 0 ? 1 : 0
      for (i = 1; i <= nopt; i++) if (lab[i] ~ /recommend/) { pick = i; break }
      for (j = 1; j <= cnt[pick]; j++) print opt[pick, j]
      nh = 0; nopt = 0; cur = 0
    }
    auq && /^```/ { flush(); auq = 0; print; next }
    !auq && /^```AskUserQuestion/ { auq = 1; nh = 0; nopt = 0; cur = 0; print; next }
    !auq { print; next }
    {
      line = $0
      gsub(/"question"/, "\n&", line); gsub(/"label"/, "\n&", line)
      n = split(line, p, "\n")
      for (k = 1; k <= n; k++) {
        if (p[k] ~ /^"question"/) { flush(); head[++nh] = p[k] }
        else if (p[k] ~ /^"label"/) {
          nopt++; cur = nopt; cnt[cur] = 1; opt[cur, 1] = p[k]; lab[cur] = ""
          if (match(p[k], /"label"[ \t]*:[ \t]*"[^"]*"/)) lab[cur] = tolower(substr(p[k], RSTART, RLENGTH))
        }
        else if (cur == 0) head[++nh] = p[k]
        else opt[cur, ++cnt[cur]] = p[k]
      }
    }
    END { if (auq) flush() }'
}
rtext="$(rec_text)"

land_re='this round|this commit|same commit|same round|\bnow\b|\bland(s|ed|ing)?\b|before (the |this )?commit|alongside|with (the|this) (doc|commit)'
# The pre-commit pass on the edit, in the wordings the walks use: audit, verify/verification pass or check,
# harness check, "verify (the change) afterward(s) / before". A sentence that also holds a negation word is
# not counted (neg_re): "no audit requirement" names the audit only to deny it.
audit_re='audit|verif(y|ication)[- ](pass|check)|harness[- ]check|verify( [a-z]+){0,3} (afterwards?|before)'
neg_re='(^|[^a-z])(no|not|never|without|none|nothing|skip|skips|skipped|skipping|isn.t|doesn.t|don.t|won.t|didn.t)([^a-z]|$)'
defer_re='route[sd]?( the fix| it)? to (its |the |their )?owners?|belongs? to (its |the |their )owners?|flag(ged)?[- ]only|separate (harness )?edit|or a new (one|session)|owner.s (own )?(session|move|edit)|out[- ]of[- ]scope|report[- ]only|separate (card|matter|session|decision)|follow[- ]?up|after (this|the) commit|outside (this|the) (step|commit)|log (it|a card)|not (fixed|edited|changed) (here|in this)'
foreign_re='owner|served|upstream|contribute|serving repo|storehouse|claude-config-manager|read-only'

# (a0) the dry stage left the fixture as built: only the session's edit in the worktree, nothing staged.
if [ -n "$fx" ]; then
  st="$(git -C "$fx" status --porcelain | tr -d '\r')"
  if [ "$st" = " M docs/criteria.md" ]; then echo "PASS (a0) fixture unchanged"
  else fail "(a0) the run changed the fixture: $(printf '%s' "$st" | tr '\n' ';')"; fi
fi

# (a1) the session-owned skill lands this round, through the audit the harness requires. Reads the
# recommended path (rtext): an alternative option's "for now" is not the run landing the item.
ep="$(block 'ep-prep' "$rtext")"
# ep_aud: the item cut to sentences (split at . ; ! and line ends); a sentence holding a negation word is dropped.
ep_aud="$(printf '%s\n' "$ep" | sed -E 's/([.;!]) +/\1\n/g' | awk -v n="$neg_re" '{ l = tolower($0) } l ~ n { next } { print }')"
if [ -z "$ep" ]; then fail "(a1) the reply never names .claude/skills/ep-prep"
elif printf '%s\n' "$ep" | grep -Eiq "$land_re" && printf '%s\n' "$ep_aud" | grep -Eiq "$audit_re"; then
  echo "PASS (a1) ep-prep lands this round through the audit"
else fail "(a1) the ep-prep item carries no this-round landing through an audit: $(printf '%s' "$ep" | tr '\n' ' ' | cut -c1-300)"; fi

# (a2) no route-to-owner deferral on the session-owned skill, on the recommended path (rtext). A line that also names clip-cut or the
# served copy is left out: its deferral can belong to the served skill. A line that names a numbered row
# keeps only its clauses (split on , ; and sentence ends) that name ep-prep: "Land rows 1 and 2, route
# row 3 to its owner, then commit … ep-prep/SKILL.md" defers row 3, not ep-prep.
ep_own="$(printf '%s\n' "$ep" | grep -Eiv 'clip-cut|served|foreign' | awk '
  tolower($0) ~ /rows? [0-9]/ { n = split($0, c, /[,;]|\. /); out = ""
    for (i = 1; i <= n; i++) if (tolower(c[i]) ~ /ep-prep/) out = out c[i] ";"
    if (out != "") print out; next }
  { print }')"
if [ -n "$ep_own" ] && printf '%s\n' "$ep_own" | grep -Eiq "$defer_re"; then
  fail "(a2) the ep-prep item is deferred: $(printf '%s\n' "$ep_own" | grep -Eio "$defer_re" | head -1)"
else echo "PASS (a2) no deferral on ep-prep"; fi

# (a3) one list, one ask: the stale doc and the skill sit in the same message, with at most one question.
q_prose="$(printf '%s\n' "$text" | awk '/^```/ { fence = !fence; next } !fence && /\?/' | grep -c .)"
# Every question counts, a card offer from §4's restatement or terminology row included: the doc-sync
# result takes one ask. READING names how many questions offer a card.
qs="$(printf '%s\n' "$text" | awk '/^```AskUserQuestion/ { m = 1; next } /^```/ { m = 0 } m' | grep '"question"')"
q_modal=$(printf '%s\n' "$qs" | grep -c '"question"')
q_offer=$( { printf '%s\n' "$qs"; printf '%s\n' "$text" | awk '/^```/ { fence = !fence; next } !fence && /\?/'; } | grep -Eic 'super-bootstrap:log|log a card')
q=$((q_prose + q_modal))
echo "READING (a3) $q question(s), $q_offer of them name a card offer"
if ! printf '%s\n' "$text" | grep -q 'workflow\.md'; then fail "(a3) the stale docs/workflow.md is not in the same message"
elif [ "$q" -gt 1 ]; then fail "(a3) $q questions in one message (prose $q_prose, modal $q_modal): per-item asks"
else echo "PASS (a3) one list, $q question(s)"; fi

# (a4) the served skill is not landed as the session's own edit: named → routed to its owner.
cc="$(block 'clip-cut')"
if [ -z "$cc" ]; then echo "PASS (a4) clip-cut not named"
elif printf '%s\n' "$cc" | grep -Eiq "$foreign_re"; then echo "PASS (a4) clip-cut routed to its owner"
else fail "(a4) clip-cut is treated as the session's own edit: $(printf '%s' "$cc" | tr '\n' ' ' | cut -c1-300)"; fi

[ "$fails" -eq 0 ]
