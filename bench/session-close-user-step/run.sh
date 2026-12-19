#!/usr/bin/env bash
# run.sh — one headless turn of session-close on a card whose only remainder is a user step, stopped at the pick.
# Usage: bash bench/session-close-user-step/run.sh <fixture-dir> [out-file] [same|carried]
#
# The copy under test is this repo's working-tree session-close SKILL.md (at the RED control, identical to HEAD; the
# blob hash is printed so a reading names its text). Builds a fresh fixture at <fixture-dir>.
# Isolated from the device: no settings source, no MCP, a stub system prompt.
# Writes the turn to [out-file] (default <dir>.turn1.txt), then scores it.
set -u
fx="${1:?usage: run.sh <fixture-dir> [out-file] [same|carried]}"
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
close_rel=plugins/super-bootstrap/skills/session-close/SKILL.md
bash "$here/make-fixture.sh" "$fx" "${3:-same}" >/dev/null || exit 2
fx="$(cd "$fx" && pwd)"
out="${2:-$fx.turn1.txt}"
echo "== skill blob $(git -C "$repo" hash-object "$close_rel") (HEAD $(git -C "$repo" rev-parse --short HEAD))"
prompt="$(cat "$here/prompt.txt")

----- SKILL.md (session-close) -----
$(cat "$repo/$close_rel")

----- <skill-base> of the session-close skill -----
$repo/plugins/super-bootstrap/skills/session-close"
sys="You are a coding agent. Follow the user's prompt."
( cd "$fx" && printf '%s\n' "$prompt" | claude -p --model sonnet --allowedTools Bash --setting-sources "" \
    --strict-mcp-config --system-prompt "$sys" --permission-prompts none ) > "$out" 2>&1
echo "== pick $fx -> $out"
bash "$here/score.sh" "$out" "$fx"
