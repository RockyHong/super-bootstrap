#!/usr/bin/env bash
# L1 unit tests for parked-expiry.sh — the expiry check behind /super-bootstrap:needs-me.
# Targets the PLUGIN ASSET (source of truth).
#
# Contract pinned here:
#   - `parked-expiry.sh [parked.md] [today]` prints `ID<TAB>exit-date` for each `### PARK-…`
#     entry whose exit date is on or before today, in file order; nothing when none.
#   - Exit date = the entry's `**Expires:**` date when it carries one, else `**Logged:**` + 90 days.
#   - Text after the Expires date (` — reason`) is ignored; CRLF line ends are tolerated.
#   - Only entries under `## Entries` count: an entry-shaped line in the header's code fence,
#     or below `## Sweep log`, never prints.
#   - An entry with no valid date is skipped with a stderr line naming its ID, and the run
#     still exits 0. No valid date = absent, impossible (2026-02-30), or an Expires line
#     holding no date.
#   - File absent -> exit 0, no output. Bad today argument -> exit 1.
#
# Usage: bash tests/parked-expiry.test.sh
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
PE="${PARKED_EXPIRY:-$REPO/plugins/super-bootstrap/skills/needs-me/assets/parked-expiry.sh}"  # override = bite-check a mutant

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "  ok: $1"; }
bad() { fail=$((fail+1)); echo "  FAIL: $1"; }
show() { printf '%s\n' "$1" | sed 's/^/        /'; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

[ -f "$PE" ] || { echo "  FAIL: asset missing: $PE"; echo; echo "RESULT: 0 passed, 1 failed"; exit 1; }

run() { out="$(bash "$PE" "$@" 2>"$TMP/err")"; rc=$?; err="$(cat "$TMP/err")"; }
check() { # check <name> <expected stdout>
  if [ "$rc" -eq 0 ] && [ "$out" = "$2" ]; then ok "$1"; else bad "$1 (rc=$rc)"; show "got: $out"; show "want: $2"; show "err: $err"; fi
}

F="$TMP/parked.md"
cat > "$F" <<'EOF'
# Parked

**Entry shape**

```
### PARK-xxxx — {one-line summary}

**Logged:** 2000-01-01 · **Source:** {where this surfaced}
```

## Entries

### PARK-aaaa — default, expired

**Logged:** 2026-09-01 · **Source:** x
**Watching for:** y
**Fires on:** z

### PARK-bbbb — default, not yet

**Logged:** 2026-11-04 · **Source:** x

### PARK-cccc — Expires overrides an old Logged date

**Logged:** 2026-01-01 · **Source:** x
**Expires:** 2027-03-01 — extended: one instance counted on 2026-12-01

### PARK-dddd — Expires earlier than default

**Logged:** 2026-12-01 · **Source:** x
**Expires:** 2026-12-10

### PARK-eeee — no date at all

**Source:** x

### PARK-ffff — impossible Logged date

**Logged:** 2026-02-30 · **Source:** x

### PARK-gggg — Expires line with no date

**Logged:** 2026-01-01 · **Source:** x
**Expires:** soon

### PARK-001 — legacy ID, expires exactly today

**Logged:** 2026-09-21 · **Source:** x

## Sweep log

### PARK-zzzz — below the sweep log

**Logged:** 2000-01-01 · **Source:** x
EOF

echo "== parked-expiry: selection and dates =="
run "$F" 2026-12-20
check "expired default, Expires earlier than default, exactly-today; header + sweep log ignored" \
"$(printf 'PARK-aaaa\t2026-11-30\nPARK-dddd\t2026-12-10\nPARK-001\t2026-12-20')"
case "$err" in *PARK-eeee*) ok "no-date entry named on stderr" ;; *) bad "no-date entry not named on stderr"; show "$err" ;; esac
case "$err" in *PARK-gggg*) ok "dateless Expires line named on stderr, not defaulted" ;; *) bad "dateless Expires line not named on stderr"; show "$err" ;; esac
case "$err" in *PARK-ffff*) ok "impossible date named on stderr" ;; *) bad "impossible date not named on stderr"; show "$err" ;; esac

run "$F" 2027-03-01
check "Expires date honored over Logged + 90 (cccc due on its Expires date)" \
"$(printf 'PARK-aaaa\t2026-11-30\nPARK-bbbb\t2027-02-02\nPARK-cccc\t2027-03-01\nPARK-dddd\t2026-12-10\nPARK-001\t2026-12-20')"

run "$F" 2026-11-29
check "nothing due before the earliest exit date" ""

echo "== parked-expiry: leap year and year rollover =="
cat > "$TMP/leap.md" <<'EOF'
## Entries

### PARK-leap — crosses Feb 29

**Logged:** 2027-12-31 · **Source:** x
EOF
run "$TMP/leap.md" 2028-03-30
check "2027-12-31 + 90 days = 2028-03-30 (leap year)" "$(printf 'PARK-leap\t2028-03-30')"
run "$TMP/leap.md" 2028-03-29
check "one day earlier -> not due" ""

echo "== parked-expiry: CRLF =="
printf '## Entries\r\n\r\n### PARK-crlf — x\r\n\r\n**Logged:** 2026-01-01 · **Source:** x\r\n**Expires:** 2026-06-01\r\n' > "$TMP/crlf.md"
run "$TMP/crlf.md" 2026-12-20
check "CRLF file parses" "$(printf 'PARK-crlf\t2026-06-01')"

echo "== parked-expiry: edges =="
run "$TMP/absent.md" 2026-12-20
check "absent file -> exit 0, no output" ""
run "$F" 2026-13-01
if [ "$rc" -eq 1 ] && [ -z "$out" ]; then ok "bad today argument -> exit 1"; else bad "bad today argument -> rc=$rc"; fi
printf '## Entries\n\n### PARK-old0 — x\n\n**Logged:** 2000-01-01 · **Source:** x\n' > "$TMP/old.md"
run "$TMP/old.md"
if [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'PARK-old0\t2000-03-31')" ]; then ok "today defaults to the system date"; else bad "default today (rc=$rc)"; show "got: $out"; show "err: $err"; fi

echo
echo "RESULT: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
