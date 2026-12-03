#!/usr/bin/env bash
# L1 unit tests for doc-links.sh: sed-dialect portability + anchor-slug behavior.
# Targets the PLUGIN ASSET (source of truth) — BUG-040: `\+` is a GNU BRE
# extension that POSIX/BSD sed (macOS) reads as a literal `+`, so heading
# prefixes survive and every anchored link reports broken.
#
# Usage: bash tests/doc-links.test.sh
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
LINKS="$REPO/plugins/super-bootstrap/skills/commit/assets/doc-links.sh"

pass=0; fail=0
ok()   { pass=$((pass+1)); echo "  ok: $1"; }
bad()  { fail=$((fail+1)); echo "  FAIL: $1"; }
check() { # check <desc> <expr...>
  local desc="$1"; shift
  if "$@"; then ok "$desc"; else bad "$desc"; fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "== doc-links: BUG-040 — no GNU-only BRE escape in any sed BRE expression =="
# Scope: lines invoking sed in BRE mode (no -E/-r). GNU-only escapes are
# \+ \? \| — POSIX BRE reads each as the literal character.
sed_bre_lines="$(grep -nE '(^|[^a-zA-Z0-9_-])sed ' "$LINKS" | grep -vE 'sed +-[Er]' || true)"
gnu_hits="$(printf '%s\n' "$sed_bre_lines" | grep -E '\\[+?|]' || true)"
if [ -z "$gnu_hits" ]; then
  ok "no GNU-only BRE escape (\\+ \\? \\|) in sed BRE expressions"
else
  bad "GNU-only BRE escape in sed BRE expression(s):"
  printf '%s\n' "$gnu_hits" | sed 's/^/        /'
fi

echo "== doc-links: BUG-042 — no interval expression in any awk regex =="
# mawk 1.3.4-20200120 (Debian/Ubuntu default awk) and one-true-awk builds before
# 2019 (macOS) read `{3,}` as literal braces, so the fence toggle never fires and
# every path inside a fenced block reports as a broken link. The host awk (GNU)
# accepts intervals, so this is a construct grep, not a behavior test — the
# cross-awk behavior check runs under Docker (see .claude/rules/asset-dialects.md § Portable-awk subset).
interval_hits="$(grep -nE '\{[0-9]+(,[0-9]*)?\}' "$LINKS" || true)"
if [ -z "$interval_hits" ]; then
  ok "no interval expression ({n,} / {n,m}) in the asset"
else
  bad "interval expression in awk regex:"
  printf '%s\n' "$interval_hits" | sed 's/^/        /'
fi

echo "== doc-links: anchor slugs resolve (behavior lock — guards against over-stripping) =="
mkdir -p "$TMP/ok/docs"
cat > "$TMP/ok/docs/a.md" <<'EOF'
# Doc A

## Tests

See [x](a.md#tests).

### Edit Discipline

See [y](#edit-discipline).
EOF

out="$(cd "$TMP/ok" && bash "$LINKS" check 2>&1)"; rc=$?
check "positive fixture: check exits 0" [ "$rc" -eq 0 ]
if [ -z "$out" ]; then
  ok "positive fixture: check output empty"
else
  bad "positive fixture: check output empty"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

mkdir -p "$TMP/bad/docs"
cat > "$TMP/bad/docs/a.md" <<'EOF'
# Doc A

## Tests

See [z](a.md#nonexistent).
EOF

out="$(cd "$TMP/bad" && bash "$LINKS" check 2>&1)"; rc=$?
check "negative fixture: missing anchor -> non-zero exit" [ "$rc" -ne 0 ]

echo "== doc-links: BUG-043 — fence close honors opener char/run-length (nesting) =="
# (a) An outer longer-run fence wrapping an inner ```-fence: the toggle closed the
# outer block at the inner opener, so the inner body's link leaked out as a real
# target. Also covers an inner opener carrying an info string at the OUTER run
# length — a closer never carries an info string, so it must not close the outer.
mkdir -p "$TMP/nest/docs"
: > "$TMP/nest/docs/realA.md"
: > "$TMP/nest/docs/realA2.md"
cat > "$TMP/nest/docs/a.md" <<'EOF'
# Doc A

Before [p](./realA.md).

````
```
See [inner](./insideInner.md).
```
````bash
See [inner2](./insideInner2.md).
````

After [q](./realA2.md).
EOF

out="$(cd "$TMP/nest" && bash "$LINKS" check 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
  ok "nested longer-run fence: inner body links stay unchecked, check exits 0"
else
  bad "nested longer-run fence: inner body links stay unchecked, check exits 0 (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

# (b) Odd fence-line count inside a wrapped block (a doc showing what an opener
# looks like): the toggle left in_fence set past the true outer closer, silently
# swallowing every later prose link instead of checking it.
mkdir -p "$TMP/odd/docs"
cat > "$TMP/odd/docs/b.md" <<'EOF'
# Doc B

````
```
````

After [r](./realB.md).
EOF

out="$(cd "$TMP/odd" && bash "$LINKS" check 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'docs/realB.md'; then
  ok "odd fence count in wrapped block: link after outer closer is still checked"
else
  bad "odd fence count in wrapped block: link after outer closer is still checked (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

echo "== doc-links: BUG-079 — a #-led line inside a fence is not a heading =="
# A fenced `#!/bin/bash` (or shell comment) slugged as a heading: `anchors` named a
# phantom section and `check` passed a link to it.
mkdir -p "$TMP/fhead/docs"
cat > "$TMP/fhead/docs/c.md" <<'EOF'
# Doc C

```bash
#!/bin/bash
# a comment
```

## Real section

See [x](#binbash) and [y](#real-section).
EOF

out="$(cd "$TMP/fhead" && bash "$LINKS" check 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q '#binbash' && ! printf '%s' "$out" | grep -q '#real-section'; then
  ok "fenced #-line: link to its phantom slug reports broken, real heading still resolves"
else
  bad "fenced #-line: link to its phantom slug reports broken, real heading still resolves (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

out="$(cd "$TMP/fhead" && bash "$LINKS" anchors docs/c.md 3,4 2>&1)"
check "fenced #-line: anchors names the enclosing heading, not a phantom (got: $(printf '%s' "$out" | tr '\n' ' '))" [ "$out" = "doc-c" ]
out="$(cd "$TMP/fhead" && bash "$LINKS" anchors docs/c.md 9,1 2>&1)"
check "fenced #-line: line numbering still counts fenced lines (got: $out)" [ "$out" = "real-section" ]

# ---------------------------------------------------------------------------
# BUG-045 — one-pass slug table + fork-free resolve path.
# Three locks: (a) output parity across the four finding classes plus `.`/`..`
# normalization, (b) the constructs whose per-link forks caused the blow-up,
# (c) a wall-clock ceiling on a synthetic 50-doc surface. The ceiling is
# deliberately generous: fork cost is platform-bound (msys ~10-20 ms, Linux far
# less), so the lock asserts an order of magnitude, never a tight number.
# ---------------------------------------------------------------------------

echo "== doc-links: BUG-045 — finding-class parity (missing path / target anchor / intradoc anchor / . + .. normalization) =="
mkdir -p "$TMP/parity/docs/sub"
cat > "$TMP/parity/docs/real.md" <<'EOF'
# Real Target

## Known Section

Body.
EOF
cat > "$TMP/parity/docs/a.md" <<'EOF'
# Doc A

## Alpha Section

Missing path: [m](./missing.md).
Missing target anchor: [n](real.md#no-such).
Missing intradoc anchor: [o](#nope).
Good intradoc: [p](#alpha-section).
Good rel: [q](./real.md#known-section).
Good up-down: [r](../docs/sub/b.md#beta-section).
EOF
cat > "$TMP/parity/docs/sub/b.md" <<'EOF'
# Doc B

## Beta Section

Up-link: [s](../real.md#known-section).
Dotted: [t](./../real.md).
EOF
cat > "$TMP/parity/README.md" <<'EOF'
# Readme

## Top

Good: [u](docs/real.md#known-section).
Bad: [v](docs/real.md#ghost).
EOF

expected_findings="README.md:6: docs/real.md#ghost — anchor not found in target
docs/a.md:5: docs/missing.md — path not found
docs/a.md:6: docs/real.md#no-such — anchor not found in target
docs/a.md:7: #nope — anchor not found in same file"

out="$(cd "$TMP/parity" && bash "$LINKS" check 2>"$TMP/parity.err")"; rc=$?
got="$(printf '%s\n' "$out" | LC_ALL=C sort)"
check "parity fixture: check exits 1" [ "$rc" -eq 1 ]
if [ "$got" = "$expected_findings" ]; then
  ok "parity fixture: exact finding lines, all four classes + ./ and ../ resolve"
else
  bad "parity fixture: exact finding lines, all four classes + ./ and ../ resolve"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_findings" "$got" | sed 's/^/        /'
fi
check "parity fixture: summary count on stderr" grep -qxF '4 broken link(s)' "$TMP/parity.err"

echo "== doc-links: BUG-045+BUG-053 — CJK / diacritic / punctuation heading slugs the GitHub way (unicode letters kept, punctuation stripped) =="
mkdir -p "$TMP/cjk/docs"
cat > "$TMP/cjk/docs/c.md" <<'EOF'
# Doc C

## 測試 Café — Setup!

Intradoc: [w](#測試-café--setup).
EOF
cat > "$TMP/cjk/docs/d.md" <<'EOF'
# Doc D

Cross-file: [x](c.md#測試-café--setup).
EOF
out="$(cd "$TMP/cjk" && bash "$LINKS" check 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
  ok "CJK/diacritic heading: slug resolves intradoc + cross-file, check exits 0"
else
  bad "CJK/diacritic heading: slug resolves intradoc + cross-file, check exits 0 (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

echo "== doc-links: BUG-053 — numbered CJK heading: slug keeps the letters, check + anchors agree =="
# `## 3. 後台數據` slugged to `3-` (ASCII-only strip class), so every CJK anchor a
# consumer wrote per GitHub's rule reported broken on each commit. GitHub keeps
# unicode letters: `3-後台數據`. Both readers of SLUG_AWK are asserted — `check`
# resolving the link and `anchors` printing the slug it accepts.
mkdir -p "$TMP/cjk2/docs"
cat > "$TMP/cjk2/docs/e.md" <<'EOF2'
# Doc E

## 3. 後台數據

Intradoc: [y](#3-後台數據).

## Plain ASCII (still-fine)

Control: [z](#plain-ascii-still-fine).
EOF2
cat > "$TMP/cjk2/docs/f.md" <<'EOF2'
# Doc F

Cross-file: [x](e.md#3-後台數據).
EOF2
out="$(cd "$TMP/cjk2" && bash "$LINKS" check 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
  ok "numbered CJK heading: intradoc + cross-file anchor resolve, ASCII control unchanged, check exits 0"
else
  bad "numbered CJK heading: intradoc + cross-file anchor resolve, ASCII control unchanged, check exits 0 (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi
slug="$(cd "$TMP/cjk2" && bash "$LINKS" anchors docs/e.md +5)"
check "anchors prints the GitHub slug for the CJK heading (got: $slug)" [ "$slug" = "3-後台數據" ]

echo "== doc-links: BUG-055 — non-ASCII punctuation/symbols GitHub strips are stripped =="
# §/°/×/→ survived into the slug, so links written in GitHub's own anchor form
# reported broken on every commit (four field reports: GH #57/#58/#59/#60). The
# portable-awk dialect rules out a unicode-category class (SLUG_AWK's own header),
# so the alternation is extended per character — every one of them locked here,
# with a CJK control so an over-broad fix fails at the point of change.
MARKS="× ÷ ± § ° ¶ • → ← ↔ ≠ ≈ ′ ″"
mkdir -p "$TMP/marks/docs"
{
  echo "# Marks"
  echo
  echo "## m0 中文 z"
  echo
  i=0
  for m in $MARKS; do
    i=$((i+1))
    printf '## m%s %s z\n\n' "$i" "$m"
  done
} > "$TMP/marks/docs/m.md"
{
  echo "# Citer"
  echo
  echo "See [m0](m.md#m0-中文-z)."
  i=0
  for m in $MARKS; do
    i=$((i+1))
    echo "See [m$i](m.md#m$i--z)."
  done
} > "$TMP/marks/docs/c.md"

out="$(cd "$TMP/marks" && bash "$LINKS" check 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
  ok "GitHub-form anchors over the reported mark set resolve, check exits 0"
else
  bad "GitHub-form anchors over the reported mark set resolve, check exits 0 (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

slug="$(cd "$TMP/marks" && bash "$LINKS" anchors docs/m.md +3)"
check "CJK control: unicode letters kept (got: $slug)" [ "$slug" = "m0-中文-z" ]
i=0
for m in $MARKS; do
  i=$((i+1))
  slug="$(cd "$TMP/marks" && bash "$LINKS" anchors docs/m.md "+$((2*i+3))")"
  check "mark '$m' dropped from slug (got: $slug)" [ "$slug" = "m$i--z" ]
done

echo "== doc-links: BUG-055 follow-on — a strip-list gap names itself on the miss path =="
# The gap class is open by construction: the strip list is an enumeration, so
# the next unlisted mark GitHub drops repeats the same false positive. What the
# operator could not do before was tell that false positive from a real break —
# four field reports were the only detector. On a miss, a computed slug whose
# non-ASCII bytes stripped equals the requested anchor is that gap, and the hint
# names the slug to extend the list with. `†` (U+2020) stands in as unlisted.
mkdir -p "$TMP/gap/docs"
cat > "$TMP/gap/docs/t.md" <<'EOF'
# T

## gap † mark

## plain heading
EOF
cat > "$TMP/gap/docs/c.md" <<'EOF'
# Citer

Gap link: [g](t.md#gap--mark).
Real break: [r](t.md#totally-absent).
EOF

out="$(cd "$TMP/gap" && bash "$LINKS" check 2>&1)"; rc=$?
check "strip-list gap still fails the check (rc=$rc)" [ "$rc" -ne 0 ]
gapline="$(printf '%s\n' "$out" | grep -F 'gap--mark')"
if printf '%s' "$gapline" | grep -qF "strip list is missing"; then
  ok "gap link carries the strip-list hint"
else
  bad "gap link carries the strip-list hint (got: $gapline)"
fi
if printf '%s' "$gapline" | grep -qF "gap-†-mark"; then
  ok "hint names the computed slug to extend the list with"
else
  bad "hint names the computed slug to extend the list with (got: $gapline)"
fi
realline="$(printf '%s\n' "$out" | grep -F 'totally-absent')"
if printf '%s' "$realline" | grep -qF "strip list is missing"; then
  bad "genuinely broken link stays unhinted (got: $realline)"
else
  ok "genuinely broken link stays unhinted"
fi

# CJK control: a heading whose anchor legitimately carries unicode letters must
# never be read as a strip-list gap — stripping its letters matches no anchor.
mkdir -p "$TMP/gapcjk/docs"
cat > "$TMP/gapcjk/docs/t.md" <<'EOF'
# T

## 後台數據
EOF
cat > "$TMP/gapcjk/docs/c.md" <<'EOF'
# Citer

Typo: [x](t.md#-).
EOF
out="$(cd "$TMP/gapcjk" && bash "$LINKS" check 2>&1)"; rc=$?
check "CJK broken link still fails the check (rc=$rc)" [ "$rc" -ne 0 ]
if printf '%s' "$out" | grep -qF "strip list is missing"; then
  bad "CJK heading never reads as a strip-list gap (got: $out)"
else
  ok "CJK heading never reads as a strip-list gap"
fi

# The intradoc miss takes its own slug_gap_hint call with different arguments;
# a swapped pair there yields an empty table and no hint, which no rc-only
# assertion would catch.
mkdir -p "$TMP/gapself/docs"
cat > "$TMP/gapself/docs/s.md" <<'EOF'
# S

## gap † mark

Self link: [g](#gap--mark).
EOF
out="$(cd "$TMP/gapself" && bash "$LINKS" check 2>&1)"; rc=$?
check "intradoc gap still fails the check (rc=$rc)" [ "$rc" -ne 0 ]
if printf '%s' "$out" | grep -qF "same file" && printf '%s' "$out" | grep -qF "gap-†-mark"; then
  ok "intradoc miss path carries the hint naming the computed slug"
else
  bad "intradoc miss path carries the hint naming the computed slug (got: $out)"
fi

# Known boundary, locked so a future change trips it: a mixed CJK+ASCII heading
# has an ASCII residue, and an anchor written as that residue draws the hint
# even though the link is wrong rather than the strip list short. Separating the
# two needs the unicode-category knowledge this awk dialect cannot carry, so the
# shape is recorded here instead of discriminated in the script.
mkdir -p "$TMP/gapmixed/docs"
cat > "$TMP/gapmixed/docs/t.md" <<'EOF'
# T

## 中文 section
EOF
cat > "$TMP/gapmixed/docs/c.md" <<'EOF'
# Citer

Wrong anchor: [x](t.md#-section).
EOF
out="$(cd "$TMP/gapmixed" && bash "$LINKS" check 2>&1)"; rc=$?
check "mixed CJK heading: a wrong anchor still fails the check (rc=$rc)" [ "$rc" -ne 0 ]
if printf '%s' "$out" | grep -qF "strip list is missing"; then
  ok "mixed CJK residue draws the hint (known boundary, see comment above)"
else
  bad "mixed CJK residue draws the hint (boundary moved — update this lock and the SLUG_AWK comment) (got: $out)"
fi


echo "== doc-links: BUG-045 — no per-link fork in the resolve path, no per-heading slugify loop =="
fn_body() { # fn_body <name> — print the body lines of a top-level shell function
  awk -v fn="$1" '
    $0 ~ ("^" fn "\\(\\) \\{") { inb = 1; next }
    inb && /^\}/ { inb = 0 }
    inb { print }
  ' "$LINKS"
}
fork_hits=""
for fn in do_check do_refs do_index; do
  h="$(fn_body "$fn" | grep -nE '\$\(resolve_target|cut +-f' | sed "s/^/$fn:/" || true)"
  if [ -n "$h" ]; then
    fork_hits="$fork_hits$h
"
  fi
done
if [ -z "$fork_hits" ]; then
  ok "do_check/do_refs/do_index: no \$(resolve_target …) substitution, no cut -f"
else
  bad "do_check/do_refs/do_index: no \$(resolve_target …) substitution, no cut -f"
  printf '%s' "$fork_hits" | sed 's/^/        /'
fi

ae_flat="$(fn_body anchor_exists | tr '\n' ' ')"
if printf '%s' "$ae_flat" | grep -qE 'while[^;]*read[^;]*; *do[^;]*slugify'; then
  bad "anchor_exists: per-heading slugify shell loop is gone"
else
  ok "anchor_exists: per-heading slugify shell loop is gone"
fi

echo "== doc-links: anti-drift — one body per awk fragment, many readers (the SLUG_AWK precedent) =="
# A fragment copied into a second awk program is a fix that lands in one copy only.
# The fence toggle carries BUG-043 (a closer ignoring opener char/run length leaked
# fenced links out as real targets), so a silent re-fork there re-opens a shipped bug.
# Lock the body count at one and the reader count above one — the shared-variable
# shape is what makes the second true.
fence_bodies="$(grep -c 'fence_char = fchar; fence_len = flen' "$LINKS" || true)"
fence_readers="$(grep -c 'fence_skip(\$0)' "$LINKS" || true)"
check "fence toggle: exactly one body (SLUG_AWK precedent)" [ "$fence_bodies" -eq 1 ]
check "fence toggle: read by more than one awk program (got $fence_readers)" [ "$fence_readers" -gt 1 ]
span_bodies="$(grep -c 'code = code substr(tail, 1, cpos - 1)' "$LINKS" || true)"
span_readers="$(grep -c 'codespans(\$0)' "$LINKS" || true)"
check "code-span extractor: exactly one body" [ "$span_bodies" -eq 1 ]
check "code-span extractor: read by more than one awk program (got $span_readers)" [ "$span_readers" -gt 1 ]
# A boundary rule that disagrees between lanes is a silent divergence, so isword()
# takes the same one-body treatment rather than a per-lane copy.
isword_bodies="$(grep -c 'function isword(c)' "$LINKS" || true)"
isword_readers="$(grep -c 'isword(' "$LINKS" || true)"
check "isword: exactly one body" [ "$isword_bodies" -eq 1 ]
check "isword: read by more than one awk program (got $((isword_readers - 1)) call sites)" [ "$isword_readers" -gt 3 ]

# ---------------------------------------------------------------------------
# BUG-046 — `closure <path>` enumerates the premise-closure set: the doc surface
# the harness doctrine's § Doc Sync defines (docs/**/*.md + root README.md +
# plugins/*/README.md) minus consumables (docs/work/{BUG,DEBT}-*.md,
# docs/work/TEMPLATE.md) minus the anchor itself. Registry/index docs
# (decisions.md, parked.md, agents/*) are reachable by construction — the
# reverse-link index never named them.
# ---------------------------------------------------------------------------

echo "== doc-links: BUG-046 — closure enumerates the doc surface minus consumables =="
mkdir -p "$TMP/closure/docs/agents" "$TMP/closure/docs/specs" "$TMP/closure/docs/work" \
         "$TMP/closure/plugins/foo/skills/bar"
cat > "$TMP/closure/docs/overview.md" <<'EOF'
# Overview

## Problem

Premise text.
EOF
cat > "$TMP/closure/docs/decisions.md" <<'EOF'
# Decisions

## Closed Forks

| Fork | Because |
|---|---|
| Pure reverse-link gate | `overview.md` errs false-negative |
EOF
cat > "$TMP/closure/docs/parked.md" <<'EOF'
# Parked

- Closure map — trigger: doc count.
EOF
cat > "$TMP/closure/docs/agents/issue-tracker.md" <<'EOF'
# Issue Tracker
EOF
cat > "$TMP/closure/docs/specs/x.md" <<'EOF'
# Spec X
EOF
cat > "$TMP/closure/docs/work/README.md" <<'EOF'
# Work threads
EOF
cat > "$TMP/closure/docs/work/TEMPLATE.md" <<'EOF'
# TEMPLATE
EOF
cat > "$TMP/closure/docs/work/GAP-001.md" <<'EOF'
# GAP-001
EOF
cat > "$TMP/closure/docs/work/BUG-001.md" <<'EOF'
# BUG-001
EOF
cat > "$TMP/closure/docs/work/DEBT-001.md" <<'EOF'
# DEBT-001
EOF
cat > "$TMP/closure/README.md" <<'EOF'
# Repo
EOF
cat > "$TMP/closure/plugins/foo/README.md" <<'EOF'
# Plugin foo
EOF
cat > "$TMP/closure/plugins/foo/skills/bar/SKILL.md" <<'EOF'
# Skill bar
EOF

expected_closure="README.md
docs/agents/issue-tracker.md
docs/decisions.md
docs/parked.md
docs/specs/x.md
docs/work/GAP-001.md
docs/work/README.md
plugins/foo/README.md"

got_closure="$(cd "$TMP/closure" && bash "$LINKS" closure docs/overview.md 2>/dev/null)"
if [ "$got_closure" = "$expected_closure" ]; then
  ok "closure: full doc surface minus consumables minus anchor, sorted"
else
  bad "closure: full doc surface minus consumables minus anchor, sorted"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_closure" "$got_closure" | sed 's/^/        /'
fi

# decisions.md mentions the anchor only as a code span — never as a link — so the
# reverse index cannot reach it; closure must.
if printf '%s\n' "$got_closure" | grep -qxF docs/decisions.md; then
  ok "closure: registry doc unreachable by refs is present"
else
  bad "closure: registry doc unreachable by refs is present"
fi
if printf '%s\n' "$got_closure" | grep -qE '^docs/work/(BUG|DEBT)-001\.md$|^docs/work/TEMPLATE\.md$'; then
  bad "closure: consumables (BUG/DEBT cards, TEMPLATE) excluded"
else
  ok "closure: consumables (BUG/DEBT cards, TEMPLATE) excluded"
fi
if printf '%s\n' "$got_closure" | grep -q 'SKILL.md'; then
  bad "closure: non-surface files (SKILL.md) excluded"
else
  ok "closure: non-surface files (SKILL.md) excluded"
fi

out="$(cd "$TMP/closure" && bash "$LINKS" closure 2>&1)"; rc=$?
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'Usage:'; then
  ok "closure: no argument -> usage on stderr, exit 1"
else
  bad "closure: no argument -> usage on stderr, exit 1 (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

got_anchored="$(cd "$TMP/closure" && bash "$LINKS" closure 'docs/overview.md#problem' 2>/dev/null)"
if [ "$got_anchored" = "$expected_closure" ]; then
  ok "closure: anchor fragment behaves identically to the bare path"
else
  bad "closure: anchor fragment behaves identically to the bare path"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_closure" "$got_anchored" | sed 's/^/        /'
fi

echo "== doc-links: DEBT-084 — check/refs/index scan plugins/*/README.md (full doc surface) =="
mkdir -p "$TMP/plug/docs" "$TMP/plug/plugins/foo"
cat > "$TMP/plug/docs/a.md" <<'EOF'
# Doc A

## Known

Body.
EOF
cat > "$TMP/plug/README.md" <<'EOF'
# Repo
EOF
cat > "$TMP/plug/plugins/foo/README.md" <<'EOF'
# Plugin foo

Good: [g](../../docs/a.md#known).
Bad: [b](../../docs/nope.md).
EOF

# check exits 1 and reports exactly the broken link in the plugin README
out_plug="$(cd "$TMP/plug" && bash "$LINKS" check 2>"$TMP/plug.err")"; rc_plug=$?
check "plug fixture: check exits 1" [ "$rc_plug" -eq 1 ]
expected_plug_finding="plugins/foo/README.md:4: docs/nope.md — path not found"
if [ "$out_plug" = "$expected_plug_finding" ]; then
  ok "plug fixture: check reports exactly the plugin-README broken link"
else
  bad "plug fixture: check reports exactly the plugin-README broken link"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_plug_finding" "$out_plug" | sed 's/^/        /'
fi

# refs docs/a.md lists plugins/foo/README.md as a citer
got_refs_plug="$(cd "$TMP/plug" && bash "$LINKS" refs docs/a.md)"
if printf '%s\n' "$got_refs_plug" | grep -qxF "plugins/foo/README.md"; then
  ok "plug fixture: refs docs/a.md lists plugins/foo/README.md"
else
  bad "plug fixture: refs docs/a.md lists plugins/foo/README.md"
  printf 'got:\n%s\n' "$got_refs_plug" | sed 's/^/        /'
fi

# index contains docs/a.md#known<TAB>plugins/foo/README.md
got_index_plug="$(cd "$TMP/plug" && bash "$LINKS" index)"
expected_index_row="docs/a.md#known	plugins/foo/README.md"
if printf '%s\n' "$got_index_plug" | grep -qxF "$expected_index_row"; then
  ok "plug fixture: index contains docs/a.md#known<TAB>plugins/foo/README.md"
else
  bad "plug fixture: index contains docs/a.md#known<TAB>plugins/foo/README.md"
  printf 'expected row:\n%s\ngot index:\n%s\n' "$expected_index_row" "$got_index_plug" | sed 's/^/        /'
fi

# construct lock: collect_docs() must not remain in the asset
collect_docs_count="$(grep -c '^collect_docs()' "$LINKS" || true)"
if [ "$collect_docs_count" -eq 0 ]; then
  ok "construct lock: collect_docs() not defined in the asset (single collector)"
else
  bad "construct lock: collect_docs() still defined in the asset (count=$collect_docs_count)"
fi

echo "== doc-links: BUG-056 — .claude/ bootstrap plan is machine state, exempt from the grep gate =="
# harness-bootstrap seeds the plan and its sync report beside the runway receipt.
# Machine state narrates nothing, so `terms` derives no grep term from those paths —
# bare and nested forms alike — while an ordinary doc path still yields its term.
for mp in .claude/bootstrap.md .claude/bootstrap-sync-report.md sub/.claude/bootstrap.md sub/.claude/bootstrap-sync-report.md; do
  got_terms="$(cd "$TMP" && bash "$LINKS" terms "$mp")"
  if [ -z "$got_terms" ]; then
    ok "terms: $mp yields no term (exempt machine state)"
  else
    bad "terms: $mp yields no term (exempt machine state)"
    printf 'got:\n%s\n' "$got_terms" | sed 's/^/        /'
  fi
done
got_terms="$(cd "$TMP" && bash "$LINKS" terms docs/techstack.md)"
if [ "$got_terms" = "techstack" ]; then
  ok "terms: an ordinary doc path still yields its term (exemption stays narrow)"
else
  bad "terms: an ordinary doc path still yields its term (exemption stays narrow)"
  printf 'got:\n%s\n' "$got_terms" | sed 's/^/        /'
fi


echo "== doc-links: BUG-062 — a Godot text-asset term counts only on a path-shaped mention =="
# A scene/resource basename doubles as domain vocabulary ("the win loaded `Ending`"),
# so a term derived from a `.tscn` / `.tres` path hits only where a doc names the file
# by path (`levels/Ending.tscn`, `Ending.tscn`), never on a bare backticked word — the
# inverse of the hub-stem rule. `terms` keeps the extension on such a term; that marked
# form is the channel `hits` reads the origin from. Other terms match as before.
mkdir -p "$TMP/asset/docs/specs"
printf '# Bare\n\nThe original win loaded `Ending` after the boss; drops roll from `Loot`.\n' > "$TMP/asset/docs/specs/bare.md"
printf '# Scene path\n\nThe knob lives in `levels/Ending.tscn`.\n' > "$TMP/asset/docs/specs/scene-path.md"
printf '# Scene file\n\nOpen Ending.tscn in the editor.\n' > "$TMP/asset/docs/specs/scene-file.md"
printf '# Resource path\n\nTable sits in res/Loot.tres.\n' > "$TMP/asset/docs/specs/res-path.md"
printf '# Code\n\nThe `Player` class owns input.\n' > "$TMP/asset/docs/specs/code.md"

got_terms="$(cd "$TMP/asset" && bash "$LINKS" terms levels/Ending.tscn res/Loot.TRES scripts/Player.gd)"
expected_terms="$(printf 'Ending.tscn\nLoot.TRES\nPlayer')"
if [ "$got_terms" = "$expected_terms" ]; then
  ok "terms: .tscn/.tres paths yield the extension-marked term (case-insensitive), a .gd path its bare basename"
else
  bad "terms: .tscn/.tres paths yield the extension-marked term (case-insensitive), a .gd path its bare basename"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_terms" "$got_terms" | sed 's/^/        /'
fi

got_hits="$(cd "$TMP/asset" && printf '%s\n' levels/Ending.tscn | bash "$LINKS" terms - | bash "$LINKS" hits -)"
expected_hits="$(printf 'docs/specs/scene-file.md\ndocs/specs/scene-path.md')"
if [ "$got_hits" = "$expected_hits" ]; then
  ok "hits: .tscn term hits path mentions (levels/Ending.tscn, Ending.tscn), not a backticked bare Ending"
else
  bad "hits: .tscn term hits path mentions (levels/Ending.tscn, Ending.tscn), not a backticked bare Ending"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_hits" "$got_hits" | sed 's/^/        /'
fi

got_hits="$(cd "$TMP/asset" && printf '%s\n' res/Loot.tres | bash "$LINKS" terms - | bash "$LINKS" hits -)"
if [ "$got_hits" = "docs/specs/res-path.md" ]; then
  ok "hits: .tres term hits the path mention res/Loot.tres, not a backticked bare Loot"
else
  bad "hits: .tres term hits the path mention res/Loot.tres, not a backticked bare Loot"
  printf 'got:\n%s\n' "$got_hits" | sed 's/^/        /'
fi

got_hits="$(cd "$TMP/asset" && printf '%s\n' scripts/Player.gd | bash "$LINKS" terms - | bash "$LINKS" hits -)"
if [ "$got_hits" = "docs/specs/code.md" ]; then
  ok "hits: a non-asset (.gd) term still hits on a backticked bare word (regression guard)"
else
  bad "hits: a non-asset (.gd) term still hits on a backticked bare word (regression guard)"
  printf 'got:\n%s\n' "$got_hits" | sed 's/^/        /'
fi

echo "== doc-links: BUG-g66v — a spaced path/term rides the stdin form (\`-\`) without shell splitting =="
# `terms` can print a term holding spaces (`workflows/[Image t2i] Krea 2.json` →
# `[Image t2i] Krea 2`). Handed on as an unquoted word list, the shell splits it into
# fragments (`Krea`, `2`) that hit unrelated docs. The `-` argument reads one item per
# line from stdin, so a pipe carries the list with no word-splitting in any shell.
mkdir -p "$TMP/spaced/docs/specs"
printf '# Krea\n\nThe graph lives in `workflows/[Image t2i] Krea 2.json`.\n' > "$TMP/spaced/docs/specs/krea-file.md"
printf '# Fragment\n\nPick `Krea` for stills; the `2` preset is faster.\n' > "$TMP/spaced/docs/specs/fragment.md"
printf '# Spaced doc\n\nBody.\n' > "$TMP/spaced/docs/specs/my notes.md"
spaced_path='workflows/[Image t2i] Krea 2.json'

got_terms="$(cd "$TMP/spaced" && printf '%s\n' "$spaced_path" | bash "$LINKS" terms -)"
if [ "$got_terms" = "[Image t2i] Krea 2" ]; then
  ok "terms -: a spaced path read from stdin yields one whole term"
else
  bad "terms -: a spaced path read from stdin yields one whole term"
  printf 'got:\n%s\n' "$got_terms" | sed 's/^/        /'
fi

got_hits="$(cd "$TMP/spaced" && printf '%s\n' "$spaced_path" | bash "$LINKS" terms - | bash "$LINKS" hits -)"
if [ "$got_hits" = "docs/specs/krea-file.md" ]; then
  ok "terms - | hits -: a spaced term hits only the doc naming that file, not a doc with bare fragments"
else
  bad "terms - | hits -: a spaced term hits only the doc naming that file, not a doc with bare fragments"
  printf 'got:\n%s\n' "$got_hits" | sed 's/^/        /'
fi

got_self="$(cd "$TMP/spaced" && printf '%s\n' 'docs/specs/my notes.md' "$spaced_path" | bash "$LINKS" self -)"
if [ "$got_self" = "docs/specs/my notes.md" ]; then
  ok "self -: a spaced changed doc path read from stdin prints whole"
else
  bad "self -: a spaced changed doc path read from stdin prints whole"
  printf 'got:\n%s\n' "$got_self" | sed 's/^/        /'
fi

got_terms="$(cd "$TMP/spaced" && bash "$LINKS" terms "$spaced_path")"
if [ "$got_terms" = "[Image t2i] Krea 2" ]; then
  ok "terms: the argv form still takes a quoted spaced path whole (back-compat)"
else
  bad "terms: the argv form still takes a quoted spaced path whole (back-compat)"
  printf 'got:\n%s\n' "$got_terms" | sed 's/^/        /'
fi

echo "== doc-links: GAP-j0sr — hits --by-term attributes the hit set to each term =="
# The default `hits` output is the union, so a scope over the ceiling cannot be traced
# back to the term that inflated it. `--by-term` prints `term<TAB>count` per input term
# — each term counted on its own, so one doc hit by two terms counts once for each —
# sorted by count (high first), then term. Same match rules as `hits`: frozen provenance
# out, hub stems bare-token only, an extension-marked asset term path-shaped only.
mkdir -p "$TMP/byterm/docs/specs" "$TMP/byterm/docs/work"
printf '# A\n\nSee `graphs.py` for the loader.\n' > "$TMP/byterm/docs/specs/a.md"
printf '# B\n\nCall `graphs.build` first.\n' > "$TMP/byterm/docs/specs/b.md"
printf '# C\n\nThe `level` node.\n' > "$TMP/byterm/docs/specs/c.md"
printf '# D\n\nBoth `graphs` and `scripts/level.gd`; see docs/overview.md.\n' > "$TMP/byterm/docs/specs/d.md"
printf '# E\n\nScene in `levels/Ending.tscn`, and the `overview` doc.\n' > "$TMP/byterm/docs/specs/e.md"
printf '# Card\n\nNames `graphs.py` and `level`.\n' > "$TMP/byterm/docs/work/GAP-abc1.md"

got_by="$(cd "$TMP/byterm" && bash "$LINKS" hits --by-term level graphs zzzmiss overview Ending.tscn)"
expected_by="$(printf 'graphs\t3\nlevel\t2\nEnding.tscn\t1\noverview\t1\nzzzmiss\t0')"
if [ "$got_by" = "$expected_by" ]; then
  ok "hits --by-term: per-term counts, count-desc then term, zero-hit term listed, frozen provenance out"
else
  bad "hits --by-term: per-term counts, count-desc then term, zero-hit term listed, frozen provenance out"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_by" "$got_by" | sed 's/^/        /'
fi

got_by="$(cd "$TMP/byterm" && printf '%s\n' docs/x/graphs.py scripts/level.gd | bash "$LINKS" terms - | bash "$LINKS" hits --by-term -)"
expected_by="$(printf 'graphs\t3\nlevel\t2')"
if [ "$got_by" = "$expected_by" ]; then
  ok "terms - | hits --by-term -: the stdin form attributes the same counts"
else
  bad "terms - | hits --by-term -: the stdin form attributes the same counts"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_by" "$got_by" | sed 's/^/        /'
fi

got_by="$(cd "$TMP/byterm" && bash "$LINKS" hits --by-term graphs graphs)"
if [ "$got_by" = "$(printf 'graphs\t3')" ]; then
  ok "hits --by-term: a repeated term prints once"
else
  bad "hits --by-term: a repeated term prints once"
  printf 'got:\n%s\n' "$got_by" | sed 's/^/        /'
fi

got_union="$(cd "$TMP/byterm" && bash "$LINKS" hits level graphs)"
expected_union="$(printf 'docs/specs/a.md\ndocs/specs/b.md\ndocs/specs/c.md\ndocs/specs/d.md')"
if [ "$got_union" = "$expected_union" ]; then
  ok "hits (no flag): default output stays the union file list"
else
  bad "hits (no flag): default output stays the union file list"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_union" "$got_union" | sed 's/^/        /'
fi

got_by="$(cd "$TMP/byterm" && bash "$LINKS" hits --by-term)"; rc=$?
if [ -z "$got_by" ] && [ "$rc" -eq 0 ]; then
  ok "hits --by-term with no terms prints nothing, exit 0"
else
  bad "hits --by-term with no terms prints nothing, exit 0 (rc=$rc, got: $got_by)"
fi
# ---------------------------------------------------------------------------
# GAP-081 — `pins`: a doc line restating an agent's frontmatter `model:` tier is
# checked against the source. Keyed on the code-shaped path mention, never on a
# markdown link — of the 9 live lines in this lane's own scope (an agent path in a
# code span beside a tier token, in a doc the lane does not exclude), zero carry a
# link, so a link-keyed check scores zero on exactly this class. The wider count of
# model-tier claims in any prose form is larger and is not this lane's denominator.
# Resolved by unique path-suffix. Report only when NO tier token on the line matches the
# source — the gate runs per commit, so a false positive costs more than a miss.
# ---------------------------------------------------------------------------

echo "== doc-links: GAP-081 — pins compares a restated model tier against agent frontmatter =="
mkdir -p "$TMP/pins/plugins/p/agents" "$TMP/pins/plugins/q/agents" \
         "$TMP/pins/.hidden/agents" "$TMP/pins/docs"
mk_agent() { # mk_agent <path> [tier]  — tier omitted writes frontmatter without `model:`
  {
    echo '---'
    echo "description: fixture agent"
    [ "$#" -ge 2 ] && echo "model: $2"
    echo '---'
    echo
    echo '# Agent body'
  } > "$1"
}
mk_agent "$TMP/pins/plugins/p/agents/alpha.md" sonnet
mk_agent "$TMP/pins/plugins/p/agents/beta.md" opus
mk_agent "$TMP/pins/plugins/p/agents/gamma.md" inherit
mk_agent "$TMP/pins/plugins/p/agents/delta.md" haiku
mk_agent "$TMP/pins/plugins/p/agents/dup.md" haiku
mk_agent "$TMP/pins/plugins/q/agents/dup.md" opus
mk_agent "$TMP/pins/plugins/p/agents/nomodel.md"
mk_agent "$TMP/pins/.hidden/agents/ghost.md" fable

cat > "$TMP/pins/docs/a.md" <<'EOFP'
# Pins Fixture

## Claims

Stale: `agents/alpha.md` (Opus, clean context).
Fresh: `agents/beta.md` (Opus control).
Inherit prose: `agents/gamma.md` inherits the session model.
Two mentions: `agents/alpha.md` hands to `agents/beta.md` (Haiku).
No frontmatter pin: `agents/nomodel.md` (Haiku).
Ambiguous suffix: `agents/dup.md` (Sonnet).
Dot-dir source: `agents/ghost.md` (Opus).
No tier token: `agents/alpha.md` renders the board.
Bare prose agents/delta.md (Sonnet) outside code shape.
Both wrong: `agents/delta.md` was Opus, now Sonnet.

```
Fenced: `agents/alpha.md` (Opus).
```

Clean tail: `agents/delta.md` (Haiku).
EOFP

expected_pins="$(printf 'docs/a.md:5\topus\tsonnet\tplugins/p/agents/alpha.md\ndocs/a.md:14\topus,sonnet\thaiku\tplugins/p/agents/delta.md')"
got_pins="$(cd "$TMP/pins" && bash "$LINKS" pins 2>"$TMP/pins.err")"; rc_pins=$?
check "pins fixture: exit 1 with findings" [ "$rc_pins" -eq 1 ]
if [ "$got_pins" = "$expected_pins" ]; then
  ok "pins: exact findings — mismatch reported, agreeing/ambiguous/unresolvable/fenced lines silent"
else
  bad "pins: exact findings — mismatch reported, agreeing/ambiguous/unresolvable/fenced lines silent"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_pins" "$got_pins" | sed 's/^/        /'
fi

# Per-case assertions, so a shape regression names itself rather than only moving the blob.
pins_has() { printf '%s\n' "$got_pins" | grep -q "^docs/a\.md:$1	"; }
check "pins: disagreeing tier reported with claimed + actual + source" pins_has 5
check "pins: multi-token claim renders comma-separated" pins_has 14
for ln in 6 7 8 9 10 11 12 13 17 20; do
  if pins_has "$ln"; then bad "pins: line $ln stays silent"; else ok "pins: line $ln stays silent"; fi
done

# Clean surface: silent, exit 0.
mkdir -p "$TMP/pinsok/plugins/p/agents" "$TMP/pinsok/docs"
mk_agent "$TMP/pinsok/plugins/p/agents/alpha.md" sonnet
cat > "$TMP/pinsok/docs/a.md" <<'EOFP'
# Clean

Board: `agents/alpha.md` (Sonnet) renders it.
EOFP
out="$(cd "$TMP/pinsok" && bash "$LINKS" pins 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
  ok "pins: clean surface is silent and exits 0"
else
  bad "pins: clean surface is silent and exits 0 (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

# A surface with no agent source at all must not fail the gate.
mkdir -p "$TMP/pinsnone/docs"
cat > "$TMP/pinsnone/docs/a.md" <<'EOFP'
# No agents here

Text: `agents/alpha.md` (Opus).
EOFP
out="$(cd "$TMP/pinsnone" && bash "$LINKS" pins 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
  ok "pins: no indexed agent source -> silent, exit 0"
else
  bad "pins: no indexed agent source -> silent, exit 0 (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

echo "== doc-links: GAP-081 — pins skips frozen provenance (history dimension + card/outward threads) =="
# A claim lane, not a link lane: a closed-fork row narrating "was pinned to Opus" and a
# card thread quoting the tier at capture time both restate past values legitimately, so
# on a per-commit gate they are standing false positives. The four other claim lanes
# (`refs`, `terms`, `hits`, `self`) already exclude both classes; only `check` keeps them,
# because a link must resolve whatever dimension it sits in. Each folder's standing
# README narrates a contract rather than a thread, and stays in.
mkdir -p "$TMP/pinsprov/plugins/p/agents" "$TMP/pinsprov/docs/work" "$TMP/pinsprov/docs/outward"
mk_agent "$TMP/pinsprov/plugins/p/agents/alpha.md" sonnet
cat > "$TMP/pinsprov/docs/normal.md" <<'EOFP'
# Normal

Claim: `agents/alpha.md` (Opus).
EOFP
cat > "$TMP/pinsprov/docs/work/README.md" <<'EOFP'
# Work threads

Contract: `agents/alpha.md` (Opus).
EOFP
cat > "$TMP/pinsprov/docs/hist.md" <<'EOFP'
---
dimension: history
---

# Closed forks

Was: `agents/alpha.md` (Opus).
EOFP
cat > "$TMP/pinsprov/docs/work/GAP-001.md" <<'EOFP'
# GAP-001

At capture: `agents/alpha.md` (Opus).
EOFP
cat > "$TMP/pinsprov/docs/outward/OUT-001.md" <<'EOFP'
# OUT-001

As filed: `agents/alpha.md` (Opus).
EOFP
# GAP-101 — alphanumeric IDs (`{CAT}-k7f3`) classify the same as numeric ones.
cat > "$TMP/pinsprov/docs/work/GAP-k7f3.md" <<'EOFP'
# GAP-k7f3

At capture: `agents/alpha.md` (Opus).
EOFP
cat > "$TMP/pinsprov/docs/outward/OUT-k7f3.md" <<'EOFP'
# OUT-k7f3

As filed: `agents/alpha.md` (Opus).
EOFP

expected_prov="$(printf 'docs/normal.md:3\topus\tsonnet\tplugins/p/agents/alpha.md\ndocs/work/README.md:3\topus\tsonnet\tplugins/p/agents/alpha.md')"
got_prov="$(cd "$TMP/pinsprov" && bash "$LINKS" pins 2>&1 | LC_ALL=C sort)"; rc_prov=$?
check "pins provenance fixture: exit 1 (the two in-scope docs still report)" [ "$rc_prov" -eq 1 ]
if [ "$got_prov" = "$expected_prov" ]; then
  ok "pins: reports docs/-normal + folder README, silent on history dimension + card/outward threads"
else
  bad "pins: reports docs/-normal + folder README, silent on history dimension + card/outward threads"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_prov" "$got_prov" | sed 's/^/        /'
fi
prov_silent() { ! printf '%s\n' "$got_prov" | grep -q "^$1:"; }
check "pins: dimension: history doc excluded" prov_silent 'docs/hist\.md'
check "pins: docs/work/{GAP}-###.md thread excluded" prov_silent 'docs/work/GAP-001\.md'
check "pins: docs/outward/OUT-###.md thread excluded" prov_silent 'docs/outward/OUT-001\.md'
check "pins: docs/work/GAP-k7f3.md (alphanumeric ID) thread excluded" prov_silent 'docs/work/GAP-k7f3\.md'
check "pins: docs/outward/OUT-k7f3.md (alphanumeric ID) thread excluded" prov_silent 'docs/outward/OUT-k7f3\.md'
prov_reports() { printf '%s\n' "$got_prov" | grep -q "^$1:"; }
check "pins: ordinary docs/ file still reports" prov_reports 'docs/normal\.md'
check "pins: standing folder README still reports (contract, not thread)" prov_reports 'docs/work/README\.md'

# GAP-101 — consumed provenance in `check`: a card thread linking an absent alphanumeric
# card ID is a resolved sibling, not a broken path.
mkdir -p "$TMP/consumedid/docs/work"
cat > "$TMP/consumedid/docs/work/GAP-k7f3.md" <<'EOFP'
# GAP-k7f3

Resolved sibling: [BUG-m2x9](BUG-m2x9.md).
EOFP
out_cid="$(cd "$TMP/consumedid" && bash "$LINKS" check 2>&1)"; rc_cid=$?
check "check: card thread linking an absent alphanumeric card ID is consumed provenance (rc 0)" [ "$rc_cid" -eq 0 ]

# The exclusion is the four-lane predicate pair, not a second copy of either rule.
pins_pred="$(fn_body do_pins | grep -cE 'is_history_doc|is_frozen_provenance_path' || true)"
check "pins reuses is_history_doc + is_frozen_provenance_path (no second predicate)" [ "$pins_pred" -eq 2 ]

echo "== doc-links: GAP-081 — pins tier tokens need a left word boundary, suffix continuation allowed =="
# An unanchored substring test reads "octopus" as opus and "affable" as fable — both
# reproduced on the live surface, both reporting, on a lane whose whole asymmetry is
# that a false positive costs more than a miss. A two-sided word boundary would fix
# that and break the prose form the lane deliberately accepts ("inherits the session
# model" counts as inherit), so the rule is one-sided: the token must begin at a word
# start and may be followed by anything. Every occurrence counts — a rejected one
# advances the scan rather than ending it.
mkdir -p "$TMP/pinsword/plugins/p/agents" "$TMP/pinsword/docs"
mk_agent "$TMP/pinsword/plugins/p/agents/todo.md" sonnet
mk_agent "$TMP/pinsword/plugins/p/agents/gamma.md" inherit
# The shipped model ids embed the tier mid-token and a hyphen is a word character, so
# a boundary applied to the frontmatter value would drop this agent out of the lane
# silently. Ordinary config, not an exotic one — the source side stays unanchored.
mk_agent "$TMP/pinsword/plugins/p/agents/full.md" claude-sonnet-5
cat > "$TMP/pinsword/docs/a.md" <<'EOFP'
# Boundary

Octopus: `agents/todo.md` renderer is an octopus of special cases.
Affable: `agents/todo.md` board is affable about missing rows.
Control: `agents/todo.md` (Opus) is genuinely wrong.
Inherit prose: `agents/gamma.md` inherits the session model.
Mixed: `agents/todo.md` is an octopus, and Sonnet is right.
Retry: `agents/todo.md` is an octopus and a magnum opus.
Full id wrong: `agents/full.md` (Opus) misreads the pin.
Full id right: `agents/full.md` (Sonnet) matches the pin.
EOFP

expected_word="$(printf 'docs/a.md:5\topus\tsonnet\tplugins/p/agents/todo.md\ndocs/a.md:8\topus\tsonnet\tplugins/p/agents/todo.md\ndocs/a.md:9\topus\tsonnet\tplugins/p/agents/full.md')"
got_word="$(cd "$TMP/pinsword" && bash "$LINKS" pins 2>&1)"; rc_word=$?
if [ "$got_word" = "$expected_word" ]; then
  ok "pins: incidental substrings rejected, real claims + retry-after-reject still reported"
else
  bad "pins: incidental substrings rejected, real claims + retry-after-reject still reported"
  printf 'expected:\n%s\ngot:\n%s\n' "$expected_word" "$got_word" | sed 's/^/        /'
fi
word_silent() { ! printf '%s\n' "$got_word" | grep -q "^docs/a\.md:$1	"; }
word_reports() { printf '%s\n' "$got_word" | grep -q "^docs/a\.md:$1	"; }
check "pins: 'octopus' is not a claim of opus" word_silent 3
check "pins: 'affable' is not a claim of fable" word_silent 4
check "pins: positive control — a genuine (Opus) on a one-source line still reports" word_reports 5
check "pins: 'inherits the session model' still counts as inherit (prose form kept)" word_silent 6
check "pins: an agreeing token clears a line that also holds an incidental substring" word_silent 7
check "pins: a rejected occurrence advances the scan — later 'magnum opus' still reports" word_reports 8
check "pins: agent pinned to a full model id stays visible — wrong claim reports" word_reports 9
check "pins: agent pinned to a full model id — agreeing claim is silent" word_silent 10
check "pins boundary fixture: exit 1" [ "$rc_word" -eq 1 ]

echo "== doc-links: GAP-081 — pins construct locks (dialect + registration) =="
# Code lines only — a comment naming the barred call is documentation, not a use.
pins_tolower="$( { fn_body do_pins; fn_body build_model_index; } | grep -vE '^[ \t]*#' | grep -n 'tolower(' || true)"
if [ -z "$pins_tolower" ]; then
  ok "pins lane: no tolower() (Latin-1 ctype rewrites UTF-8 lead bytes; explicit [Oo][Pp]… instead)"
else
  bad "pins lane: no tolower()"
  printf '%s\n' "$pins_tolower" | sed 's/^/        /'
fi
assoc_hits="$(grep -n 'declare -A' "$LINKS" || true)"
if [ -z "$assoc_hits" ]; then
  ok "asset: no declare -A (bash 3.2 has no associative arrays)"
else
  bad "asset: no declare -A"
  printf '%s\n' "$assoc_hits" | sed 's/^/        /'
fi
usage_out="$(cd "$TMP" && bash "$LINKS" nosuchmode 2>&1)"; rc=$?
if [ "$rc" -eq 1 ] && printf '%s' "$usage_out" | grep -q 'pins'; then
  ok "usage string registers the pins mode"
else
  bad "usage string registers the pins mode (rc=$rc)"
  printf '%s\n' "$usage_out" | sed 's/^/        /'
fi
if grep -q '^#.*   pins  ' "$LINKS" || grep -qE '^#   pins ' "$LINKS"; then
  ok "header comment registers the pins mode"
else
  bad "header comment registers the pins mode"
fi

echo "== doc-links: BUG-071 — anchors honours the hunk range end (whole-file add / multi-section hunk) =="
# do_anchors kept only the range start, so a whole-file add's `+1,N` range let a
# line-1 H1 claim the range instead of printing `(top)`, and a hunk spanning
# several sections reported only the first section's slug. Range end now decides:
# a range covering the doc's first heading prints `(top)`; otherwise the union of
# every heading inside the range plus the section the start line sits in.
mkdir -p "$TMP/anch71/docs"
cat > "$TMP/anch71/docs/new.md" <<'EOF'
# Title

## Section A

Body.
EOF
slug="$(cd "$TMP/anch71" && bash "$LINKS" anchors docs/new.md +1,5)"
check "whole-file add, H1 on line 1, +1,N -> (top) (got: $slug)" [ "$slug" = "(top)" ]

cat > "$TMP/anch71/docs/preamble.md" <<'EOF'
Preamble line 1

more preamble
# Title

## Section A
EOF
slug="$(cd "$TMP/anch71" && bash "$LINKS" anchors docs/preamble.md +1,6)"
check "whole-file add, H1 on line 4, +1,N -> (top) (got: $slug)" [ "$slug" = "(top)" ]

cat > "$TMP/anch71/docs/multi.md" <<'EOF'
# Title

## Section A

Body A

## Section B

Body B
EOF
slugs="$(cd "$TMP/anch71" && bash "$LINKS" anchors docs/multi.md +4,6)"
expected_multi="$(printf 'section-a\nsection-b')"
check "mid-file hunk spanning two sections emits both slugs, not the first heading (got: $slugs)" [ "$slugs" = "$expected_multi" ]

slug="$(cd "$TMP/anch71" && bash "$LINKS" anchors docs/multi.md +5)"
check "existing mid-file single-line range still resolves its own section (got: $slug)" [ "$slug" = "section-a" ]

# Pure deletion under a heading: `git diff -U0` emits `+c,0` with c = the heading
# line itself, so the range must resolve to that heading, not its parent.
slug="$(cd "$TMP/anch71" && bash "$LINKS" anchors docs/multi.md +3,0)"
check "pure-deletion range +3,0 on the heading line resolves that section, not the parent (got: $slug)" [ "$slug" = "section-a" ]

echo "== doc-links: GAP-ym4e — terminology prints the registered list from docs/terminology.md =="
# Registry shape: `**Term**: def` at line start (optional `- `), `_Avoid_: a, b` after its
# entry, each word mapping to the most recent entry. Fenced blocks and HTML comments hold
# examples, not entries. Absent file → an empty lane, silently.
mkdir -p "$TMP/tgl/docs"
cat > "$TMP/tgl/docs/terminology.md" <<'EOF'
# Terminology

**Runway**: The generic harness a repo installs.
_Avoid_: scaffold, boilerplate

- **Doc surface**: The prose docs the commit door keeps in sync.
- _Avoid_: docs set

```markdown
**Fenced**: an example entry, not a registration.
_Avoid_: fencedword
```

<!-- **Commented**: a hidden entry. -->
<!--
**Hidden**: a multi-line comment entry.
_Avoid_: hiddenword
-->
**Card**: One tracked work item.
_Avoid_: ticket.
EOF
got_tgl="$(cd "$TMP/tgl" && bash "$LINKS" terminology)"; rc=$?
exp_tgl="$(printf 'term\tRunway\navoid\tscaffold\tRunway\navoid\tboilerplate\tRunway\nterm\tDoc surface\navoid\tdocs set\tDoc surface\nterm\tCard\navoid\tticket\tCard')"
check "terminology: exits 0" [ "$rc" -eq 0 ]
if [ "$got_tgl" = "$exp_tgl" ]; then
  ok "terminology: entries, list-prefixed entries and _Avoid_ words in file order; fence + comment entries skipped"
else
  bad "terminology: entries, list-prefixed entries and _Avoid_ words in file order; fence + comment entries skipped"
  printf 'got:\n%s\n' "$got_tgl" | sed 's/^/        /'
fi
mkdir -p "$TMP/tgl-none/docs"
got_none="$(cd "$TMP/tgl-none" && bash "$LINKS" terminology 2>&1)"; rc=$?
check "terminology: absent docs/terminology.md prints nothing on stdout or stderr, exit 0 (got: $got_none)" [ -z "$got_none" -a "$rc" -eq 0 ]

echo "== doc-links: GAP-ym4e — term-uses prints registered-term candidates on changed docs' added lines =="
# The per-commit terminology lane's mechanical half: changed doc-surface paths on stdin,
# their added lines (`git diff HEAD -U0`) matched case-insensitively, whole-word, against
# the registered list. No judgment — the commit door's §4 applies link-predicate.md.
TU="$TMP/tu"
mkdir -p "$TU/docs/work" "$TU/docs/outward" "$TU/docs/specs"
cat > "$TU/docs/terminology.md" <<'EOF'
# Terminology

**Runway**: The generic harness a repo installs.
_Avoid_: scaffold
EOF
printf '# Plan\n\nThe runway was here before this change.\n' > "$TU/docs/plan.md"
printf '# Linked\n\nSee the [runway](terminology.md#runway).\n' > "$TU/docs/linked.md"
printf '# GAP-abcd\n\nStart.\n' > "$TU/docs/work/GAP-abcd.md"
printf '# OUT-abcd\n\nStart.\n' > "$TU/docs/outward/OUT-abcd.md"
printf -- '---\ndimension: history\n---\n# Log\n\nStart.\n' > "$TU/docs/specs/log.md"
(cd "$TU" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm base)
cat >> "$TU/docs/plan.md" <<'EOF'
The RUNWAY installs every rule.
Our scaffold seeds the docs.
A shellfish runways nothing; runway-ish is one word.
```
runway inside a fence
```
EOF
printf 'The runway again.\nOur scaffold again.\n' >> "$TU/docs/linked.md"
printf 'The runway again.\n' >> "$TU/docs/work/GAP-abcd.md"
printf 'The runway again.\n' >> "$TU/docs/outward/OUT-abcd.md"
printf 'The runway again.\n' >> "$TU/docs/specs/log.md"
printf 'The runway thing.\n' >> "$TU/docs/terminology.md"
printf '# New\n\nRunway opens this line.\n' > "$TU/docs/new.md"
got_tu="$(cd "$TU" && printf '%s\n' docs/plan.md docs/linked.md docs/work/GAP-abcd.md docs/outward/OUT-abcd.md docs/specs/log.md docs/terminology.md docs/new.md src/x.sh | bash "$LINKS" term-uses -)"; rc=$?
check "term-uses: exits 0" [ "$rc" -eq 0 ]
tu_has() { printf '%s\n' "$got_tu" | grep -qxF "$1"; }
tu_none() { ! printf '%s\n' "$got_tu" | grep -q "^$1	"; }
tu_noline() { ! printf '%s\n' "$got_tu" | grep -q "^docs/plan\.md	$1	"; }
check "term-uses: a case-insensitive whole-word term use on an added line reports doc, line, kind, matched word, canonical" tu_has "$(printf 'docs/plan.md\t4\tterm\tRUNWAY\tRunway')"
check "term-uses: an _Avoid_ word reports as avoid with its canonical term" tu_has "$(printf 'docs/plan.md\t5\tavoid\tscaffold\tRunway')"
check "term-uses: an unchanged line stays out (line 3 holds the term pre-diff)" tu_noline 3
check "term-uses: no whole-word match inside shellfish/runways/runway-ish (line 6)" tu_noline 6
check "term-uses: a term inside a fenced block on an added line stays out" tu_noline 8
tu_noterm() { ! printf '%s\n' "$got_tu" | grep -q "^$1	[0-9]*	term	"; }
check "term-uses: a doc already linking docs/terminology.md takes no term candidate" tu_noterm docs/linked.md
check "term-uses: an _Avoid_ word in a doc already linking docs/terminology.md still reports" tu_has "$(printf 'docs/linked.md\t5\tavoid\tscaffold\tRunway')"
check "term-uses: a card thread is frozen provenance, skipped" tu_none docs/work/GAP-abcd.md
check "term-uses: an outward thread is frozen provenance, skipped" tu_none docs/outward/OUT-abcd.md
check "term-uses: a dimension: history doc is frozen provenance, skipped" tu_none docs/specs/log.md
check "term-uses: docs/terminology.md itself is skipped" tu_none docs/terminology.md
check "term-uses: an untracked new doc reads every line as added; a term at column 1 matches" tu_has "$(printf 'docs/new.md\t3\tterm\tRunway\tRunway')"
tu_count="$(printf '%s\n' "$got_tu" | grep -c . || true)"
check "term-uses: exactly the four expected candidates (got $tu_count)" [ "$tu_count" -eq 4 ]
rm -f "$TU/docs/terminology.md"
got_tu_none="$(cd "$TU" && printf '%s\n' docs/plan.md | bash "$LINKS" term-uses -)"
check "term-uses: absent docs/terminology.md prints nothing (got: $got_tu_none)" [ -z "$got_tu_none" ]
usage_out="$(cd "$TMP" && bash "$LINKS" nosuchmode 2>&1)"
tu_usage() { printf '%s' "$usage_out" | grep -q 'terminology' && printf '%s' "$usage_out" | grep -q 'term-uses'; }
tu_header() { grep -qE '^#   terminology ' "$LINKS" && grep -qE '^#   term-uses ' "$LINKS"; }
check "usage string registers the terminology and term-uses modes" tu_usage
check "header comment registers the terminology and term-uses modes" tu_header

echo "== doc-links: DEBT-5egy — volatile-ids prints tracker IDs on changed docs' added lines =="
# The rule's decidable half: an added line of a durable doc carrying a card, outward or
# parked ID. Advisory, so the lane always exits 0. `card` is a legal ID suffix, so
# `GAP-card` is a hit by design; only the literal placeholder `xxxx` is exempt.
VI="$TMP/vi"
mkdir -p "$VI/docs/work" "$VI/docs/outward" "$VI/docs/specs" "$VI/plugins/p" "$VI/src"
printf '# Plan\n\nThe old DEBT-old1 line.\n' > "$VI/docs/plan.md"
printf '# Gone\n\nBody.\n' > "$VI/docs/gone.md"
printf '# Repo\n' > "$VI/README.md"
printf '# Plugin\n' > "$VI/plugins/p/README.md"
printf '# Work\n' > "$VI/docs/work/README.md"
printf '# GAP-abcd\n' > "$VI/docs/work/GAP-abcd.md"
printf '# Outward\n' > "$VI/docs/outward/README.md"
printf '# OUT-abcd\n' > "$VI/docs/outward/OUT-abcd.md"
printf '# Parked\n' > "$VI/docs/parked.md"
printf '# Test queue\n' > "$VI/docs/test-queue.md"
printf -- '---\ndimension: history\n---\n# Log\n' > "$VI/docs/specs/log.md"
(cd "$VI" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm base)
cat >> "$VI/docs/plan.md" <<'EOF'
See [OUT-011](../outward/OUT-011.md) for the reply.
Run git log --grep="DEBT-146" and read parked.md PARK-007.
Every entry carries an OUT-xxxx ID and a BUG-xxxx card.
XBUG-123 is a part number; so are BUG-Foo, GAP-fooBar, GAP-foo_bar and bug-123.
Fill it at GAP-card pickup.
```
BUG-fen1 inside a fence
```
BUG-1a2b opens this line, and the line ends with GAP-zz9
見BUG-cjk1。
The OUT-of-band note and BUG-abc-def.
EOF
rm -f "$VI/docs/gone.md"
printf 'Cites BUG-root1.\n' >> "$VI/README.md"
printf 'Cites BUG-plug1.\n' >> "$VI/plugins/p/README.md"
printf 'Cites BUG-wrk1.\n' >> "$VI/docs/work/README.md"
printf 'Cites BUG-wrk2.\n' >> "$VI/docs/work/GAP-abcd.md"
printf 'Cites BUG-out1.\n' >> "$VI/docs/outward/README.md"
printf 'Cites BUG-out2.\n' >> "$VI/docs/outward/OUT-abcd.md"
printf 'Cites BUG-prk1.\n' >> "$VI/docs/parked.md"
printf 'Cites BUG-tq1.\n' >> "$VI/docs/test-queue.md"
printf 'Cites BUG-hist1.\n' >> "$VI/docs/specs/log.md"
printf '# New\n\nCites BUG-new1.\n' > "$VI/docs/new.md"
printf 'Cites BUG-off1.\n' > "$VI/src/x.md"
vi_paths='docs/plan.md
docs/gone.md
README.md
plugins/p/README.md
docs/work/README.md
docs/work/GAP-abcd.md
docs/outward/README.md
docs/outward/OUT-abcd.md
docs/parked.md
docs/test-queue.md
docs/specs/log.md
docs/new.md
src/x.md'
got_vi="$(cd "$VI" && printf '%s\n' "$vi_paths" | bash "$LINKS" volatile-ids -)"; rc=$?
check "volatile-ids: exits 0 with hits (advisory)" [ "$rc" -eq 0 ]
vi_has() { printf '%s\n' "$got_vi" | grep -qxF "$(printf '%s\t%s\t%s' "$1" "$2" "$3")"; }
vi_noid() { ! printf '%s\n' "$got_vi" | grep -qF "$1"; }
check "volatile-ids: a linked ID on an added line reports doc, line, ID" vi_has docs/plan.md 4 OUT-011
vi_link_count="$(printf '%s\n' "$got_vi" | grep -c 'OUT-011' || true)"
check "volatile-ids: an ID repeated on one line reports once (got $vi_link_count)" [ "$vi_link_count" -eq 1 ]
check "volatile-ids: a git log --grep pointer's ID reports" vi_has docs/plan.md 5 DEBT-146
check "volatile-ids: a second ID on one line reports" vi_has docs/plan.md 5 PARK-007
check "volatile-ids: an unchanged line stays out" vi_noid DEBT-old1
check "volatile-ids: the literal OUT-xxxx placeholder is exempt" vi_noid OUT-xxxx
check "volatile-ids: the literal BUG-xxxx placeholder is exempt" vi_noid BUG-xxxx
check "volatile-ids: a word character before the prefix is no boundary (XBUG-123)" vi_noid BUG-123
check "volatile-ids: an uppercase first suffix character is no ID (BUG-Foo)" vi_noid BUG-Foo
check "volatile-ids: an uppercase later suffix character is no boundary (GAP-fooBar)" vi_noid GAP-foo
check "volatile-ids: a lowercase prefix is no ID (bug-123)" vi_noid bug-123
check "volatile-ids: GAP-card is a hit, card being a legal suffix" vi_has docs/plan.md 8 GAP-card
check "volatile-ids: an ID in a fenced block stays out" vi_noid BUG-fen1
check "volatile-ids: an ID at column 1 reports" vi_has docs/plan.md 12 BUG-1a2b
check "volatile-ids: an ID at line end reports" vi_has docs/plan.md 12 GAP-zz9
check "volatile-ids: a non-ASCII neighbour is a boundary" vi_has docs/plan.md 13 BUG-cjk1
check "volatile-ids: a hyphen ends an ID, no continuation (OUT-of-band reports OUT-of)" vi_has docs/plan.md 14 OUT-of
check "volatile-ids: a hyphen ends an ID, no continuation (BUG-abc-def reports BUG-abc)" vi_has docs/plan.md 14 BUG-abc
check "volatile-ids: the root README is on the surface" vi_has README.md 2 BUG-root1
check "volatile-ids: a plugin README is on the surface" vi_has plugins/p/README.md 2 BUG-plug1
check "volatile-ids: docs/work/ standing README is exempt" vi_noid BUG-wrk1
check "volatile-ids: a card thread is exempt" vi_noid BUG-wrk2
check "volatile-ids: docs/outward/ standing README is exempt" vi_noid BUG-out1
check "volatile-ids: an outward thread is exempt" vi_noid BUG-out2
check "volatile-ids: docs/parked.md is exempt" vi_noid BUG-prk1
check "volatile-ids: docs/test-queue.md is exempt" vi_noid BUG-tq1
check "volatile-ids: a dimension: history doc is exempt" vi_noid BUG-hist1
check "volatile-ids: an untracked new doc reads every line as added" vi_has docs/new.md 3 BUG-new1
check "volatile-ids: a markdown path off the doc surface reports too" vi_has src/x.md 1 BUG-off1
vi_count="$(printf '%s\n' "$got_vi" | grep -c . || true)"
check "volatile-ids: exactly the thirteen expected hits (got $vi_count)" [ "$vi_count" -eq 13 ]
got_vi_argv="$(cd "$VI" && bash "$LINKS" volatile-ids docs/new.md)"
check "volatile-ids: the argv form takes a path (got: $got_vi_argv)" [ "$got_vi_argv" = "$(printf 'docs/new.md\t3\tBUG-new1')" ]
got_vi_none="$(cd "$VI" && bash "$LINKS" volatile-ids 2>&1)"; rc=$?
check "volatile-ids: no path prints nothing, exit 0 (rc=$rc, got: $got_vi_none)" [ -z "$got_vi_none" -a "$rc" -eq 0 ]
usage_out="$(cd "$TMP" && bash "$LINKS" nosuchmode 2>&1)"
vi_usage() { printf '%s' "$usage_out" | grep -q 'volatile-ids'; }
vi_header() { grep -qE '^#   volatile-ids ' "$LINKS"; }
check "usage string registers the volatile-ids mode" vi_usage
check "header comment registers the volatile-ids mode" vi_header

echo "== doc-links: provenance lanes — volatile-ids reads every changed path, dates reads markdown and comment lines =="
# Both lanes share one exemption set: tracker paths, SESSION-STATE/, a dimension: history
# doc, and every glob in .claude/provenance-exempt (the .claude/doc-surface syntax).
VP="$TMP/vp"
mkdir -p "$VP/docs/specs" "$VP/src" "$VP/tests" "$VP/bench/sub" "$VP/SESSION-STATE" "$VP/.claude" "$VP/docs/work"
printf '# Plan\n\nOld day 2026-01-01 stays.\n' > "$VP/docs/plan.md"
printf 'echo ok # old BUG-old2 2026-02-02\n' > "$VP/src/a.sh"
printf -- '---\ndimension: history\n---\n# Log\n' > "$VP/docs/specs/log.md"
printf '# Work\n' > "$VP/docs/work/README.md"
printf '# bench\n' > "$VP/bench/f.txt"
printf '# deep\n' > "$VP/bench/sub/deep.txt"
printf '# ses\n' > "$VP/SESSION-STATE/s.md"
printf '# Tooling comment\n# on two lines\n\n  \n bench/*\r\ntests/fixture.test.sh\n' > "$VP/.claude/provenance-exempt"
printf '# fixture\n' > "$VP/tests/fixture.test.sh"
(cd "$VP" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm base)
cat >> "$VP/docs/plan.md" <<'EOF'
Shipped 2026-11-27 and 2026-11-28 here.
```
Fence date 2026-12-01 stays out.
```
Not a date: 12026-03-04 or 2026-03-045 or 1999-01-01.
EOF
cat >> "$VP/src/a.sh" <<'EOF'
# Fixed on 2026-03-03 because BUG-sh01 broke it.
  # indented comment with DEBT-sh02
echo "2026-04-04 BUG-sh03"
```
# fence marks mean nothing in code, GAP-sh04 2026-04-05
```
#!/usr/bin/env bash 2026-05-05
EOF
printf 'x = 1  # DEBT-py01 2026-06-06\n// 2026-07-07 note\n/* 2026-08-08 */\n * 2026-09-09 star\n-- 2026-10-10 sql\n; 2026-11-11 ini\n<!-- 2026-12-12 -->\n' > "$VP/src/b.js"
printf 'check "BUG-lbl1 asserts" true\n' > "$VP/tests/t.test.sh"
printf '# Cites BUG-bnc1 2026-01-02.\n' >> "$VP/bench/f.txt"
printf '# Cites BUG-bnc2 2026-01-03.\n' >> "$VP/bench/sub/deep.txt"
printf 'Cites BUG-ses1 2026-01-04.\n' >> "$VP/SESSION-STATE/s.md"
printf '# Cites BUG-fix1 2026-01-05.\n' >> "$VP/tests/fixture.test.sh"
printf 'Cites BUG-hist2 2026-01-06.\n' >> "$VP/docs/specs/log.md"
printf 'Cites BUG-wrk3 2026-01-07.\n' >> "$VP/docs/work/README.md"
vp_paths='docs/plan.md
src/a.sh
src/b.js
tests/t.test.sh
bench/f.txt
bench/sub/deep.txt
SESSION-STATE/s.md
tests/fixture.test.sh
docs/specs/log.md
docs/work/README.md'
got_vp="$(cd "$VP" && printf '%s\n' "$vp_paths" | bash "$LINKS" volatile-ids -)"; rc=$?
check "volatile-ids: exits 0 with hits on code paths (rc=$rc)" [ "$rc" -eq 0 ]
vp_has_id() { printf '%s\n' "$got_vp" | grep -qxF "$(printf '%s\t%s\t%s' "$1" "$2" "$3")"; }
vp_noid() { ! printf '%s\n' "$got_vp" | grep -qF "$1"; }
check "volatile-ids: an ID in a .sh comment line reports" vp_has_id src/a.sh 2 BUG-sh01
check "volatile-ids: an ID in an indented .sh comment reports" vp_has_id src/a.sh 3 DEBT-sh02
check "volatile-ids: an ID in a .sh string reports" vp_has_id src/a.sh 4 BUG-sh03
check "volatile-ids: backtick lines in code are no fence" vp_has_id src/a.sh 6 GAP-sh04
check "volatile-ids: an ID in a .js trailing comment reports" vp_has_id src/b.js 1 DEBT-py01
check "volatile-ids: a test label string reports" vp_has_id tests/t.test.sh 1 BUG-lbl1
check "volatile-ids: an unchanged code line stays out" vp_noid BUG-old2
check "volatile-ids: a provenance-exempt glob path stays out (CRLF entry)" vp_noid BUG-bnc1
check "volatile-ids: a glob's * crosses / (bench/sub/deep.txt)" vp_noid BUG-bnc2
check "volatile-ids: an exact-path glob entry stays out" vp_noid BUG-fix1
check "volatile-ids: SESSION-STATE/ stays out" vp_noid BUG-ses1
check "volatile-ids: a history doc stays out" vp_noid BUG-hist2
check "volatile-ids: docs/work/ stays out" vp_noid BUG-wrk3
vp_count="$(printf '%s\n' "$got_vp" | grep -c . || true)"
check "volatile-ids: exactly the six expected hits (got $vp_count)" [ "$vp_count" -eq 6 ]

got_dt="$(cd "$VP" && printf '%s\n' "$vp_paths" | bash "$LINKS" dates -)"; rc=$?
check "dates: exits 0 with hits (advisory, rc=$rc)" [ "$rc" -eq 0 ]
dt_has() { printf '%s\n' "$got_dt" | grep -qxF "$(printf '%s\t%s\t%s' "$1" "$2" "$3")"; }
dt_no() { ! printf '%s\n' "$got_dt" | grep -qF "$1"; }
check "dates: a markdown added line reports, one row per distinct date" dt_has docs/plan.md 4 2026-11-27
check "dates: a second date on one markdown line reports" dt_has docs/plan.md 4 2026-11-28
check "dates: a date in a markdown fence stays out" dt_no 2026-12-01
check "dates: a digit neighbour is no date" dt_no 2026-03-04
check "dates: a non-20xx year is no date" dt_no 1999-01-01
check "dates: an unchanged markdown date stays out" dt_no 2026-01-01
check "dates: a leading # comment in code reports" dt_has src/a.sh 2 2026-03-03
check "dates: a date in a non-comment code line is data" dt_no 2026-04-04
check "dates: a date after code on a line is data (trailing comment)" dt_no 2026-06-06
check "dates: backtick lines in code are no fence" dt_has src/a.sh 6 2026-04-05
check "dates: a shebang line is no comment" dt_no 2026-05-05
check "dates: an unchanged code date stays out" dt_no 2026-02-02
check "dates: a // comment reports" dt_has src/b.js 2 2026-07-07
check "dates: a /* comment reports" dt_has src/b.js 3 2026-08-08
check "dates: a * comment continuation reports" dt_has src/b.js 4 2026-09-09
check "dates: a -- comment reports" dt_has src/b.js 5 2026-10-10
check "dates: a ; comment reports" dt_has src/b.js 6 2026-11-11
check "dates: a <!-- comment reports" dt_has src/b.js 7 2026-12-12
check "dates: a provenance-exempt path stays out" dt_no 2026-01-02
check "dates: a glob's * crosses / (bench/sub/deep.txt)" dt_no 2026-01-03
check "dates: SESSION-STATE/ stays out" dt_no 2026-01-04
check "dates: an exact-path glob entry stays out" dt_no 2026-01-05
check "dates: a history doc stays out" dt_no 2026-01-06
check "dates: docs/work/ stays out" dt_no 2026-01-07
dt_count="$(printf '%s\n' "$got_dt" | grep -c . || true)"
check "dates: exactly the ten expected hits (got $dt_count)" [ "$dt_count" -eq 10 ]
printf 'Untracked 2026-02-03.\n' > "$VP/docs/new.md"
check "dates: an untracked new doc reads every line as added" [ "$(cd "$VP" && bash "$LINKS" dates docs/new.md)" = "$(printf 'docs/new.md\t1\t2026-02-03')" ]
got_dt_none="$(cd "$VP" && bash "$LINKS" dates 2>&1)"; rc=$?
check "dates: no path prints nothing, exit 0 (rc=$rc, got: $got_dt_none)" [ -z "$got_dt_none" -a "$rc" -eq 0 ]
usage_out="$(cd "$TMP" && bash "$LINKS" nosuchmode 2>&1)"
dt_usage() { printf '%s' "$usage_out" | grep -q '| dates '; }
dt_header() { grep -qE '^#   dates ' "$LINKS"; }
check "dates: usage string registers the mode" dt_usage
check "dates: header comment registers the mode" dt_header

echo "== doc-links: BUG-wnav — term-uses and volatile-ids read a committed range through DOCLINK_DIFF_RANGE =="
# The commit door's `range` entry runs on a clean checkout of the integration tip, so
# `git diff HEAD` is empty there: the added-line lanes must read `<base-tip> <tip>`.
RG="$TMP/rg"
mkdir -p "$RG/docs"
cat > "$RG/docs/terminology.md" <<'EOF'
# Terminology

**Runway**: The generic harness a repo installs.
EOF
printf '# Plan\n\nThe runway was here before the landing.\n' > "$RG/docs/plan.md"
(cd "$RG" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm base)
printf 'The RUNWAY landed with BUG-land1.\n' >> "$RG/docs/plan.md"
(cd "$RG" && git add -A && git -c user.name=t -c user.email=t@t commit -qm landed)
rg_tu_want="$(printf 'docs/plan.md\t4\tterm\tRUNWAY\tRunway')"
rg_vi_want="$(printf 'docs/plan.md\t4\tBUG-land1')"
got_rg_tu="$(cd "$RG" && DOCLINK_DIFF_RANGE='HEAD~1 HEAD' bash "$LINKS" term-uses docs/plan.md)"
check "term-uses: DOCLINK_DIFF_RANGE reads the range's added lines on a clean tree (got: $got_rg_tu)" [ "$got_rg_tu" = "$rg_tu_want" ]
got_rg_vi="$(cd "$RG" && DOCLINK_DIFF_RANGE='HEAD~1 HEAD' bash "$LINKS" volatile-ids docs/plan.md)"
check "volatile-ids: DOCLINK_DIFF_RANGE reads the range's added lines on a clean tree (got: $got_rg_vi)" [ "$got_rg_vi" = "$rg_vi_want" ]
got_rg_none="$(cd "$RG" && bash "$LINKS" term-uses docs/plan.md; bash "$LINKS" volatile-ids docs/plan.md)"
check "term-uses / volatile-ids: no knob on a clean tree reads HEAD, so nothing (got: $got_rg_none)" [ -z "$got_rg_none" ]
rg_header() { grep -qE '^#.*DOCLINK_DIFF_RANGE.*term-uses' "$LINKS" || grep -qE '^#.*term-uses.*DOCLINK_DIFF_RANGE' "$LINKS"; }
check "header comment names DOCLINK_DIFF_RANGE for term-uses" rg_header

echo "== doc-links: GAP-ha7m — .claude/doc-surface declares extra surface globs =="
# A repo whose caller-facing prose lives outside docs/ declares it in .claude/doc-surface:
# one glob per line, relative to repo root, `*` crossing `/`, only `*.md` entries
# counted, `#` comments and blank lines ignored. Every surface lane inherits the
# declaration through collect_surface; an absent or empty file keeps the built-in set.
mk_ds_tree() { # mk_ds_tree <dir> — the same tree with and without a declaration
  mkdir -p "$1/docs" "$1/kinds/sub" "$1/notes" "$1/other" "$1/comment" "$1/plugins/p"
  printf '# Doc A\n\n## Known\n\nBroken: [b](nope.md).\n' > "$1/docs/a.md"
  printf '# Repo\n' > "$1/README.md"
  printf '# Plugin p\n' > "$1/plugins/p/README.md"
  # `fine` bare in the span, not `--fine`: isword() counts `-` as a word character, so
  # `hits fine` never matches inside `--fine` — the hits lane matches terms, not flags.
  printf '# Kind X\n\nPass `fine` to [a](../docs/a.md#known).\nBroken: [k](gone.md).\nOpen BUG-kind1 here.\n' > "$1/kinds/x.md"
  printf '# Kind Y\n' > "$1/kinds/sub/y.md"
  printf 'not markdown\n' > "$1/notes/n.txt"
  printf '# Other\n' > "$1/other/o.md"
  printf '# Comment\n' > "$1/comment/c.md"
}
DS="$TMP/ds"; mk_ds_tree "$DS"
mkdir -p "$DS/.claude"
printf '%s\n' '# extra surface for this repo' '#comment/*.md' '' 'kinds/*.md' 'notes/*.txt' 'other/*' '  docs/*.md  ' > "$DS/.claude/doc-surface"

got_ds_check="$(cd "$DS" && bash "$LINKS" check 2>/dev/null)"
check "doc-surface: check walks a declared kinds/x.md (got: $got_ds_check)" \
  sh -c 'printf "%s\n" "$1" | grep -qxF "kinds/x.md:4: kinds/gone.md — path not found"' _ "$got_ds_check"
check "doc-surface: a glob overlapping the built-in set walks the doc once (got: $got_ds_check)" \
  [ "$(printf '%s\n' "$got_ds_check" | grep -c '^docs/a\.md:')" -eq 1 ]
got_ds_hits="$(cd "$DS" && bash "$LINKS" hits fine)"
check "doc-surface: hits reaches a declared kinds/x.md (got: $got_ds_hits)" [ "$got_ds_hits" = "kinds/x.md" ]
got_ds_refs="$(cd "$DS" && bash "$LINKS" refs docs/a.md)"
check "doc-surface: refs lists a declared citer (got: $got_ds_refs)" [ "$got_ds_refs" = "kinds/x.md" ]
got_ds_self="$(cd "$DS" && bash "$LINKS" self kinds/x.md kinds/sub/y.md other/o.md comment/c.md notes/n.txt)"
check "doc-surface: self keeps declared docs, \`*\` crossing / (got: $got_ds_self)" \
  [ "$got_ds_self" = "$(printf 'kinds/sub/y.md\nkinds/x.md')" ]
got_ds_vi="$(cd "$DS" && bash "$LINKS" volatile-ids kinds/x.md)"
check "doc-surface: volatile-ids reads a declared doc (got: $got_ds_vi)" \
  [ "$got_ds_vi" = "$(printf 'kinds/x.md\t5\tBUG-kind1')" ]
got_ds_closure="$(cd "$DS" && bash "$LINKS" closure docs/a.md)"
exp_ds_closure="README.md
kinds/sub/y.md
kinds/x.md
plugins/p/README.md"
check "doc-surface: closure = built-in + declared, comment / non-.md globs ignored (got: $got_ds_closure)" \
  [ "$got_ds_closure" = "$exp_ds_closure" ]

# No declaration: today's set exactly. An empty or comment-only file reads the same.
exp_builtin="README.md
docs/a.md
plugins/p/README.md"
NODS="$TMP/nods"; mk_ds_tree "$NODS"
got_nods="$(cd "$NODS" && bash "$LINKS" closure none.md)"
check "doc-surface: absent file keeps the built-in surface exactly (got: $got_nods)" [ "$got_nods" = "$exp_builtin" ]
got_nods_hits="$(cd "$NODS" && bash "$LINKS" hits fine)"
check "doc-surface: absent file leaves kinds/ off hits (got: $got_nods_hits)" [ -z "$got_nods_hits" ]
mkdir -p "$NODS/.claude"; printf '%s\n' '# nothing declared' '' > "$NODS/.claude/doc-surface"
got_empty="$(cd "$NODS" && bash "$LINKS" closure none.md)"
check "doc-surface: comment-only file keeps the built-in surface exactly (got: $got_empty)" [ "$got_empty" = "$exp_builtin" ]

echo "== doc-links: BUG-q2jy — grep-scope demotes an over-ceiling code-origin term and adds the diff's identifiers =="
# The grep lane as one mode: head terms per path; a term from a path off the doc surface
# that alone hits more than 8 docs matches as a hub stem (bare token in a code span) and,
# where its path is a modified file, the symbol-shaped identifiers on the changed lines
# join the term list. Nothing demoted → the output is `terms - | hits -` exactly.
# Fixture: nine docs name every hub path in path shape, so each hub term counts 9.
# The mode's two diff knobs are read from the environment: an inherited value would aim
# every default-source case below at another repo's diff, so both start unset.
unset DOCLINK_DIFF_REPO DOCLINK_DIFF_RANGE
GS="$TMP/gs"
mkdir -p "$GS/docs" "$GS/scripts" "$GS/levels"
gs_i=1
while [ "$gs_i" -le 9 ]; do
  # shellcheck disable=SC2016
  printf '# D%s\n\nSee `scripts/game.gd`, `scripts/fresh.gd`, `scripts/gone.gd`, `scripts/moved.gd`, `docs/guide.md` and `levels/Arena.tscn`.\n' \
    "$gs_i" > "$GS/docs/d0$gs_i.md"
  gs_i=$((gs_i + 1))
done
gs_doc() { printf '# %s\n\nNames `%s` here.\n' "$1" "$2" > "$GS/docs/$1.md"; }   # gs_doc <stem> <code-span text>
gs_doc const PLAY_TS_BY_VIEW
gs_doc keep KEEP_ME
printf '# Guide\n\nStart.\n' > "$GS/docs/guide.md"
printf 'const KEEP_ME := 1\nfunc tune_speed():\n\tvar old_knob = 2\n\tconst PLAY_TS_BY_VIEW := {"LV58": 1.0}\n' > "$GS/scripts/game.gd"
printf 'const GONE_CONST = 1\n' > "$GS/scripts/gone.gd"
printf 'const MOVED_CONST = 1\nvar filler_a = 1\nvar filler_b = 2\nvar filler_c = 3\nvar filler_d = 4\n' > "$GS/scripts/oldname.gd"
printf '[node name="Root"]\n' > "$GS/levels/Arena.tscn"
(cd "$GS" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm base) >/dev/null 2>&1
gs_nine="docs/d01.md
docs/d02.md
docs/d03.md
docs/d04.md
docs/d05.md
docs/d06.md
docs/d07.md
docs/d08.md
docs/d09.md"
gs_scope() { (cd "$GS" && printf '%s\n' "$@" | bash "$LINKS" grep-scope - 2>&1); }             # gs_scope <path>...
gs_byterm() { (cd "$GS" && printf '%s\n' "$@" | bash "$LINKS" grep-scope --by-term - 2>&1); }
gs_head() { (cd "$GS" && printf '%s\n' "$@" | bash "$LINKS" terms - | bash "$LINKS" hits -); }
gs_head_byterm() { (cd "$GS" && printf '%s\n' "$@" | bash "$LINKS" terms - | bash "$LINKS" hits --by-term -); }
gs_eq() { # gs_eq <desc> <expected> <got>
  if [ "$2" = "$3" ]; then ok "$1"; else
    bad "$1"
    printf 'expected:\n%s\ngot:\n%s\n' "$2" "$3" | sed 's/^/        /'
  fi
}
gs_in()  { printf '%s\n' "$got_gs" | grep -qxF "docs/$1.md"; }
gs_out() { ! gs_in "$1"; }

# (a) value edit inside a hub code file: one changed line, under `func tune_speed():`.
printf 'const KEEP_ME := 1\nfunc tune_speed():\n\tvar old_knob = 2\n\tconst PLAY_TS_BY_VIEW := {"LV58": 1.5}\n' > "$GS/scripts/game.gd"
gs_eq "grep-scope fixture premise: \`terms | hits\` puts all nine path-mention docs in scope for scripts/game.gd" "$gs_nine" "$(gs_head scripts/game.gd)"
gs_eq "grep-scope (a): hub code file over the ceiling, value edit -> only the doc naming the changed constant" "docs/const.md" "$(gs_scope scripts/game.gd)"
gs_eq "grep-scope (a): the argument form prints the same scope as the stdin form" "docs/const.md" "$(cd "$GS" && bash "$LINKS" grep-scope scripts/game.gd 2>&1)"
# (h) attribution: final term list, demoted term marked with its post-demotion count.
gs_eq "grep-scope (h): --by-term lists the final terms and marks the demoted one (game, post-demotion count 0)" \
  "$(printf 'PLAY_TS_BY_VIEW\t1\nLV58\t0\ngame\t0\tdemoted\ntune_speed\t0')" "$(gs_byterm scripts/game.gd)"
# The hunk header's trailing context is a token source too.
gs_doc ctx tune_speed
gs_eq "grep-scope: an identifier on the hunk header's trailing context (tune_speed) joins the terms" \
  "$(printf 'docs/const.md\ndocs/ctx.md')" "$(gs_scope scripts/game.gd)"
# (g) the demoted stem as a bare token in a code span still counts; the nine path mentions do not.
gs_doc bare game
got_gs="$(gs_scope scripts/game.gd)"
check "grep-scope (g): a bare-token code-span mention of the demoted stem (\`game\`) still counts" gs_in bare
check "grep-scope (g): a path mention of the demoted stem (\`scripts/game.gd\` in d01) does not count" gs_out d01
check "grep-scope (g): --by-term counts the bare mention on the demoted term (game 1 demoted)" \
  grep -qxF "$(printf 'game\t1\tdemoted')" <<< "$(gs_byterm scripts/game.gd)"

# (b) at the ceiling exactly (8 docs) nothing is demoted: byte-identical to `terms | hits`.
rm -f "$GS/docs/d09.md" "$GS/docs/bare.md"
got_gs="$(gs_scope scripts/game.gd)"
gs_eq "grep-scope (b): term hits 8 docs (= ceiling) -> not demoted, output identical to \`terms | hits\`" "$(gs_head scripts/game.gd)" "$got_gs"
check "grep-scope (b): the undemoted scope is the 8 path-mention docs (got $(printf '%s\n' "$got_gs" | grep -c .))" [ "$(printf '%s\n' "$got_gs" | grep -c .)" -eq 8 ]
gs_eq "grep-scope (b): --by-term with nothing demoted is identical to \`terms | hits --by-term\`" "$(gs_head_byterm scripts/game.gd)" "$(gs_byterm scripts/game.gd)"
git -C "$GS" checkout -q -- docs/d09.md

# (f) token shape. One changed line carries every shape; one doc per token names the input.
printf 'const KEEP_ME := 1\nfunc tune_speed():\n\tvar new_knob = plainword + X_1 + SKILL + 9lives_x + FOO_BAR + lv58x + camelCase\n\tconst PLAY_TS_BY_VIEW := {"LV58": 1.5}\n' > "$GS/scripts/game.gd"
gs_doc tok-plain plainword
gs_doc tok-short X_1
gs_doc tok-generic SKILL
# shellcheck disable=SC2016
printf '# tok-digit\n\nNames `9lives_x` and `lives_x` here.\n' > "$GS/docs/tok-digit.md"
gs_doc tok-upper FOO_BAR
gs_doc tok-digitin lv58x
gs_doc tok-camel camelCase
gs_doc tok-removed old_knob
got_gs="$(gs_scope scripts/game.gd)"
check "grep-scope (f): a plain lowercase word (plainword) adds nothing" gs_out tok-plain
check "grep-scope (f): a 3-char token (X_1) adds nothing" gs_out tok-short
check "grep-scope (f): a term_generic word (SKILL) adds nothing" gs_out tok-generic
check "grep-scope (f): a digit-leading run (9lives_x) adds nothing, whole or with the digits stripped" gs_out tok-digit
check "grep-scope (f): FOO_BAR (underscore) is added" gs_in tok-upper
check "grep-scope (f): lv58x (digit) is added" gs_in tok-digitin
check "grep-scope (f): camelCase (inner uppercase) is added" gs_in tok-camel
check "grep-scope (f): an identifier on a removed line (old_knob) is added" gs_in tok-removed
check "grep-scope (f): an identifier on an unchanged line (KEEP_ME) adds nothing" gs_out keep
gs_scope_f="$got_gs"

# (c) only a modified file demotes. A term whose path the diff shows as added, deleted
# or renamed — or does not show at all — stays undemoted over the ceiling: its nine
# path-mention docs stay in scope and no identifier joins (the id-* docs stay out).
gs_eq "grep-scope (c): an unchanged tracked path (no diff) is not demoted (scripts/gone.gd, 9 docs)" "$(printf 'gone\t9')" "$(gs_byterm scripts/gone.gd)"
gs_eq "grep-scope (c): an unchanged tracked path's scope is \`terms | hits\` exactly — the nine path-mention docs" "$gs_nine" "$(gs_scope scripts/gone.gd)"
printf 'const FRESH_CONST = 1\n' > "$GS/scripts/fresh.gd"
gs_doc id-fresh FRESH_CONST
gs_eq "grep-scope (c): an untracked (added) path is not demoted (scripts/fresh.gd, 9 docs)" "$(printf 'fresh\t9')" "$(gs_byterm scripts/fresh.gd)"
gs_eq "grep-scope (c): an untracked (added) path's scope is \`terms | hits\` exactly — FRESH_CONST's doc stays out" "$(gs_head scripts/fresh.gd)" "$(gs_scope scripts/fresh.gd)"
git -C "$GS" add scripts/fresh.gd >/dev/null 2>&1
gs_eq "grep-scope (c): a staged new path is not demoted (scripts/fresh.gd, 9 docs)" "$(printf 'fresh\t9')" "$(gs_byterm scripts/fresh.gd)"
gs_eq "grep-scope (c): a staged new path's scope is the nine path-mention docs" "$gs_nine" "$(gs_scope scripts/fresh.gd)"
rm -f "$GS/scripts/gone.gd"
gs_doc id-gone GONE_CONST
gs_eq "grep-scope (c): a deleted path is not demoted (scripts/gone.gd, 9 docs)" "$(printf 'gone\t9')" "$(gs_byterm scripts/gone.gd)"
gs_eq "grep-scope (c): a deleted path's scope is \`terms | hits\` exactly — the docs citing the deleted path stay in" "$(gs_head scripts/gone.gd)" "$(gs_scope scripts/gone.gd)"
git -C "$GS" mv scripts/oldname.gd scripts/moved.gd
printf 'const MOVED_CONST = 2\nvar filler_a = 1\nvar filler_b = 2\nvar filler_c = 3\nvar filler_d = 4\n' > "$GS/scripts/moved.gd"
gs_doc id-moved MOVED_CONST
gs_eq "grep-scope (c): a renamed-and-edited path is not demoted (scripts/moved.gd, 9 docs)" "$(printf 'moved\t9')" "$(gs_byterm scripts/moved.gd)"
gs_eq "grep-scope (c): a renamed-and-edited path's scope is the nine path-mention docs" "$gs_nine" "$(gs_scope scripts/moved.gd)"

# (d) a doc-origin term over the ceiling is not demoted, and its changed line adds nothing.
# shellcheck disable=SC2016
printf 'The `GUIDE_TOKEN` rule.\n' >> "$GS/docs/guide.md"
gs_doc id-guide GUIDE_TOKEN
gs_eq "grep-scope (d): a doc-origin term over the ceiling (docs/guide.md, 9 docs) is not demoted" "$(printf 'guide\t9')" "$(gs_byterm docs/guide.md)"
gs_eq "grep-scope (d): its scope is \`terms | hits\` exactly" "$(gs_head docs/guide.md)" "$(gs_scope docs/guide.md)"

# (e) a Godot asset term is never demoted.
printf 'ARENA_NODE = 1\n' >> "$GS/levels/Arena.tscn"
gs_doc id-arena ARENA_NODE
gs_eq "grep-scope (e): a Godot asset term over the ceiling (levels/Arena.tscn, 9 docs) is never demoted" "$(printf 'Arena.tscn\t9')" "$(gs_byterm levels/Arena.tscn)"
gs_eq "grep-scope (e): its scope is \`terms | hits\` exactly" "$(gs_head levels/Arena.tscn)" "$(gs_scope levels/Arena.tscn)"

# A mixed list is the union: the doc term keeps its nine, the demoted code term adds its identifiers' docs.
got_gs="$(gs_scope scripts/game.gd docs/guide.md)"
gs_mixed() { gs_in d01 && gs_in const && gs_in tok-upper && gs_out id-guide && gs_out tok-plain; }
check "grep-scope: a mixed list unions the undemoted doc term's docs with the demoted term's identifier docs" gs_mixed

# One term, several paths: every path yielding it must be a modified code file. A
# doc-surface path, or a second code path the diff does not show as modified, keeps
# the term undemoted even though scripts/game.gd alone would demote it.
printf '# Game\n\nStart.\n' > "$GS/docs/game.md"
gs_eq "grep-scope: a term from a doc-surface path and a modified code path (docs/game.md + scripts/game.gd) is not demoted" \
  "$(printf 'game\t9')" "$(gs_byterm scripts/game.gd docs/game.md)"
gs_eq "grep-scope: that pair's scope is \`terms | hits\` exactly" "$(gs_head scripts/game.gd docs/game.md)" "$(gs_scope scripts/game.gd docs/game.md)"
rm -f "$GS/docs/game.md"
mkdir -p "$GS/tools"; printf 'const TOOL_CONST = 1\n' > "$GS/tools/game.gd"
gs_eq "grep-scope: a term from a modified code path and an untracked one (scripts/game.gd + tools/game.gd) is not demoted" \
  "$(printf 'game\t9')" "$(gs_byterm scripts/game.gd tools/game.gd)"
gs_eq "grep-scope: that pair's scope is the nine path-mention docs" "$gs_nine" "$(gs_scope scripts/game.gd tools/game.gd)"
rm -rf "$GS/tools"

got_gs="$(cd "$GS" && bash "$LINKS" grep-scope 2>&1)"; rc=$?
gs_silent() { [ "$rc" -eq 0 ] && [ -z "$got_gs" ]; }
check "grep-scope with no paths prints nothing, exit 0 (rc=$rc, got: $got_gs)" gs_silent
got_gs="$(cd "$GS" && printf 'tests/x.sh\n' | bash "$LINKS" grep-scope --by-term - 2>&1)"; rc=$?
check "grep-scope --by-term over a list that yields no term prints nothing, exit 0 (rc=$rc, got: $got_gs)" gs_silent

# Injectable diff source (the bench replays a historical commit without a worktree).
(cd "$GS" && git add -A && git -c user.name=t -c user.email=t@t commit -qm change) >/dev/null 2>&1
gs_eq "grep-scope: a clean tree has no diff against HEAD, so nothing is modified and the term is not demoted" "$(printf 'game\t9')" "$(gs_byterm scripts/game.gd)"
gs_eq "grep-scope: DOCLINK_DIFF_RANGE='HEAD~1 HEAD' replays the commit's own diff" "$gs_scope_f" \
  "$(cd "$GS" && DOCLINK_DIFF_RANGE='HEAD~1 HEAD' bash "$LINKS" grep-scope scripts/game.gd 2>&1)"
mkdir -p "$TMP/gs-tree"; cp -r "$GS/docs" "$TMP/gs-tree/docs"
gs_eq "grep-scope: DOCLINK_DIFF_REPO reads the diff from another repo than the cwd doc surface" "$gs_scope_f" \
  "$(cd "$TMP/gs-tree" && DOCLINK_DIFF_REPO="$GS" DOCLINK_DIFF_RANGE='HEAD~1 HEAD' bash "$LINKS" grep-scope scripts/game.gd 2>&1)"
# A failed status read shows no path as modified: nothing is demoted, the scope is
# `terms | hits`, exit 0. Same range as the replay above, where the term does demote.
gs_plain="$(gs_head scripts/game.gd)"
got_gs="$(cd "$GS" && DOCLINK_DIFF_REPO="$TMP/gs-no-such-repo" DOCLINK_DIFF_RANGE='HEAD~1 HEAD' bash "$LINKS" grep-scope scripts/game.gd 2>&1)"; rc=$?
gs_eq "grep-scope: git fails on DOCLINK_DIFF_REPO (no such directory) -> not demoted, output identical to \`terms | hits\`" "$gs_plain" "$got_gs"
check "grep-scope: that failed status read still exits 0 (rc=$rc)" [ "$rc" -eq 0 ]
gs_eq "grep-scope: the failed-read scope is the nine path-mention docs" "$gs_nine" "$got_gs"
got_gs="$(cd "$GS" && DOCLINK_DIFF_RANGE='no-such-rev HEAD' bash "$LINKS" grep-scope scripts/game.gd 2>&1)"; rc=$?
gs_eq "grep-scope: git fails on a bad DOCLINK_DIFF_RANGE -> not demoted, output identical to \`terms | hits\`" "$gs_plain" "$got_gs"
check "grep-scope: the bad-range run exits 0 (rc=$rc)" [ "$rc" -eq 0 ]

usage_out="$(cd "$TMP" && bash "$LINKS" nosuchmode 2>&1)"
gs_usage() { printf '%s' "$usage_out" | grep -q 'grep-scope \[--by-term\]'; }
gs_header() { grep -qE '^#   grep-scope ' "$LINKS" && grep -qE '^#.*DOCLINK_DIFF_RANGE' "$LINKS" && grep -qE '^#.*DOCLINK_DIFF_REPO' "$LINKS"; }
check "usage string registers the grep-scope mode" gs_usage
check "header comment registers the grep-scope mode and its two diff knobs" gs_header
gs_ceiling="$(grep -cE '^GREP_SCOPE_CEILING=8([^0-9]|$)' "$LINKS" || true)"
check "grep-scope: the ceiling is one named constant, 8 (got $gs_ceiling definitions)" [ "$gs_ceiling" -eq 1 ]
# Ceiling pin: the script's constant and the commit door's §3 "Scope ceiling" bullet
# state one number; a change to either side alone fails here.
gs_skill_ceiling="$(grep -oE 'At or under \*\*[0-9]+\*\* docs' "$REPO/plugins/super-bootstrap/skills/commit/SKILL.md" | tr -cd '0-9\n')"
gs_script_ceiling="$(sed -n 's/^GREP_SCOPE_CEILING=\([0-9][0-9]*\).*/\1/p' "$LINKS")"
gs_ceiling_pin() { [ -n "$gs_skill_ceiling" ] && [ "$gs_skill_ceiling" = "$gs_script_ceiling" ]; }
check "grep-scope: GREP_SCOPE_CEILING (got '$gs_script_ceiling') equals SKILL.md §3 'At or under **N** docs' (got '$gs_skill_ceiling')" gs_ceiling_pin
# Locale pin: GREPSCOPE_TOKEN_AWK calls tolower() without the lead-byte probe, which the
# dialect rule allows only on ASCII input under LC_ALL=C — so its one caller must set it.
gs_lc_pin() { grep -qF '| LC_ALL=C awk -v GENERIC="$GENERIC_WORDS" "$GREPSCOPE_TOKEN_AWK"' "$LINKS"; }
check "grep-scope: GREPSCOPE_TOKEN_AWK runs under LC_ALL=C (its tolower() takes no lead-byte probe)" gs_lc_pin

echo "== doc-links: an invalid UTF-8 byte in doc text never empties a lane =="
# A char-mode awk in a UTF-8 locale (macOS one-true-awk) aborts on an invalid byte
# with "towc: multibyte conversion failure"; behind a pipe that read as an empty lane,
# exit 0 — a silent miss. Run under a UTF-8 locale so the abort can bite where the
# host awk has one; gawk and mawk never abort, so there these cases pass either way,
# and the stderr warning — printed only when the slug pass aborts — is checked only
# where a probe shows the host awk aborts.
U8="$(locale -a 2>/dev/null | grep -iE '^(en_US|C)\.utf-?8$' | head -n 1)"
U8="${U8:-${LC_ALL:-${LANG:-C}}}"
u8_aborts=0
printf 'a\344\270b\n' | LC_ALL="$U8" awk '{ print tolower($0) }' >/dev/null 2>&1 || u8_aborts=1
UB="$TMP/u8"
mkdir -p "$UB/docs" "$UB/src" "$UB/plugins/p/agents"
printf '# A\n\nSee `widget` here.\n' > "$UB/docs/a.md"
printf '# B\n\n中文 ok `widget`\n' > "$UB/docs/b.md"
printf '# C\n\nbad \344\270 byte `widget`\n\nGone: [x](nope.md).\n' > "$UB/docs/c.md"
printf '# T\n\nbad \344\270 byte\n\n## Target Heading\n' > "$UB/docs/t.md"
printf '# D\n\nSee [y](t.md#target-heading).\n' > "$UB/docs/d.md"
printf '# Terms\n\nbad \344\270 byte\n\n**Widget**: a thing.\n_Avoid_: gizmo\n' > "$UB/docs/terminology.md"
printf '# E\n\nStart.\n' > "$UB/docs/e.md"
printf '# P\n\nbad \344\270 byte\n\nStale: `agents/alpha.md` (Opus).\n' > "$UB/docs/p.md"
printf -- '---\ndescription: fixture \344\270 agent\nmodel: sonnet\n---\n' > "$UB/plugins/p/agents/alpha.md"
echo x > "$UB/src/widget.sh"
(cd "$UB" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm base)
printf 'bad \344\270 byte\nThe gizmo BUG-u8a1 on 2026-11-30.\n' >> "$UB/docs/e.md"
u8_docs="$(printf 'docs/a.md\ndocs/b.md\ndocs/c.md')"
got="$(cd "$UB" && echo widget | LC_ALL="$U8" bash "$LINKS" hits - 2>"$TMP/u8.err")"
check "invalid byte: hits lists every doc naming the term, the bad-byte doc included (got: $got | $(cat "$TMP/u8.err"))" [ "$got" = "$u8_docs" ]
got="$(cd "$UB" && echo src/widget.sh | LC_ALL="$U8" bash "$LINKS" grep-scope - 2>"$TMP/u8.err")"
check "invalid byte: grep-scope lists every doc naming the term (got: $got | $(cat "$TMP/u8.err"))" [ "$got" = "$u8_docs" ]
got="$(cd "$UB" && LC_ALL="$U8" bash "$LINKS" check 2>"$TMP/u8.err")"; rc=$?
check "invalid byte: check reports the broken link past the bad byte, exit 1 (rc=$rc, got: $got)" \
  [ "$rc" -eq 1 -a "$got" = "docs/c.md:5: docs/nope.md — path not found" ]
u8_warn() { grep -qF 'doc-links: docs/t.md: awk failed (invalid multibyte text?)' "$TMP/u8.err"; }
if [ "$u8_aborts" -eq 1 ]; then
  check "invalid byte: a slug table derived byte-wise names its file on stderr ($(cat "$TMP/u8.err"))" u8_warn
else
  echo "  note: skipped — host awk does not abort on an invalid byte under $U8 (no slug re-run to warn about)"
fi
got="$(cd "$UB" && LC_ALL="$U8" bash "$LINKS" anchors docs/t.md +5 2>/dev/null)"
check "invalid byte: anchors slugs the heading past the bad byte (got: $got)" [ "$got" = "target-heading" ]
got="$(cd "$UB" && LC_ALL="$U8" bash "$LINKS" terminology 2>&1)"
check "invalid byte: terminology reads the entry past the bad byte (got: $got)" \
  [ "$got" = "$(printf 'term\tWidget\navoid\tgizmo\tWidget')" ]
got="$(cd "$UB" && echo docs/e.md | LC_ALL="$U8" bash "$LINKS" term-uses - 2>&1)"
check "invalid byte: term-uses reports the candidate past the bad byte (got: $got)" \
  [ "$got" = "$(printf 'docs/e.md\t5\tavoid\tgizmo\tWidget')" ]
got="$(cd "$UB" && echo docs/e.md | LC_ALL="$U8" bash "$LINKS" volatile-ids - 2>&1)"
check "invalid byte: volatile-ids reports the ID past the bad byte (got: $got)" \
  [ "$got" = "$(printf 'docs/e.md\t5\tBUG-u8a1')" ]
got="$(cd "$UB" && echo docs/e.md | LC_ALL="$U8" bash "$LINKS" dates - 2>&1)"
check "invalid byte: dates reports the date past the bad byte (got: $got)" \
  [ "$got" = "$(printf 'docs/e.md\t5\t2026-11-30')" ]
got="$(cd "$UB" && LC_ALL="$U8" bash "$LINKS" pins 2>&1)"; rc=$?
check "invalid byte: pins reports the stale tier past the bad byte, bad-byte agent frontmatter read (rc=$rc, got: $got)" \
  [ "$rc" -eq 1 -a "$got" = "$(printf 'docs/p.md:5\topus\tsonnet\tplugins/p/agents/alpha.md')" ]

echo "== doc-links: BUG-045 — whole-surface check under a generous wall-clock ceiling =="
now_ns="$(date +%s%N 2>/dev/null || true)"
case "$now_ns" in
  ''|*[!0-9]*)
    echo "  note: skipped — 'date +%s%N' unavailable on this host (no nanosecond clock)" ;;
  *)
    mkdir -p "$TMP/perf/docs/gen"
    i=1
    while [ "$i" -le 50 ]; do
      f="$(printf 'f%02d' "$i")"
      {
        printf '# %s\n\n' "$f"
        j=1
        while [ "$j" -le 30 ]; do
          printf '## Section %02d\n\nBody %s %s.\n\n' "$j" "$f" "$j"
          j=$((j + 1))
        done
        k=1
        while [ "$k" -le 20 ]; do
          t=$(( (i + k) % 50 + 1 ))
          printf 'Link %s: [l](../gen/%s.md#section-%02d).\n' "$k" "$(printf 'f%02d' "$t")" "$k"
          k=$((k + 1))
        done
      } > "$TMP/perf/docs/gen/$f.md"
      i=$((i + 1))
    done
    ceiling_s=30
    t0="$(date +%s%N)"
    if command -v timeout >/dev/null 2>&1; then
      (cd "$TMP/perf" && timeout "$ceiling_s" bash "$LINKS" check) >/dev/null 2>&1; prc=$?
    else
      (cd "$TMP/perf" && bash "$LINKS" check) >/dev/null 2>&1; prc=$?
    fi
    t1="$(date +%s%N)"
    elapsed_ms=$(( (t1 - t0) / 1000000 ))
    if [ "$prc" -eq 0 ] && [ "$elapsed_ms" -lt $((ceiling_s * 1000)) ]; then
      ok "50 docs x 30 headings x 20 anchored cross-links: check in ${elapsed_ms}ms (< ${ceiling_s}s)"
    else
      bad "50 docs x 30 headings x 20 anchored cross-links: check took ${elapsed_ms}ms (ceiling ${ceiling_s}s, rc=$prc)"
    fi
    ;;
esac
echo
echo "RESULT: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
