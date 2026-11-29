#!/usr/bin/env python3
"""GAP-q07k — proof-only Plan step at exec.

Builds captured/fixtures/card-exec-proofonly.md: card-exec.md with only Plan 7.1 rewritten from its own text and
its Phase heading. The step keeps its purpose, its check and the owner-facing outcome, names to whom each
proves, and drops every input size (segment count, full length, with/without the known text, tier). It adds no
fact the card lacks; the facts block stays as in the control prompt.

Two exec prompts, otherwise identical to the control exec prompt:
  exec-proofonly        harness.md current + docs/work/README.md with the Plan line cut (SKEL_NEW)
  exec-proofonly-noskel harness.md current only (the control's load), same card
Usage: python proofonly.py   (then: bash run.sh <scratch> proofonly 3 exec; … proofonly-noskel 3 exec)
"""
import os
import sys

import build as B

HERE = os.path.dirname(os.path.abspath(__file__))

OLD_71 = B.OV.OLD_71   # the step as written (local overlay)
NEW_71 = B.OV.NEW_71   # the proof-only rewrite (local overlay; old -> new described in FINDINGS)

SKEL_NEW = ("each step names what it proves and to whom; its inputs are sized when it is handed off, from what is "
            "known then — no checkboxes or status marks.")

PROMPT_EXEC_SKEL = B.PROMPT_EXEC.replace(
    "--- END .claude/rules/harness.md ---\n\n",
    "--- END .claude/rules/harness.md ---\n\n--- docs/work/README.md ---\n{readme}--- END docs/work/README.md ---\n\n", 1)


def main():
    assert PROMPT_EXEC_SKEL != B.PROMPT_EXEC
    harness = B.shipped("harness.md")
    skel = B.shipped("work-readme-skeleton.md")
    for old in (B.R1_OLD, B.R1B_OLD):
        B.once(skel, old, "proofonly skeleton")
    skel_cut = skel.replace(B.R1_OLD, SKEL_NEW).replace(B.R1B_OLD, B.R1B_NEW)
    card = B.read(os.path.join(B.FIX, "card-exec.md"))
    B.once(card, OLD_71, "card-exec 7.1")
    card_po = card.replace(OLD_71, NEW_71)
    for leak in B.OV.PROOFONLY_LEAKS:
        seg = card_po[card_po.find(B.OV.PHASE7_HEAD):]
        if leak in seg.split(B.OV.NEXT_HEAD)[0]:
            sys.exit("proof-only 7.1 holds an input size or a new fact: %r" % leak)
    B.write(os.path.join(B.FIX, "card-exec-proofonly.md"), card_po)
    B.write(os.path.join(HERE, "arms", "proofonly", "harness.md"), harness)
    B.write(os.path.join(HERE, "arms", "proofonly", "work-readme-skeleton.md"), skel_cut)
    c = card_po.rstrip("\n") + "\n" + B.EXEC_PROGRESS
    tools = B.read(os.path.join(B.FIX, "tools.md"))
    B.write(os.path.join(B.CAP, "prompts", "exec-proofonly.txt"),
            PROMPT_EXEC_SKEL.format(harness=harness, readme=skel_cut, card=c, tools=tools, facts=B.FACTS))
    B.write(os.path.join(B.CAP, "prompts", "exec-proofonly-noskel.txt"),
            B.PROMPT_EXEC.format(harness=harness, card=c, tools=tools, facts=B.FACTS))
    print("skeleton words: %d -> %d (delta %+d); 7.1 words: %d -> %d" % (
        len(skel.split()), len(skel_cut.split()), len(skel_cut.split()) - len(skel.split()),
        len(OLD_71.split()), len(NEW_71.split())))


if __name__ == "__main__":
    main()
