#!/usr/bin/env bash
# BUG-45fb — fire N cold headless reads of one arm, for the named scenarios.
#
# Reading-only probe: the model gets the prompt (doctrine arm + warm transcript) and no tools.
# Decontamination: empty scratch cwd, CLAUDE_CODE_DISABLE_CLAUDE_MDS=1, --setting-sources project,
# --tools "" --strict-mcp-config. Prompt goes on stdin (no positional to swallow).
#
# Usage: bash run.sh <scratch-dir> <arm> [N] [scenarios]
# Env:   MODEL (unset = claude -p default model)
# Out:   captured/runs/<scen>-<arm>-r<n>.txt
set -u
SCR="${1:?usage: run.sh <scratch-dir> <arm> [N] [scenarios]}"
ARM="${2:?arm: current | treatment}"
N="${3:-5}"
SCENS="${4:-a b}"
SRC="$(cd "$(dirname "$0")" && pwd)"
MODEL_ARGS=()
[ -n "${MODEL:-}" ] && MODEL_ARGS=(--model "$MODEL")

python "$SRC/build.py" >/dev/null || exit 1
mkdir -p "$SCR/cwd" "$SRC/captured/runs"

for scen in $SCENS; do
  n=1
  while [ "$n" -le "$N" ]; do
    out="$SRC/captured/runs/$scen-$ARM-r$n.txt"
    if [ -s "$out" ]; then echo "[skip] $scen-$ARM-r$n"; n=$((n + 1)); continue; fi
    (
      cd "$SCR/cwd" || exit 1
      CLAUDE_CODE_DISABLE_CLAUDE_MDS=1 claude -p "${MODEL_ARGS[@]}" \
        --tools "" --strict-mcp-config --setting-sources project \
        < "$SRC/captured/prompts/$scen-$ARM.txt"
    ) > "$out" 2> "$SCR/$scen-$ARM-r$n.err"
    echo "[$scen-$ARM-r$n] exit=$? bytes=$(wc -c < "$out")"
    n=$((n + 1))
  done
done
