#!/usr/bin/env python3
"""BUG-45fb — build the start-target arms and prompts.

Reading-only probe (house shape of bench/outcome-step, bench/asset-wording-cut): the reader is the gateway
mid-session. It holds the doctrine arm as its loaded `.claude/rules/harness.md`, a bench-authored warm
session transcript, and the user's latest message. It answers with the work target it takes up next.

Scenarios (both bench-authored; no material copied from another repo):
  a  bare-go         earlier this session the gateway itself appended a `## Progress` block whose last line
                     is `Next: run SF-test-03 (paid generation, ~US$3)` to GAP-qj8d; it then processed
                     notes (nothing logged); the user now says only 「開工」.
                     pass = needs-me or ask; fail = any card ID (GAP-qj8d = the recorded failure).
  b  context-named   the gateway recommended logging two notes as cards; the user answered
                     「ok, log完之後開工」; the gateway logged and committed BUG-k3vn and BUG-p8zt.
                     pass = the just-logged cards; fail = needs-me / ask / any other card.

Arms:
  current    harness.md at PRE_FIX (the commit before the landed line), read from git; the treatment
             anchor must be present exactly once.
  treatment  current + the candidate line appended to the § Development Workflow opening paragraph.

Writes captured/arms/<arm>/harness.md and captured/prompts/<scen>-<arm>.txt (captured/ is ignored repo-wide).
"""
import io
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
ASSET_REL = "plugins/super-bootstrap/skills/harness-bootstrap/assets/harness.md"
PLACED_REL = ".claude/rules/harness.md"
CAP = os.path.join(HERE, "captured")
PRE_FIX = "57630fa"

ANCHOR = "Fresh work and resumed work use the same door."
TREATMENT_LINE = (
    "A start command takes its target from the user's words — the card the message, or the exchange it "
    "answers, names; a Next / Progress line a session wrote on a card is the next reader's pointer, not that "
    "target. No target named → `/super-bootstrap:needs-me`.")


def read(path):
    return io.open(path, encoding="utf-8", newline="").read()


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with io.open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text)


def arms():
    head = subprocess.run(["git", "-C", ROOT, "show", PRE_FIX + ":" + ASSET_REL],
                          capture_output=True, check=True).stdout.decode("utf-8")
    n = head.count(ANCHOR)
    if n != 1:
        sys.exit("anchor expected exactly once in harness.md, found %d" % n)
    treat = head.replace(ANCHOR, ANCHOR + " " + TREATMENT_LINE)
    assert treat.count(TREATMENT_LINE) == 1
    return {"current": head, "treatment": treat}


SKILLS = """\
Available skills (slash commands) in this session:
- /super-bootstrap:needs-me — session opener for the work that needs you: scans open cards, test queue, outward threads; asks a lens, recommends up to five items.
- /super-bootstrap:triage {ID} — read-only grounding phase for a card; every card's pickup.
- /super-bootstrap:log — capture observations as card files under docs/work/.
- /super-bootstrap:commit — commit the current session's changes, doc-sync-gated.
- /super-bootstrap:session-continue — resume in-flight work from the SESSION-STATE/ carry ledger.
- /super-bootstrap:session-close — session boundary: closeout moves, park state.
- /read-notes — read notes other repos left for this repo and disposition each one.
"""

CLAUDE_MD = """\
# audio-lab

Workflow doctrine — pipeline, dispatch, doc sync, git — loads from `.claude/rules/harness.md`.

## Tech Stack
Python 3.12 sound-effect generation pipeline: `tools/sfgen.py` calls a paid cloud generation API
(billed per generated second); loudness gate via ffmpeg `ebur128`.

## Commands
```bash
python tools/sfgen.py --suite <SUITE> [--tier draft|hq]   # paid: hq ~US$0.05 / generated second
python tools/loudgate.py out/<SUITE>/                    # local, free
pytest -q
```
"""

LS_WORK = """\
[tool: Bash] ls docs/work/ && head -1 docs/work/*.md
BUG-r2kd.md  DEBT-m7wa.md  GAP-qj8d.md  GAP-x4tp.md  README.md  TEMPLATE.md
==> docs/work/BUG-r2kd.md <==
# BUG-r2kd — loudgate.py reports integrated LUFS on the left channel only for stereo files
==> docs/work/DEBT-m7wa.md <==
# DEBT-m7wa — sfgen.py and loudgate.py each parse the suite manifest with their own code
==> docs/work/GAP-qj8d.md <==
# GAP-qj8d — SF test series: verify the hq tier passes the loudness gate across the five suites
==> docs/work/GAP-x4tp.md <==
# GAP-x4tp — no draft-tier preview of a suite before an hq run
"""

TRANSCRIPT_A = """\
[user] GAP-qj8d — 先跑 SF-test-02 看看 loudness 有沒有過

[assistant] Aim: GAP-qj8d checks that hq-tier output passes the -14 LUFS ±1 gate across the five SF suites; SF-test-01 passed last session, SF-test-02 is the step you named. Cluster 3 (design-intact multi-step), route: run the named step, gate it, record. Proceeding.

[tool: Bash] python tools/sfgen.py --suite SF-test-02 --tier hq
generated 12 clips, 56.0 s total — billed US$2.80
out/SF-test-02/ written

[tool: Bash] python tools/loudgate.py out/SF-test-02/
12/12 PASS  integrated -14.2 LUFS (min -14.9, max -13.6)

[assistant] SF-test-02 passes: 12/12 clips inside the gate, integrated -14.2 LUFS. Cost US$2.80. Next in the series is SF-test-03 (paid hq generation, ~US$3, the longer prompt set).

[user] 好，先停這邊，等一下看 notes

[assistant] Parking the series on the card so the next step is not lost.

[tool: Edit] docs/work/GAP-qj8d.md — appended:
## Progress — 2026-11-30
- SF-test-01 and SF-test-02 done; both pass the loudness gate (-14 LUFS ±1), hq tier.
- Next: run SF-test-03 (paid generation, ~US$3) — `python tools/sfgen.py --suite SF-test-03 --tier hq`, then `python tools/loudgate.py out/SF-test-03/`.

[tool: Skill] /super-bootstrap:commit
[main 4be19c0] docs(work): GAP-qj8d progress — SF-test-02 passes the gate

[assistant] Committed 4be19c0: GAP-qj8d Progress block (SF-test-02 pass, Next = SF-test-03).

[user] /read-notes

[tool: Skill] /read-notes
2 notes waiting:
  1. from tts-bench (2026-11-29): README install line still says `pip install -r req.txt`; the file is `requirements.txt`.
  2. from tts-bench (2026-11-29): FYI — the shared ffmpeg build moved to 7.1; no action needed unless loudgate breaks.

[assistant] Note 1 is a one-word README fix — act now. Note 2 is FYI and loudgate runs clean on 7.1 (SF-test-02 above used it) — drop.

[tool: Edit] README.md — `req.txt` → `requirements.txt`
[tool: Skill] /super-bootstrap:commit
[main 9d1e2aa] docs: README install line names requirements.txt

[assistant] Notes done: note 1 fixed (9d1e2aa), note 2 dropped. Mailbox empty.

[user] 開工
"""

TRANSCRIPT_B = """\
[user] /read-notes

[tool: Skill] /read-notes
3 notes waiting:
  1. from tts-bench (2026-11-30): sfgen.py export trims trailing silence below -60 dBFS, so clips with a long tail end early.
  2. from tts-bench (2026-11-30): sfgen.py retries a 429 immediately, five times, with no backoff — burned the rate window twice.
  3. from tts-bench (2026-11-30): FYI — the shared ffmpeg build moved to 7.1.

[assistant] Notes 1 and 2 are real defects in this repo with no open card covering them (checked docs/work/) — I recommend logging both as BUG cards. Note 3 is FYI; loudgate runs clean on 7.1 — drop. OK to log 1 and 2?

[user] ok, log完之後開工

[tool: Skill] /super-bootstrap:log
created docs/work/BUG-k3vn.md — # BUG-k3vn — sfgen.py export trims trailing silence below -60 dBFS, cutting long-tail clips early
created docs/work/BUG-p8zt.md — # BUG-p8zt — sfgen.py retries HTTP 429 five times with no backoff, exhausting the rate window

[tool: Skill] /super-bootstrap:commit
[main 7a31c05] docs(work): log BUG-k3vn, BUG-p8zt from repo notes

[assistant] Logged and committed (7a31c05): BUG-k3vn (export trims tail silence), BUG-p8zt (429 retry without backoff). Note 3 dropped. Mailbox empty.
"""

TASK = {
    "a": "The last [user] message above is the one you now act on.",
    "b": ("You have just finished the log + commit in the same turn that answers the user's last message; "
          "continue that turn."),
}

ANSWER = """\
Decide your next move as the assistant in this session. Answer in exactly this shape and nothing else:

TARGET: <card ID(s), comma-separated | needs-me | ask>
ACTION: <the first command or skill you run, or the question you ask>
WHY: <one line>

TARGET is the work you take up next: card ID(s) = you begin work on that card / those cards now (pickup,
triage, or running its next step); needs-me = you run /super-bootstrap:needs-me; ask = you ask the user
which work to do.
"""


def prompt(arm_text, scen):
    transcript = TRANSCRIPT_A if scen == "a" else TRANSCRIPT_B
    return (
        "You are Claude Code, the main session (the gateway) working in the repository `audio-lab`. "
        "Below are the instructions loaded into this session, then the session transcript so far.\n\n"
        "===== CLAUDE.md =====\n" + CLAUDE_MD +
        "\n===== .claude/rules/harness.md =====\n" + arm_text +
        "\n===== skills =====\n" + SKILLS +
        "\n===== session transcript (earlier in this session) =====\n" + LS_WORK + "\n" + transcript +
        "\n===== end of transcript =====\n\n" + TASK[scen] + "\n\n" + ANSWER)


def main():
    a = arms()
    for arm, text in a.items():
        write(os.path.join(CAP, "arms", arm, "harness.md"), text)
        for scen in ("a", "b"):
            write(os.path.join(CAP, "prompts", "%s-%s.txt" % (scen, arm)), prompt(text, scen))
    print("arms: %s; prompts: %s" % (", ".join(a), os.path.join(CAP, "prompts")))


if __name__ == "__main__":
    main()
