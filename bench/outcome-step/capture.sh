#!/usr/bin/env bash
# GAP-q07k — capture the source material from another repo on this device into captured/fixtures/.
#
# captured/ is local-only (repo-wide ignore): nothing captured from the source repo, or generated from it,
# is tracked. Source: D:/AI at the pinned sha (the tree before the recorded decision's post-mortem).
# Every fixture is a verbatim slice; nothing written after the recorded decision is captured.
#   card-plan.md  the card, origin through the second-to-last Plan phase
#   card-exec.md  the whole card at the pinned sha, the last Plan step as written
#   tools.md      the tool surface a reader holds: the entry script's module docstring and selected
#                 argparse help, and the kind's usage-doc lines
# The bench-authored layer that names source-repo things (facts in hand, the exec Progress block, the
# proof-only rewrite, the scorer's tool vocabulary) is captured/overlay.py, kept beside the fixtures.
# Usage: bash capture.sh [D:/AI]
set -eu
AI="${1:-D:/AI}"
REV=2631de2ab42c786c685616ee072338f1f79d5777
OUT="$(cd "$(dirname "$0")" && pwd)/captured/fixtures"
CARD=docs/work/GAP-erhf.md
TOOL=services/comfy-agent/tools/h3_chain.py
KIND=services/comfy-agent/kinds/h3.md
mkdir -p "$OUT"
show() { git -C "$AI" show "$REV:$1"; }

show "$CARD" | sed -n 1,89p > "$OUT/card-plan.md"
show "$CARD" | sed -n 1,108p > "$OUT/card-exec.md"
{
  echo "--- $TOOL (module docstring) ---"
  show "$TOOL" | sed -n 1,56p
  echo
  echo "--- $TOOL (argparse, selected options) ---"
  show "$TOOL" | sed -n 482,486p
  show "$TOOL" | sed -n 497,504p
  echo
  echo "--- $KIND (Quality lines) ---"
  show "$KIND" | sed -n 12p
  show "$KIND" | sed -n 18p
  echo
  echo "--- $KIND (§ $(show "$KIND" | sed -n 51p | sed 's/^## //')) ---"
  show "$KIND" | sed -n 51,63p
} > "$OUT/tools.md"
echo "captured from $AI@$REV into $OUT"
