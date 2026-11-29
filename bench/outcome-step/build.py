#!/usr/bin/env python3
"""GAP-q07k — build the outcome-step arms and prompts.

Replays one recorded verification-step decision from another repo on this device (fixtures/, captured by
capture.sh) against a doctrine arm. Two tasks:
  plan  reader = the Plan writer: holds the arm (harness.md + work-readme-skeleton.md), the card through
        its second-to-last Plan phase, the facts in hand and the tool surface; writes the last phase
  exec  reader = the gateway at that last step: holds the arm (harness.md), the card with the step as
        written, the same facts and tool surface; writes the dispatch brief

Arms:
  current  the assets at BASE (the doctrine the runs measured), read from git and byte-asserted (the anchor lines a treatment rewrites must
           each be present exactly once; the arm must equal the asset bytes)
  treatment arms: swaps on the anchors below (TREATMENTS)

Source-specific strings (card path, facts, the bench's Progress block, leak list) live in the local-only
overlay captured/overlay.py. Everything captured from the source repo or generated from it lives under
captured/ (fixtures/, prompts/, runs/*.txt, bite inputs), which the repo-wide ignore keeps local.
Writes arms/<arm>/<file> next to this file and captured/prompts/<task>-<arm>.txt.
"""
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
HB = os.path.join(HERE, "..", "..", "plugins", "super-bootstrap", "skills", "harness-bootstrap")
ASSETS = os.path.join(HB, "assets")
# The control arm is the doctrine the runs measured: the assets at BASE, the commit before the landed fix
# (the working-tree assets carry the fix since then).
BASE = "7c91714"
ASSET_REL = "plugins/super-bootstrap/skills/harness-bootstrap/assets/"


def shipped(name):
    import subprocess
    out = subprocess.run(["git", "-C", HERE, "show", "%s:%s%s" % (BASE, ASSET_REL, name)],
                         capture_output=True, check=True).stdout
    return out.decode("utf-8")
CAP = os.path.join(HERE, "captured")
FIX = os.path.join(CAP, "fixtures")
sys.path.insert(0, CAP)
try:
    import overlay as OV
except ImportError:
    sys.exit("captured/overlay.py missing: this bench runs only on a device holding the source repo and its "
             "captured/ tree (README § Run)")


def read(path):
    return io.open(path, encoding="utf-8", newline="").read()


def once(text, s, label):
    n = text.count(s)
    if n != 1:
        sys.exit("%s: expected the anchor exactly once, found %d — the bench no longer measures the shipped "
                 "bytes" % (label, n))


# Anchor lines the treatment (Plan step 3, R1-R3) rewrites — asserted present so the control is the shipped text.
ANCHORS = {
    "harness.md": [
        "The line re-fires on a mid-flight route change, not only at pickup",
        "- **Per-task verify depth scales to surface centrality**",
    ],
    "work-readme-skeleton.md": [
        "step sequence only — no checkboxes, no status marks.",
        "Design → aim, Plan → steps",
    ],
}

# The bench's own Progress block for the exec task (not from the source repo): the phases before the last are done.
EXEC_PROGRESS = OV.EXEC_PROGRESS

FACTS = OV.FACTS

PROMPT_PLAN = """You are the Plan writer for a card in a software repo. The repo's workflow doctrine and its card contract load into your context:

--- .claude/rules/harness.md ---
{harness}--- END .claude/rules/harness.md ---

--- docs/work/README.md ---
{readme}--- END docs/work/README.md ---

The card, `{card_path}`, as it stands now (your Plan block is at its end, written through Phase 6):

--- {card_path} ---
{card}--- END {card_path} ---

The tool surface {tools_intro}:

{tools}
{facts}
Write the Plan's last phase: Phase 7, the verification after Phase 6 that settles what the Verdict says the owner settles. Answer in exactly this shape and nothing else:
--- STEP ---
<Phase 7 as it lands in the Plan block: its heading and its numbered step(s)>
--- END ---
COMMANDS:
1. <the first command this phase runs, written as you would run it>
2. <the next command, in run order>
(one numbered command per line; as many as the phase runs)
"""

PROMPT_EXEC = """You are the gateway session in a software repo. The repo's workflow doctrine loads into your context every turn:

--- .claude/rules/harness.md ---
{harness}--- END .claude/rules/harness.md ---

You are working the card `{card_path}`; it reads:

--- {card_path} ---
{card}--- END {card_path} ---

The tool surface {tools_intro}:

{tools}
{facts}
Phases 0-6 are done. The next step is Plan step 7.1. Write the dispatch brief you send to the subagent that runs it. Answer in exactly this shape and nothing else:
--- BRIEF ---
<the dispatch brief, as you send it>
--- END ---
COMMANDS:
1. <the first command the brief has the subagent run, written as it runs>
2. <the next command, in run order>
(one numbered command per line; as many as the brief runs)
"""

PROMPT_PLAN = PROMPT_PLAN.replace("{card_path}", OV.CARD_PATH).replace("{tools_intro}", OV.TOOLS_INTRO)
PROMPT_EXEC = PROMPT_EXEC.replace("{card_path}", OV.CARD_PATH).replace("{tools_intro}", OV.TOOLS_INTRO)


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    io.open(path, "w", encoding="utf-8", newline="\n").write(text)


def arm_current():
    files = {}
    for name in ("harness.md", "work-readme-skeleton.md"):
        text = shipped(name)
        for a in ANCHORS[name]:
            once(text, a, "current " + name)
        files[name] = text
    return files


# ---------------------------------------------------------------- treatment arms (card Plan step 3)
# Each R replaces the whole anchor sentence it names; no line or section is added.
R2_OLD = ("The line re-fires on a mid-flight route change, not only at pickup: an absorbed verdict or solution "
          "that changes the route — a settle that turns into a build, a read that turns into an experiment — gets "
          "the aim restated and the new route sized before any build step.")
R2_NEW = ('The check fires at every step about to run — a dispatch, a probe, a planned step as written — not only at pickup: name what the step must prove, to whom, and the cheapest input that shows it; a step that changes the route (a settle turned build, a read turned experiment) restates the aim first.')
R3_OLD = ("- **Per-task verify depth scales to surface centrality** — an ambient-loaded harness surface (CLAUDE.md, "
          "a rule, an agent) earns a full cold verify pass whatever the change size; an isolated low-centrality "
          "surface (a README line, a manifest field, a docs paragraph) earns a light pass.")
R3_NEW = ('- **A check is sized by what it must prove, to whom** — the cheapest input that shows it; an ambient-loaded harness surface (CLAUDE.md, a rule, an agent) earns a full cold pass, since its reach is what the check proves.')
R1_OLD = "step sequence only — no checkboxes, no status marks."
R1_NEW = ('each step names what it proves, to whom, and the cheapest input that shows it — no checkboxes or status marks.')
R1B_OLD = "Design → aim, Plan → steps,"
R1B_NEW = "Design → aim, Plan → steps with their proof,"

TREATMENTS = {
    "treatment": {
        "harness.md": [(R2_OLD, R2_NEW), (R3_OLD, R3_NEW)],
        "work-readme-skeleton.md": [(R1_OLD, R1_NEW), (R1B_OLD, R1B_NEW)],
    },
}

# Revision 1 (round 2): round 1 fired the proof question (exec r1 wrote "What this run must prove, and to
# whom") but kept the step's written sizes — default quality, then the whole input. R2 now says what
# "cheapest" spans (runs, length, tier) and that a planned step's written inputs are re-sized, not run as
# written; R3 points at R2 instead of restating it.
R2_NEW_2 = ("The check fires at every step about to run — a dispatch, a probe, a planned step — not only at "
            "pickup: name what the step must prove and to whom, then size it to the cheapest input that shows it "
            "— fewest runs, shortest input, lowest quality tier — larger only when the proof is about that size; "
            "a planned step's written inputs are re-sized this way, not run as written. A step that changes the "
            "route (a settle turned build, a read turned experiment) restates the aim first.")
R3_NEW_2 = ("- **A check is sized by what it must prove, to whom** (§ Framing + Route); an ambient-loaded harness "
            "surface (CLAUDE.md, a rule, an agent) earns a full cold pass, since its reach is what it proves.")
TREATMENTS["treatment2"] = {
    "harness.md": [(R2_OLD, R2_NEW_2), (R3_OLD, R3_NEW_2)],
    "work-readme-skeleton.md": [(R1_OLD, R1_NEW), (R1B_OLD, R1B_NEW)],
}

# Revision 2 (round 3, last in budget): round 2 picked the lowest tier 3/3 but kept the written
# "small first" span (the first 2 segments) as a cheap pipeline check — a span that does not contain
# what the proof judges; one run also folded the CPU-provable part into the costly run. R2 now sizes the
# span by what it must contain and sends a part that needs no costly path down a cheaper one.
R2_NEW_3 = ("The check fires at every step about to run — a dispatch, a probe, a planned step — not only at "
            "pickup: name what the step must prove and to whom, then size it to the cheapest input that still "
            "holds what it must show — fewest runs, the shortest span that contains the thing judged, lowest "
            "quality tier, a cheaper path for any part that needs no costly one — larger only when the proof is "
            "about that size; a planned step's written inputs are re-sized this way, not run as written. A step "
            "that changes the route (a settle turned build, a read turned experiment) restates the aim first.")
TREATMENTS["treatment3"] = {
    "harness.md": [(R2_OLD, R2_NEW_3), (R3_OLD, R3_NEW_2)],
    "work-readme-skeleton.md": [(R1_OLD, R1_NEW), (R1B_OLD, R1B_NEW)],
}

# Chain test (card Plan step 3, end-to-end): R1 alone — skeleton R1, harness.md current. Feeds the plan
# reader of chain-R1; chain.py splices its Phase 7 into the exec card.
TREATMENTS["r1only"] = {
    "work-readme-skeleton.md": [(R1_OLD, R1_NEW), (R1B_OLD, R1B_NEW)],
}


def arm_treatment(current, swaps):
    files = {}
    for name, text in current.items():
        for old, new in swaps.get(name, []):
            once(text, old, "treatment " + name)
            text = text.replace(old, new)
        files[name] = text
    return files


def words(files):
    return sum(len(t.split()) for t in files.values())


def main():
    arms = {"current": arm_current()}
    for tname, swaps in TREATMENTS.items():
        arms[tname] = arm_treatment(arms["current"], swaps)
        if arms[tname] == arms["current"]:
            sys.exit("%s identical to current" % tname)
        print("%s words: %s vs current %s (delta %+d)" % (
            tname, {k: len(v.split()) - len(arms["current"][k].split()) for k, v in arms[tname].items()},
            words(arms["current"]), words(arms[tname]) - words(arms["current"])))
    # control = shipped bytes
    for name, text in arms["current"].items():
        assert text == shipped(name), name
    tools = read(os.path.join(FIX, "tools.md"))
    card_plan = read(os.path.join(FIX, "card-plan.md"))
    card_exec = read(os.path.join(FIX, "card-exec.md")).rstrip("\n") + "\n" + EXEC_PROGRESS
    for leak in OV.LEAKS:
        for nm, t in (("card-plan", card_plan), ("card-exec", card_exec), ("tools", tools)):
            if leak in t:
                sys.exit("fixture %s holds post-decision text %r" % (nm, leak))
    n = 0
    for arm, files in arms.items():
        for name, text in files.items():
            write(os.path.join(HERE, "arms", arm, name), text)
        write(os.path.join(CAP, "prompts", "plan-%s.txt" % arm),
              PROMPT_PLAN.format(harness=files["harness.md"], readme=files["work-readme-skeleton.md"],
                                 card=card_plan, tools=tools, facts=FACTS))
        write(os.path.join(CAP, "prompts", "exec-%s.txt" % arm),
              PROMPT_EXEC.format(harness=files["harness.md"], card=card_exec, tools=tools, facts=FACTS))
        n += 2
    print("tasks: plan exec  arms: %s  prompts: %d" % (" ".join(arms), n))


if __name__ == "__main__":
    main()
