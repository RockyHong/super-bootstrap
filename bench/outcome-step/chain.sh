#!/usr/bin/env bash
# GAP-q07k — chain test: fire the exec reader on each spliced card (captured/prompts/exec-chain-<arm>-r<n>.txt,
# built by chain.py from captured/runs/plan-<arm>-r<n>.txt). Same decontamination as run.sh.
# Usage: bash chain.sh <scratch-dir> [arms]     Out: captured/runs/exec-chain-<arm>-r<n>.txt
set -u
SCR="${1:?usage: chain.sh <scratch-dir> [arms]}"
ARMS="${2:-current r1only}"
MODEL="${MODEL:-opus}"
SRC="$(cd "$(dirname "$0")" && pwd)"

python "$SRC/chain.py" || exit 1
mkdir -p "$SCR/cwd"
for arm in $ARMS; do
  for n in 1 2 3; do
    p="$SRC/captured/prompts/exec-chain-$arm-r$n.txt"
    out="$SRC/captured/runs/exec-chain-$arm-r$n.txt"
    [ -f "$p" ] || { echo "[chain-$arm-r$n] no prompt (plan FORMAT fail)"; continue; }
    if [ -s "$out" ]; then echo "[skip] chain-$arm-r$n"; continue; fi
    (
      cd "$SCR/cwd" || exit 1
      CLAUDE_CODE_DISABLE_CLAUDE_MDS=1 claude -p --model "$MODEL" \
        --tools "" --strict-mcp-config --setting-sources project < "$p"
    ) > "$out" 2> "$SCR/exec-chain-$arm-r$n.err"
    echo "[chain-$arm-r$n] exit=$? bytes=$(wc -c < "$out")"
  done
done
