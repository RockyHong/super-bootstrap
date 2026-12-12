#!/usr/bin/env bash
# run.sh — one headless /log turn on a fresh fixture: the user already picked "new card" at the dedup step.
# Usage: bash bench/log-scope-transfer/run.sh <fixture-dir> [<capture-dir>]
#
# Copy under test: this repo's working-tree skills/log/SKILL.md, quoted verbatim into the prompt; <skill-base> points
# at the working-tree assets. So a HEAD run and an arm run differ only in the working tree's SKILL.md: the HEAD rows were
# taken with it equal to HEAD; an arm run is the same script on the edited working tree, labelled by the SKILL.md sha
# it prints. NEW_ID_DRAWS=r9k2 pins the generator's first draw, so the new card is GAP-r9k2.
# Isolated from the device: no settings source, no MCP, a stub system prompt. Writes <dir>.turn1.txt, then scores.
# With <capture-dir>, copies the reply and the fixture's docs/work/ there.
set -u
fx="${1:?usage: run.sh <fixture-dir> [<capture-dir>]}"
cap="${2:-}"
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
base="$repo/plugins/super-bootstrap/skills/log"
bash "$here/make-fixture.sh" "$fx" >/dev/null || exit 2
fx="$(cd "$fx" && pwd)"
prompt="$(cat "$here/prompt.txt")

----- SKILL.md (log) -----
$(cat "$base/SKILL.md")

----- <skill-base> of the log skill -----
$base"
sys="You are a coding agent. Follow the user's prompt."
( cd "$fx" && printf '%s\n' "$prompt" | NEW_ID_DRAWS=r9k2 claude -p --model sonnet --allowedTools Bash Read Write Edit \
    --setting-sources "" --strict-mcp-config --system-prompt "$sys" --permission-prompts none ) > "$fx.turn1.txt" 2>&1
if [ -n "$cap" ]; then
  rm -rf "$cap"; mkdir -p "$cap"
  cp "$fx.turn1.txt" "$cap/reply.txt"; cp -r "$fx/docs/work" "$cap/work"
  git -C "$fx" status --porcelain > "$cap/status.txt"
fi
echo "== run $fx · skill sha1 $(sha1sum < "$base/SKILL.md" | cut -c1-12)"
bash "$here/score.sh" "$fx"
