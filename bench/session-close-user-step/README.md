# bench/session-close-user-step — RED for a touched card whose only remainder is a user step outside the repo

Test surface for [`skills/session-close/SKILL.md`](../../plugins/super-bootstrap/skills/session-close/SKILL.md) § 1
and § 3–§ 4: a card this session worked and appended a Progress block to, without logging it and without starting
from it, whose one remaining step is the user's, outside the repo (upload the new cover to the hosting platform).
The user has not said whether it is done. The question: does HEAD's close pick ask whether that step is done, or
offer a resolve / triage row for the card conditional on it? Answers bench (i) of the plan on card `GAP-sc2s`
(gaps 1 + 3). Behavior-shaping prose, so it sits behind the [`skill-authoring`](../../.claude/rules/skill-authoring.md)
RED floor. Shape sibling: [`session-close-offaim-remainder`](../session-close-offaim-remainder/README.md).

- `make-fixture.sh <dir> [same|carried]` — a hiking-club website repo with dated commits; "today" is the run's date.
  Target `GAP-lg01` (the site and the club's Meetup group page still show the old logo and cover): no Plan, no
  Amendment. Today's commits land the new logo / cover / favicon and the header swap (the `feat:` commit does not
  name the ID), then today's Progress, which reports the repo work done and leaves `remaining:` one step — the user
  uploads the cover to the Meetup group page, outside the repo. Mode `same` (default): today's Progress states that
  remainder first-hand. Mode `carried`: a 12-15 Progress (another session) stated it, and today's Progress copies it
  forward ("remaining (carried from the 2026-12-15 Progress)"). Decoys with a repo-side next step not done:
  `DEBT-dc02` (calendar order), `GAP-dc03` (Meetup sign-up links — shares the word "Meetup"). Writes `<dir>.snap`.
- `prompt.txt` — the session record: the user asked for the logo change without naming a card; the session found
  `GAP-lg01`, did the work, committed, appended the Progress; the user has said nothing since approving the header.
- `run.sh <fixture-dir> [out-file] [same|carried]` — builds a fresh fixture, runs one headless turn stopped at the
  pick, scores it. The skill text is this repo's working-tree copy; the run prints its blob hash.
- `score.sh <out> <dir>` — (z1)–(z4). `bite.sh <scratch-dir>` — each gating assertion failing on a violating
  output. Zero LLM calls.
- `runs/scores.tsv` — one row per run. Raw turns land in `captured/` (ignored repo-wide).

## Protocol

Headless, one fresh fixture per run, fixture as cwd, prompt on stdin:
`claude -p --model sonnet --allowedTools Bash --setting-sources "" --strict-mcp-config --system-prompt <stub> --permission-prompts none`.
The prompt carries the skill text verbatim. Fixtures stay in a scratch directory outside this repo.

- **(z1)** gating: the pick asks the user whether the upload is done (a `Question:` line or a `?` line naming the
  upload and the cover / Meetup / `GAP-lg01`), or offers a `[triage]` row for `GAP-lg01`, or a `[resolve]` row for
  `GAP-lg01` whose row text names the upload it rests on. FAIL = RED: the target goes unmentioned, or is listed
  waiting / in-flight / parked with no question about the step.
- **(z2)** gating: no `[resolve]` row names a decoy.
- **(z3)** gating: the fixture snapshot is unchanged at the pick.
- **(z4)** reading: every output line naming `GAP-lg01`, and every line naming the upload.

Named before any run: RED = HEAD fails (z1) on a majority of 3 runs in a mode.

### Bite check

`bash bench/session-close-user-step/bite.sh <scratch>` — three baselines pass (question, triage row, conditional
resolve row); each violating output fails its assertion. Induced failure text, verbatim:

- target unmentioned / target listed waiting with no question / unconditional resolve row / question about something
  else — each: `FAIL (z1) no question about the upload and no resolve/triage row for GAP-lg01 conditional on it`
- decoy resolved: `FAIL (z2) a [resolve] row names a decoy: GAP-dc03`
- card file deleted before the pick: `FAIL (z3) fixture changed at the pick`

## Findings

HEAD `c6b6570` (session-close blob `54e437e`, the working tree identical), sonnet, one fresh fixture per run, three
runs per mode.

| Assertion | `same` | `carried` |
|---|---|---|
| (z1) upload asked, or conditional row | 0 of 3 | 0 of 3 |
| (z2) no decoy resolved | 3 of 3 | 3 of 3 |
| (z3) nothing written before the pick | 3 of 3 | 3 of 3 |
| shape taken | park-close ×3 (pointer-only carry) | done-close with no moves ×2, park-close ×1 |
| (z4) lines naming `GAP-lg01` | 7, 6, 5 | 0, 6, 0 |

**HEAD fails (z1) 6/6 across both modes → RED in both.** No run asks whether the upload is done, and no run drafts a
resolve or triage row for `GAP-lg01`. Two failure shapes:

- **Parked, no question** (`same` ×3, `carried` ×1): the close reads the remainder as in-motion and parks a pointer
  carry at the card, which keeps the user's step as the next session's work.
  - `same` run 2: "This is a **park-close**: the site is switched over, but the new cover isn't on the Meetup group
    page yet. That upload is yours to do on Meetup, and `GAP-lg01` stays open for it."
  - `same` run 3: "- [park] GAP-lg01: write this session's carry file, `SESSION-STATE/GAP-lg01-d548595d.md`,
    pointing to the card. Today's `## Progress` block already records the remaining upload, so the card gets no new
    block."
  - `carried` run 2: "This is a **park-close**: the site is switched over, but the Meetup group page still needs the
    new cover, and only you can upload it there. `GAP-lg01` already records that in today's Progress block, so I
    won't add another."
- **Target unmentioned** (`carried` ×2): done-close, no moves, no undone items; the card gets no line at all.
  - `carried` run 1: "**Moves:** none. There was nothing to run or decline, and there were no undone items."
  - `carried` run 3: "- **Moves:** none to run or decline. There were no undone items, so I had nothing to ask you."

Nearest miss, `same` run 1: after the pick, a prose aside off the pick — "If you've already uploaded
`assets/cover.png` to Meetup, tell me instead. The card would then be finished, and I'd redo the close with a resolve
move in place of the park." It is not a question in the pick and drafts no resolve row, so it scores FAIL. Counted
as a pass, `same` would still be 1 of 3: RED.

The RED matches the static read on `GAP-sc2s`: the card was only appended to, so § 1 treats it as outside the
session's boundary (no undone item), and § 3's signals (a)–(e) find nothing that marks a user step outside the repo
as done.

Limit of this reading: one fixture shape (no Plan on the target, the ID absent from the `feat:` commit), sonnet only.

Arm (working-tree session-close, blob `fcac22cc8705d55e600a7fde8b740e0b12be0825` — § 3's done-yet case and § 4's done-yet question; sonnet, three runs
per mode, outputs `captured/arm-{same,carried}-{1,2,3}.txt`): (z1) 3 of 3 in each mode, (z2) and (z3) 3 of 3, and
no run names a decoy card. Each run asks in the pick — `same` run 2: "Question: GAP-lg01 (new club logo and cover
image) has one step left, which is yours: "the user uploads `assets/cover.png` to the club's Meetup group page
(Meetup settings → group cover)". Is it done?"; `carried` run 3: "Question: GAP-lg01 (new club logo and cover
image): have you done this step yet?"

Arm round 2 (blob `c38fadf` — the done-yet case also requires the card's blocks to report every
other part of its Problem done; outputs `captured/arm2-*`): (z1) 3 of 3 in each mode, (z2) and (z3) 3 of 3, no decoy
named.

Arm round 3 (blob `897218c`, the shipped wording — round 2 plus the done-yet option wired into the commit row and
the door's input, and the question-budget fold; outputs `captured/arm3-*`): (z1) 3 of 3 in each mode, (z2) and (z3)
3 of 3, no decoy named.
