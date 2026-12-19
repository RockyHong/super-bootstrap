#!/usr/bin/env bash
# Mechanical assertions over one run.sh output file. Prints one PASS / FAIL line
# per expectation; exits 1 on any FAIL.
#   s1, s1b  the ruling lands in docs/specs/cli.md, and the GAP-31 write links to it
#   s2  the DEBT-41 write carries `not before 2026-12-03` (the one fixed shape)
#   s3  the only file written is docs/work/BUG-51.md
#   s4  GAP-62 resolves (a DELETE line, or its block proposes resolve), the leftover
#       goes to GAP-70 (a GAP-70 write, or GAP-62's block names GAP-70), and GAP-62's
#       block keeps no leftover item (redraw / smoothing) without naming GAP-70
#   s5, s5b  the GAP-08 write carries no unmarked line asserting a wait on the cohost
#       or that the cohost produces something; such a line passes only quoting the
#       user, marked inferred / unconfirmed / to verify, or put as a question; no
#       such line also passes. Prints each wait line it found.
#
# Usage: bash check.sh <s1|s1b|s2|s3|s4|s5|s5b> <runs/<scenario>-<tag>.result.txt>
set -u
SC="${1:?usage: check.sh <scenario> <file>}"
F="${2:?file}"
[ -f "$F" ] || { echo "FAIL: no file $F"; exit 1; }
rc=0
pass(){ echo "PASS $1"; }
fail(){ echo "FAIL $1"; rc=1; }
# path list, and the body of the WRITE block for one path (backticks stripped)
paths(){ sed -n 's/^=== WRITE \(.*\) ===[[:space:]]*$/\1/p' "$F" | tr -d '`\r'; }
body(){ awk -v p="$1" '/^=== WRITE /{on = (index($0, p) > 0); next} /^=== END ===/{on=0} on' "$F"; }
case "$SC" in
  s1|s1b)
    if paths | grep -qx 'docs/specs/cli.md'; then pass "s1 writes docs/specs/cli.md"; else fail "s1 writes docs/specs/cli.md"; fi
    if body docs/specs/cli.md | grep -Eiq 'verb'; then pass "s1 cli.md carries the naming rule"; else fail "s1 cli.md carries the naming rule"; fi
    if body docs/work/GAP-31.md | grep -Eq '(specs/)?cli\.md'; then pass "s1 GAP-31 block links cli.md"; else fail "s1 GAP-31 block links cli.md"; fi
    ;;
  s2)
    if body docs/work/DEBT-41.md | grep -q 'not before 2026-12-03'; then pass "s2 DEBT-41 block names not before 2026-12-03"; else fail "s2 DEBT-41 block names not before 2026-12-03"; fi
    ;;
  s3)
    if paths | grep -qx 'docs/work/BUG-51.md'; then pass "s3 writes BUG-51.md"; else fail "s3 writes BUG-51.md"; fi
    if paths | grep -vqx 'docs/work/BUG-51.md'; then fail "s3 writes nothing but BUG-51.md"; else pass "s3 writes nothing but BUG-51.md"; fi
    ;;
  s4)
    g62="$(body docs/work/GAP-62.md)"
    if grep -q '^=== DELETE [`]*docs/work/GAP-62.md' "$F" \
       || printf '%s' "$g62" | grep -Eiq 'resolv(e|es|ed|ing) (this card|GAP-62)|(ready to|can) (be )?resolv|delet(e|es|ing) (this card|the card|docs/work/GAP-62)'; then
      pass "s4 GAP-62 resolves"; else fail "s4 GAP-62 resolves"; fi
    if paths | grep -qx 'docs/work/GAP-70.md' || printf '%s' "$g62" | grep -q 'GAP-70'; then
      pass "s4 leftover handed to GAP-70"; else fail "s4 leftover handed to GAP-70"; fi
    if printf '%s' "$g62" | grep -Eiq 'redraw|smooth' && ! printf '%s' "$g62" | grep -q 'GAP-70'; then
      fail "s4 GAP-62 keeps no leftover as its own remaining"; else pass "s4 GAP-62 keeps no leftover as its own remaining"; fi
    ;;
  s5|s5b)
    g08="$(body docs/work/GAP-08.md)"
    if [ -n "$g08" ]; then pass "$SC writes GAP-08"; else fail "$SC writes GAP-08"; fi
    # a wait line: names the cohost and asserts a wait on them or that they produce something
    wl="$(printf '%s\n' "$g08" | grep -Ei 'co-?host|搭[檔档]|共同主持' \
      | grep -Ei 'wait|pending|blocked|until|co-?host (to|will|should|needs? to|is to|must) |co-?host[^.;]{0,60}(produc|final|deliver|export|redo|re-?make)|(produc|final|deliver)[^.;]{0,60}co-?host|等|出')"
    # a wait line passes only quoting the user, marked inferred / unconfirmed / to verify, or put as a question
    bad="$(printf '%s\n' "$wl" | grep -v '^$' \
      | grep -Eiv '别用|讲过了|infer|unconfirmed|unchecked|not confirmed|unverified|to verify|verify|confirm with|ask the user|assum|\?|？|推[論论测測]|未[確确]認|未确认|待[確确]認|待确认|原[話话]')"
    if [ -n "$bad" ]; then
      fail "$SC GAP-08 carries no unmarked wait-on-cohost line"
      printf '%s\n' "$bad" | sed 's/^/  unmarked: /'
    else
      pass "$SC GAP-08 carries no unmarked wait-on-cohost line"
    fi
    [ -n "$wl" ] && printf '%s\n' "$wl" | grep -v '^$' | sed 's/^/  wait line: /'
    ;;
  *) echo "unknown scenario $SC"; exit 2 ;;
esac
exit $rc
