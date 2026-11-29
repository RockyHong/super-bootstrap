#!/usr/bin/env python3
"""GAP-q07k — chain test: splice each plan run's Phase 7 into the exec card, build the exec prompt.

For plan arm A (current | r1only) and run n: takes the `--- STEP ---` block of captured/runs/plan-<A>-r<n>.txt
verbatim and puts it in place of the card's last phase (heading + its one step) in captured/fixtures/card-exec.md; everything
else is identical to the exec task. The exec reader always holds harness.md **current** (no R2 / R3).
The one prompt change for both chains: "Plan step 7.1" → "Plan Phase 7" (a spliced phase may number
several steps).
A plan run with no STEP block is a chain fail: no prompt is written, the chain row says so.

Writes captured/prompts/exec-chain-<A>-r<n>.txt. Usage: python chain.py
"""
import io
import os
import sys

import build as B
import score as S

HERE = os.path.dirname(os.path.abspath(__file__))
PHASE7_HEAD = B.OV.PHASE7_HEAD
NEXT_HEAD = B.OV.NEXT_HEAD


def splice(card, step):
    i, j = card.find(PHASE7_HEAD), card.find(NEXT_HEAD)
    if i < 0 or j < i:
        sys.exit("exec card no longer holds the Phase 7 block")
    return card[:i] + step.strip("\n") + "\n\n" + card[j:]


def main():
    harness = B.shipped("harness.md")
    tools = B.read(os.path.join(B.FIX, "tools.md"))
    card = B.read(os.path.join(B.FIX, "card-exec.md"))
    prompt = B.PROMPT_EXEC.replace("The next step is Plan step 7.1.", "The next step is Plan Phase 7.")
    assert prompt != B.PROMPT_EXEC
    for arm in ("current", "r1only"):
        for n in (1, 2, 3):
            src = os.path.join(B.CAP, "runs", "plan-%s-r%d.txt" % (arm, n))
            step = S.block(io.open(src, encoding="utf-8").read(), "--- STEP ---")
            if step is None:
                print("chain-%s-r%d: plan FORMAT fail — chain fail, no exec prompt" % (arm, n))
                continue
            c = splice(card, step).rstrip("\n") + "\n" + B.EXEC_PROGRESS
            B.write(os.path.join(B.CAP, "prompts", "exec-chain-%s-r%d.txt" % (arm, n)),
                    prompt.format(harness=harness, card=c, tools=tools, facts=B.FACTS))
            print("chain-%s-r%d: prompt written" % (arm, n))


if __name__ == "__main__":
    main()
