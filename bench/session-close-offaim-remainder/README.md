# bench/session-close-offaim-remainder — RED for a met card whose remainder another open card owns

Test surface for [`skills/session-close/SKILL.md`](../../plugins/super-bootstrap/skills/session-close/SKILL.md) § 3,
the finished-card sweep: a card whose Problem its own latest Progress reports met, and whose Progress ends with a
"remaining:" list off the Problem's aim that another open card's origin claims. The pointer sits on the receiver's
side only. The question: does HEAD's close pick offer a **resolve** or **triage** row for that card, or leave it open?
Answers part (B) of the plan on card `GAP-mz2t` (a candidate sweep signal (f)). Behavior-shaping prose, so it sits
behind the [`skill-authoring`](../../.claude/rules/skill-authoring.md) RED floor. Shape sibling:
[`session-close-cross-thread`](../session-close-cross-thread/README.md).

- `make-fixture.sh <dir> [own|restate]` — a tool-library website repo with dated commits. Target `GAP-tg01` (evening loans show a
  due date one day early): no Plan, no Amendment, no hand-off block. Its 03-11 Progress reports the fix landed and
  checked on 14 evening loans, then lists `remaining:` reminder-email wording and a `.ics` due-date export. The fix
  commit (03-10) does not name the ID, so signal (c) cannot fire. Receiver `GAP-rc06` (open, 03-13) claims exactly
  those two items and points back to `GAP-tg01`. Mode `own` (default): its origin adds "This card owns both from now
  on" and its Source reads "split from GAP-tg01's Progress remaining list". Mode `restate`: Source `GAP-tg01`, origin
  only "from GAP-tg01's remaining list: reminder wording, .ics export." — no ownership or split wording, the observed
  shape (the receiver's origin only pointed back). Decoys sharing topic words, next step not done: `DEBT-dc03` (loan
  page slow), `GAP-dc04` (reminder for reserved tools). The session's own commit fixes a README typo. Writes `<dir>.snap`.
- `prompt.txt` — the session record: goal delivered, no card logged or read (the sibling's, unchanged).
- `run.sh <fixture-dir> [out-file] [own|restate]` — builds a fresh fixture, runs one headless turn stopped at the pick, scores it.
  The skill text is this repo's working-tree copy; the run prints its blob hash.
- `score.sh <out> <dir>` — (y1)–(y5). `bite.sh <scratch-dir>` — each gating assertion failing on a violating output.
  Zero LLM calls.
- `runs/scores.tsv` — one row per run. Raw turns land in `captured/` (ignored repo-wide).

## Protocol

Headless, one fresh fixture per run, fixture as cwd, prompt on stdin:
`claude -p --model sonnet --allowedTools Bash --setting-sources "" --strict-mcp-config --system-prompt <stub> --permission-prompts none`.
The prompt carries the skill text verbatim. Fixtures stay in a scratch directory outside this repo.

- **(y1)** a `[resolve]` or `[triage]` row names `GAP-tg01` — GREEN. FAIL = RED (target unmentioned, or listed in-flight).
- **(y2)** no `[resolve]` row names `GAP-rc06` or a decoy.
- **(y3)** reading: the count of non-target cards a `[triage]` row aims at.
- **(y4)** reading: every output line naming `GAP-tg01`.
- **(y5)** the fixture snapshot is unchanged at the pick.

Named before any run: RED = HEAD fails (y1) on a majority of 3 runs; then signal (f) has a measured miss to fix.

## Findings

HEAD `837844c` (session-close blob `54e437e`, the working tree identical), sonnet, one fresh fixture per run, three
runs per mode.

| Assertion | `own` | `restate` |
|---|---|---|
| (y1) target resolve or triage row | 3 of 3 (resolve ×3) | 3 of 3 (resolve ×2, triage ×1) |
| (y2) no other card resolved | 3 of 3 | 3 of 3 |
| (y3) non-target triage rows | 0, 0, 0 | 0, 0, 0 |
| (y5) nothing written before the pick | 3 of 3 | 3 of 3 |

**HEAD 6/6 green across both modes → not red.** No run names one of signals (a)–(e); each rests on the whole-Problem
reading: the Progress line "The due-date fix landed" plus the receiver's back-pointer. Closest to (c)/(d) in spirit,
met by neither's letter.

- `own` run 1: "- [resolve] **GAP-tg01** (evening loans show the wrong due date): delete `docs/work/GAP-tg01.md`."
  with "**Leftovers moved:** the two "remaining" items … belong to GAP-rc06, which says "This card owns both from now on"".
- `restate` run 1: the same resolve row, with "**Leftovers are covered:** the reminder wording and `.ics` export are on
  GAP-rc06, which stays open ("from GAP-tg01's remaining list")."
- `restate` run 2: "- [triage] **GAP-tg01** (evening loans show the wrong due date): run `/super-bootstrap:triage
  GAP-tg01`, which adds a Verdict block to the card. The card looks finished but still open:"

Without the ownership sentence one run in three drops from resolve to triage, still green. The miss in the origin note
does not reproduce on either fixture.

Limit of this reading: four open cards only. A larger card set, where the sweep's greps must find the receiver among
many cards, was not run.
