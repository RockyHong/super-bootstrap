#!/usr/bin/env bash
# L1 unit tests for runway-drift.sh: the plugin-owned SessionStart advisory that
# compares four placed runway files with the shipped assets by content (CR
# ignored) and prints one line when any pair differs; on a legacy repo (placed
# harness.md absent, CLAUDE.md holding >=2 of the asset's `## ` headings) it
# prints the one-line migration advisory instead; on a fresh repo (no harness,
# not legacy, project settings.json pinning the plugin true) it prints one line
# routing to /super-bootstrap:setup. In the split state it also compares the
# receipt's skeleton_fingerprint with the installed doc-skeleton assets' (case 11).
# No version is read.
# Zero session dependency: inputs come from CLAUDE_PROJECT_DIR + CLAUDE_PLUGIN_ROOT,
# so each case points them at fixture dirs written under a temp root.
#
# Usage: bash tests/runway-drift.test.sh
set -u

REPO="$(cd "$(dirname "$0")/.." && pwd)"
HOOKS="$REPO/plugins/super-bootstrap/hooks"
HOOK="${HOOK_UNDER_TEST:-$HOOKS/runway-drift.sh}"
MANIFEST="$HOOKS/hooks.json"

T="$(mktemp -d "${TMPDIR:-/tmp}/runway-drift.XXXXXX")"
trap 'rm -rf "$T"' EXIT

pass=0; fail=0
ok()   { pass=$((pass+1)); echo "  ok: $1"; }
bad()  { fail=$((fail+1)); echo "  FAIL: $1"; }
check() { local desc="$1"; shift; if "$@"; then ok "$desc"; else bad "$desc"; fi }

HOOK_FILES=".claude/hooks/commit-channel.sh .claude/hooks/consult-check-sessionstart.sh .claude/hooks/consult-check-check.sh"

# mk_case <name> -> sets P (project dir) and G (plugin root) with all four pairs equal.
mk_case() {
  P="$T/$1/proj"; G="$T/$1/plugin"
  local A="$G/skills/harness-bootstrap/assets"
  mkdir -p "$P/.claude/rules" "$P/.claude/hooks" "$A/hooks"
  printf 'doctrine line 1\ndoctrine line 2\n' | tee "$P/.claude/rules/harness.md" > "$A/harness.md"
  local n
  for n in commit-channel consult-check-sessionstart consult-check-check; do
    printf '#!/usr/bin/env bash\necho %s\n' "$n" | tee "$P/.claude/hooks/$n.sh" > "$A/hooks/$n.sh"
  done
}
asset() { printf '%s' "$G/skills/harness-bootstrap/assets/$1"; }

run_hook() { # sets out + rc ; CLAUDE_PLUGIN_ROOT=- leaves it unset
  if [ "${2:-$G}" = "-" ]; then
    out=$(env -u CLAUDE_PLUGIN_ROOT CLAUDE_PROJECT_DIR="$P" bash "$HOOK" 2>/dev/null); rc=$?
  else
    out=$(CLAUDE_PROJECT_DIR="$P" CLAUDE_PLUGIN_ROOT="${2:-$G}" bash "$HOOK" 2>/dev/null); rc=$?
  fi
}
silent() { [ "$rc" -eq 0 ] && [ -z "$out" ]; }
no_decision() { ! grep -q '"decision"' <<<"$out"; }
lines() { [ -z "$out" ] && echo 0 || printf '%s\n' "$out" | wc -l | tr -d ' '; }
names() { grep -qF -- "$1" <<<"$out"; }
only_names() { # only_names <path>... : every listed path is named; no other placed path is
  local want="$*" p
  for p in .claude/rules/harness.md $HOOK_FILES; do
    case " $want " in
      *" $p "*) names "$p" || return 1 ;;
      *) ! names "$p" || return 1 ;;
    esac
  done
}
tail_ok() { [[ "$out" == *"run /super-bootstrap:harness-bootstrap" ]]; }

echo "== 1: all four pairs equal -> silent =="
mk_case c1; run_hook
check "no output, exit 0" silent

echo "== 2: harness.md differs -> one line naming it =="
mk_case c2; printf 'edited\n' >> "$P/.claude/rules/harness.md"; run_hook
check "exit 0" [ "$rc" -eq 0 ]
check "exactly one line" [ "$(lines)" = "1" ]
check "names only .claude/rules/harness.md" only_names .claude/rules/harness.md
check "ends with the re-run route" tail_ok
check "no JSON decision" no_decision

echo "== 3: one hook script differs -> one line naming that path only =="
mk_case c3; printf 'edited\n' >> "$P/.claude/hooks/consult-check-check.sh"; run_hook
check "exactly one line" [ "$(lines)" = "1" ]
check "names only the differing hook" only_names .claude/hooks/consult-check-check.sh
check "ends with the re-run route" tail_ok

echo "== 4: two files differ -> still one line naming both =="
mk_case c4; printf 'x\n' >> "$P/.claude/rules/harness.md"; printf 'x\n' >> "$P/.claude/hooks/commit-channel.sh"; run_hook
check "exactly one line" [ "$(lines)" = "1" ]
check "names both, no other" only_names .claude/rules/harness.md .claude/hooks/commit-channel.sh
check "exit 0, no decision" no_decision

echo "== 5: legacy (no placed harness.md, CLAUDE.md holds >=2 owned headings) -> the migration line =="
# Owned headings come out of the real shipped asset, so the cases track it.
REAL_ASSET="$REPO/plugins/super-bootstrap/skills/harness-bootstrap/assets/harness.md"
H1=""; H2=""; H3=""
while IFS= read -r l; do
  l="${l%$'\r'}"
  case "$l" in
    "## "*) if [ -z "$H1" ]; then H1="$l"; elif [ -z "$H2" ]; then H2="$l"; elif [ -z "$H3" ]; then H3="$l"; fi ;;
  esac
done < "$REAL_ASSET"
LEGACY_MSG="CLAUDE.md holds the plugin's workflow sections in the pre-split shape — run /super-bootstrap:harness-bootstrap to migrate them into .claude/rules/harness.md"
is_legacy_msg() { [ "$out" = "$LEGACY_MSG" ]; }
# mk_legacy <name>: all pairs equal, placed harness.md removed, shipped harness.md = the real asset.
mk_legacy() { mk_case "$1"; rm "$P/.claude/rules/harness.md"; cp "$REAL_ASSET" "$(asset harness.md)"; }

check "fixture: asset yields 3 owned headings" [ -n "$H3" ]
mk_legacy c5; printf '# proj\n\n%s\n\nbody\n\n%s\n' "$H1" "$H2" > "$P/CLAUDE.md"
printf 'edited\n' >> "$P/.claude/hooks/commit-channel.sh"; run_hook
check "exit 0" [ "$rc" -eq 0 ]
check "exactly one line" [ "$(lines)" = "1" ]
check "line equals the migration literal" is_legacy_msg
no_hook_named() { local p; for p in $HOOK_FILES; do ! names "$p" || return 1; done; }
check "names no hook script" no_hook_named
check "no JSON decision" no_decision

echo "== 5b: CRLF CLAUDE.md with >=2 owned headings -> same line =="
mk_legacy c5b; printf '# proj\r\n%s\r\n%s\r\n' "$H2" "$H3" > "$P/CLAUDE.md"; run_hook
check "one migration line" is_legacy_msg

echo "== 5c: exactly one owned heading -> silent =="
mk_legacy c5c; printf '# proj\n\n%s\n\n## My Own Section\n' "$H1" > "$P/CLAUDE.md"; run_hook
check "no output, exit 0" silent

echo "== 5d: look-alike headings (not whole-line equal) -> silent =="
mk_legacy c5d; printf '# proj\n\n## Doc Sync\n\n## Dispatch\n\n%s \n' "$H1" > "$P/CLAUDE.md"; run_hook
check "no output, exit 0" silent

echo "== 5e: no CLAUDE.md, harness.md absent -> silent =="
mk_legacy c5e; run_hook
check "no output, exit 0" silent

echo "== 5f: legacy shape but CLAUDE_PLUGIN_ROOT unset -> silent =="
mk_legacy c5f; printf '%s\n%s\n' "$H1" "$H2" > "$P/CLAUDE.md"; run_hook x -
check "no output, exit 0" silent

echo "== 5g: shipped harness.md missing -> silent =="
mk_legacy c5g; printf '%s\n%s\n' "$H1" "$H2" > "$P/CLAUDE.md"; rm "$(asset harness.md)"; run_hook
check "no output, exit 0" silent

echo "== 5h: harness.md present + CLAUDE.md still holding owned headings -> no legacy line =="
mk_legacy c5h; printf '%s\n%s\n' "$H1" "$H2" > "$P/CLAUDE.md"
printf 'doctrine line 1\n' > "$P/.claude/rules/harness.md"; run_hook
check "split-state rules: differing harness.md reported, not the legacy line" only_names .claude/rules/harness.md
check "legacy line absent" [ "$out" != "$LEGACY_MSG" ]

echo "== 5i: fresh repo (no harness, not legacy) + project pin true -> one setup line =="
SETUP_MSG="no harness placed in this repo — run /super-bootstrap:setup to install the runway"
is_setup_msg() { [ "$out" = "$SETUP_MSG" ]; }
mk_fresh() { mk_case "$1"; rm "$P/.claude/rules/harness.md"; }
pin() { printf '%s\n' "$1" > "$P/.claude/settings.json"; }
mk_fresh c5i; pin '{ "enabledPlugins": { "super-bootstrap@super-bootstrap": true } }'; run_hook
check "exit 0" [ "$rc" -eq 0 ]
check "exactly one line" [ "$(lines)" = "1" ]
check "line equals the setup literal" is_setup_msg
check "names /super-bootstrap:setup" names "/super-bootstrap:setup"
check "no JSON decision" no_decision

echo "== 5j: pin whitespace variants + CRLF settings.json -> setup line =="
mk_fresh c5j1; pin '"super-bootstrap@super-bootstrap" : true'; run_hook
check "space before/after colon" is_setup_msg
mk_fresh c5j2; pin '"super-bootstrap@super-bootstrap":true'; run_hook
check "no spaces" is_setup_msg
mk_fresh c5j3; printf '{\r\n  "enabledPlugins": {\r\n    "super-bootstrap@super-bootstrap":\r\n      true,\r\n    "x": false\r\n  }\r\n}\r\n' > "$P/.claude/settings.json"; run_hook
check "CRLF + newline before value" is_setup_msg

echo "== 5k: no settings.json / pin false / no pin / other plugin pinned -> silent =="
mk_fresh c5k1; run_hook
check "no settings.json: silent" silent
mk_fresh c5k2; pin '{ "enabledPlugins": { "super-bootstrap@super-bootstrap": false } }'; run_hook
check "pin false: silent" silent
mk_fresh c5k3; pin '{ "enabledPlugins": { "axioms@axioms-protocol": true } }'; run_hook
check "other plugin only: silent" silent
mk_fresh c5k4; pin '{ "enabledPlugins": { "super-bootstrap@super-bootstrap": false, "axioms@axioms-protocol": true } }'; run_hook
check "false pin + other true: silent" silent

echo "== 5l: legacy CLAUDE.md + pin true -> legacy line only =="
mk_legacy c5l; printf '%s\n%s\n' "$H1" "$H2" > "$P/CLAUDE.md"; pin '{ "enabledPlugins": { "super-bootstrap@super-bootstrap": true } }'; run_hook
check "one migration line, no setup line" is_legacy_msg

echo "== 5l2: one owned heading (not legacy) + pin true -> setup line =="
mk_legacy c5l2; printf '# proj\n\n%s\n\n## My Own Section\n' "$H1" > "$P/CLAUDE.md"; pin '{ "enabledPlugins": { "super-bootstrap@super-bootstrap": true } }'; run_hook
check "falls through to the setup line" is_setup_msg

echo "== 5m: harness placed + pin true + content equal -> silent =="
mk_case c5m; pin '{ "enabledPlugins": { "super-bootstrap@super-bootstrap": true } }'; run_hook
check "no output, exit 0" silent

echo "== 5n: pin true, no harness, shipped asset missing -> setup line (no asset needed) =="
mk_fresh c5n; pin '{ "enabledPlugins": { "super-bootstrap@super-bootstrap": true } }'; rm "$(asset harness.md)"; run_hook
check "setup line" is_setup_msg

echo "== 6: CRLF-only difference -> silent =="
mk_case c6
sed 's/$/\r/' "$(asset harness.md)" > "$P/.claude/rules/harness.md"
sed 's/$/\r/' "$(asset hooks/commit-channel.sh)" > "$P/.claude/hooks/commit-channel.sh"; run_hook
check "CR ignored: no output, exit 0" silent

echo "== 7: CLAUDE_PLUGIN_ROOT unset -> silent =="
mk_case c7; printf 'edited\n' >> "$P/.claude/rules/harness.md"; run_hook x -
check "no output, exit 0" silent

echo "== 8: receipt version behind plugin.json, content equal -> silent =="
mk_case c8
printf '{ "version": "1.0.0", "covered": [], "placed": {} }\n' > "$P/.claude/super-bootstrap-runway.json"
mkdir -p "$G/.claude-plugin"; printf '{ "name": "super-bootstrap", "version": "9.9.9" }\n' > "$G/.claude-plugin/plugin.json"
run_hook
check "version is not read: no output, exit 0" silent

echo "== 9: shipped harness.md absent (older plugin) -> that pair skipped =="
mk_case c9; rm "$(asset harness.md)"; printf 'edited\n' >> "$P/.claude/rules/harness.md"; run_hook
check "no output, exit 0" silent
mk_case c9b; rm "$(asset hooks/commit-channel.sh)"; printf 'edited\n' >> "$P/.claude/hooks/commit-channel.sh"; run_hook
check "shipped hook absent -> skipped" silent
mk_case c9c; rm "$P/.claude/hooks/consult-check-check.sh"; run_hook
check "placed hook absent -> skipped" silent
mk_case c9d; rm "$P/.claude/hooks/consult-check-check.sh"; printf 'edited\n' >> "$P/.claude/rules/harness.md"; run_hook
check "absent pair skipped, differing pair still reported" only_names .claude/rules/harness.md

echo "== 10: project dir path containing a space -> one line =="
mk_case "c 10 sp"; printf 'edited\n' >> "$P/.claude/hooks/commit-channel.sh"; run_hook
check "exactly one line" [ "$(lines)" = "1" ]
check "names the differing hook" only_names .claude/hooks/commit-channel.sh

echo "== 11: doc-skeleton fingerprint (receipt skeleton_fingerprint vs installed assets) =="
# The fixture plugin carries the real fingerprint script (FP_UNDER_TEST overrides it)
# and two gated skeleton assets: techstack-skeleton.md (gate docs/techstack.md) and
# scale/parked-skeleton.md (gate docs/parked.md).
FP_SRC="${FP_UNDER_TEST:-$REPO/plugins/super-bootstrap/skills/harness-bootstrap/assets/skeleton-fingerprint.sh}"
SKEL_MSG="shipped doc skeletons changed since the last runway sync — run /super-bootstrap:harness-bootstrap"
NOFP_MSG="the runway receipt records no doc-skeleton fingerprint — run /super-bootstrap:harness-bootstrap"
RECEIPT_REL=".claude/super-bootstrap-runway.json"
# mk_skel <name>: all four pairs equal, docs/techstack.md placed, script + two skeletons shipped.
mk_skel() {
  mk_case "$1"
  mkdir -p "$P/docs" "$G/skills/harness-bootstrap/assets/scale"
  cp "$FP_SRC" "$(asset skeleton-fingerprint.sh)" 2>/dev/null
  printf '# Techstack\n\n## Runtime\n' > "$(asset techstack-skeleton.md)"
  printf '# Parked\n\n## Entries\n' > "$(asset scale/parked-skeleton.md)"
  printf '# Techstack\n' > "$P/docs/techstack.md"
}
fp_now() { local o; o=$(bash "$(asset skeleton-fingerprint.sh)" "$P" 2>/dev/null); case "$o" in *"fingerprint "*) printf '%s' "${o##*fingerprint }" ;; esac; }
receipt_fp() { # receipt_fp <value> : a receipt holding the given fingerprint, as the sync writes it
  printf '{\n  "version": "1.0.0",\n  "covered": [],\n  "skeleton_fingerprint": "%s",\n  "placed": {}\n}\n' "$1" > "$P/$RECEIPT_REL"
}
receipt_nofp() { printf '{ "version": "1.0.0", "covered": [], "placed": {} }\n' > "$P/$RECEIPT_REL"; }
is_skel_msg() { [ "$out" = "$SKEL_MSG" ]; }
is_nofp_msg() { [ "$out" = "$NOFP_MSG" ]; }
has_line() { printf '%s\n' "$out" | grep -qxF -- "$1"; }

mk_skel c11a; receipt_fp "$(fp_now)"
check "fixture: fingerprint script prints a fingerprint" [ -n "$(fp_now)" ]
run_hook
check "matching fingerprint: no output, exit 0" silent

mk_skel c11b; receipt_fp "$(fp_now)"; printf '## Framework\n' >> "$(asset techstack-skeleton.md)"; run_hook
check "changed skeleton: exit 0" [ "$rc" -eq 0 ]
check "changed skeleton: exactly one line" [ "$(lines)" = "1" ]
check "changed skeleton: line equals the skeleton literal" is_skel_msg
check "changed skeleton: no JSON decision" no_decision

mk_skel c11c; receipt_nofp; run_hook
check "receipt without the field: exactly one line" [ "$(lines)" = "1" ]
check "receipt without the field: line equals the no-fingerprint literal" is_nofp_msg

mk_skel c11d; receipt_fp "$(fp_now)"; printf 'changed\n' >> "$(asset scale/parked-skeleton.md)"; run_hook
check "gate absent (no docs/parked.md): scale skeleton change stays silent" silent
mk_skel c11d2; printf '# Parked\n' > "$P/docs/parked.md"; receipt_fp "$(fp_now)"
printf 'changed\n' >> "$(asset scale/parked-skeleton.md)"; run_hook
check "gate present (docs/parked.md): scale skeleton change fires" is_skel_msg

mk_skel c11e; receipt_fp "$(fp_now)"
sed 's/$/\r/' "$(asset techstack-skeleton.md)" > "$T/crlf.tmp" && mv "$T/crlf.tmp" "$(asset techstack-skeleton.md)"; run_hook
check "CRLF asset vs LF baseline: equal, silent" silent

mk_skel c11f; receipt_nofp; rm "$(asset skeleton-fingerprint.sh)"; run_hook
check "hasher missing: silent" silent
mk_skel c11f2; rm -f "$P/$RECEIPT_REL"; mkdir -p "$P/$RECEIPT_REL"; run_hook
check "receipt unreadable (a directory): silent" silent
mk_skel c11f3; run_hook
check "no receipt at all: silent" silent

mk_skel c11g; receipt_fp "$(fp_now)"; printf 'changed\n' >> "$(asset techstack-skeleton.md)"
printf 'edited\n' >> "$P/.claude/rules/harness.md"; run_hook
check "whole-file and skeleton drift: two lines" [ "$(lines)" = "2" ]
check "whole-file line names harness.md" names ".claude/rules/harness.md"
check "skeleton line present on its own" has_line "$SKEL_MSG"

mk_legacy c11h; mkdir -p "$P/docs" "$G/skills/harness-bootstrap/assets"; cp "$FP_SRC" "$(asset skeleton-fingerprint.sh)" 2>/dev/null
printf '%s\n%s\n' "$H1" "$H2" > "$P/CLAUDE.md"; receipt_nofp; run_hook
check "legacy state keeps priority over the skeleton check" is_legacy_msg

echo "== hooks.json wires the new script =="
check "hooks.json present" [ -f "$MANIFEST" ]
check "one SessionStart entry" [ "$(jq -r '.hooks.SessionStart | length' "$MANIFEST" 2>/dev/null)" = "1" ]
check "matcher re-fires after every context reset" \
  [ "$(jq -r '.hooks.SessionStart[0].matcher' "$MANIFEST" 2>/dev/null)" = "startup|resume|clear|compact" ]
check "command runs runway-drift.sh from the plugin root" \
  [ "$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$MANIFEST" 2>/dev/null)" = 'bash "${CLAUDE_PLUGIN_ROOT}/hooks/runway-drift.sh"' ]
check "hook element is a command hook" \
  [ "$(jq -r '.hooks.SessionStart[0].hooks[0].type' "$MANIFEST" 2>/dev/null)" = "command" ]

echo
echo "RESULT: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
