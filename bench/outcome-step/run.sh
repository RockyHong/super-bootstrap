#!/usr/bin/env bash
# GAP-q07k — fire N cold headless reads of one arm, every task (plan exec).
#
# Reading-only probe (house shape of bench/asset-wording-cut): no fixture repo,
# no tools — the model gets the arm, the card, the facts and the tool surface
# plus the task, and answers in the task's fixed shape. Reads only; runs nothing the replay names.
#
# Decontamination: runs from an empty scratch cwd with
#   CLAUDE_CODE_DISABLE_CLAUDE_MDS=1   (no device ~/.claude/CLAUDE.md)
#   --setting-sources project          (no user settings / hooks / plugins)
#   --tools "" --strict-mcp-config     (no tools, no MCP)
#
# Usage: bash run.sh <scratch-dir> <arm> [N] [tasks]
# Env:   MODEL (default opus — the session model the shipped runway serves)
# Out:   captured/runs/<task>-<arm>-r<n>.txt   the model's return (the whole evidence)
set -u
SCR="${1:?usage: run.sh <scratch-dir> <arm> [N] [tasks]}"
ARM="${2:?arm: current | <treatment>}"
N="${3:-3}"
TASKS="${4:-plan exec}"
MODEL="${MODEL:-opus}"
SRC="$(cd "$(dirname "$0")" && pwd)"

python "$SRC/build.py" >/dev/null || exit 1
mkdir -p "$SCR/cwd" "$SRC/captured/runs"

for task in $TASKS; do
  n=1
  while [ "$n" -le "$N" ]; do
    out="$SRC/captured/runs/$task-$ARM-r$n.txt"
    if [ -s "$out" ]; then echo "[skip] $task-$ARM-r$n"; n=$((n + 1)); continue; fi
    (
      cd "$SCR/cwd" || exit 1
      CLAUDE_CODE_DISABLE_CLAUDE_MDS=1 claude -p --model "$MODEL" \
        --tools "" --strict-mcp-config --setting-sources project \
        < "$SRC/captured/prompts/$task-$ARM.txt"
    ) > "$out" 2> "$SCR/$task-$ARM-r$n.err"
    echo "[$task-$ARM-r$n] exit=$? bytes=$(wc -c < "$out")"
    n=$((n + 1))
  done
done
