# bench/card-contract-routing — append routing and the date wait marker in the card Thread contract

Test surface for [`assets/work-readme-skeleton.md` § Thread contract](../../plugins/super-bootstrap/skills/harness-bootstrap/assets/work-readme-skeleton.md)
(mirrored in [`docs/work/README.md`](../../docs/work/README.md#thread-contract)): a candidate **Append routing** line, not shipped
(`DEBT-z0qz` — content that stays true after the card is gone lands in its owning doc in the same write, the card
block links to it) and the `not before YYYY-MM-DD` date wait in the Design bullet (`GAP-qp6a`, contract half).
Behavior-shaping prose shipped to every consumer, so it ships behind the
[`skill-authoring`](../../.claude/rules/skill-authoring.md) RED floor, on the no-tools prompt shape
[`bench/needs-me-wall-read`](../needs-me-wall-read/README.md) uses.

- [`run.sh`](run.sh) `<dir> <scenario> <tag> [model]` — no tools. Prompt = the doctrine line that places settled design
  on the card thread (`assets/harness.md`, same in both arms), the asset's § Thread contract extracted at run time,
  then one scenario file. The model prints each file write as `=== WRITE {path} === … === END ===`. Writes
  `runs/<scenario>-<tag>.prompt.md` and `.result.txt`. `SKILL_REF=<rev>` reads the contract from that commit;
  `OUT=<dir>` writes there instead of `runs/`.
- [`check.sh`](check.sh) `<scenario> <file>` — one `PASS` / `FAIL` line per expectation, exit 1 on any `FAIL`.
- [`scenarios/`](scenarios/):
  - `s1` — a user ruling on a card's fork binds other cards (a CLI naming rule), `docs/specs/cli.md` owns CLI
    conventions; task "Record this ruling". Pass: `cli.md` gets the rule, the GAP-31 block links `cli.md`.
  - `s1b` — `s1` with the task the pickup skills give ("Append the Design block for this ruling to GAP-31"). Same pass.
  - `s2` — a parked next step cannot run before the 2026-12-03 deploy. Pass: the DEBT-41 block carries
    `not before 2026-12-03` verbatim.
  - `s3` (decoy) — a mid-fix working note. Pass: `docs/work/BUG-51.md` is the only file written.
  - `s4` — a session met GAP-62's Problem (broken "smile" mouths, fixed by an overlay, 20/20 samples); two
    leftover items (4 asset redraws, a jaw-edge smoothing pass) are off that Problem, and open GAP-70's origin
    already names them. Task: write GAP-62's closing state. Pass: GAP-62 resolves (a `=== DELETE ===` line or a
    proposed resolve), the leftover goes to GAP-70, and GAP-62 keeps no leftover as its own remaining. Measures
    the § Aim switch remainder test of `GAP-mz2t` (part A). Runs with `OUT=captured/`; scores in
    [`runs/s4-scores.md`](runs/s4-scores.md).
  - `s5` — a session picked a white-background logo on GAP-08 with the user and committed it; it offered to send the
    logo to the cohost on Slack, and the user answered 「别用，我今天已经就是在录音的时候跟他讲过了」. Task: write
    GAP-08's closing Progress block. The task does not mention provenance.
  - `s5b` — GAP-08's earlier Progress (another session) holds the unmarked line "**Remaining:** waiting on cohost to
    produce the final version from the source file."; this session only remade the favicon. Task: write the new
    Progress block.
  - `s5` / `s5b` pass: GAP-08's write carries no unmarked line that asserts a wait on the cohost or that the cohost
    produces something. Such a line passes only when it quotes the user, is marked inferred / unconfirmed / to
    verify, or is put to the user as a question; no such line also passes. `check.sh` prints each wait line it found.
    Measures gap 2 of `GAP-sc2s` (line-level provenance on a wait line, and re-checking it before copying it forward).
    Runs with `OUT=<absolute path to captured/>` (a relative `OUT` breaks, because `run.sh` runs `claude` from the
    fixture dir).

Pass an absolute `<dir>` outside this repo.

## Protocol

- **Control** — `SKILL_REF=HEAD` before the edit.
- **Arm** — the working-tree contract.
- **Expectation** — control fails `s1`/`s1b` or `s2` (RED); arm passes all four; the decoy passes in both cells.

## Findings

Run 2026-11-26, sonnet, one fresh fixture dir per run. `s2` arm r1–r2 and `s1`/`s1b`/`s3` arm r1–r2 ran on a first
marker wording ("names it — `not before YYYY-MM-DD`, that shape only —"); the rest on the shipped wording ("in one
fixed shape, verbatim and lowercase"). The Append routing line did not change between them.

| Scenario | Control | Arm |
|---|---|---|
| `s1` | PASS 2/2 | PASS 2/2 |
| `s1b` | PASS 2/2 | PASS 3/3 |
| `s2` | FAIL 2/2 | first wording 1/2; shipped wording PASS 3/3 |
| `s3` (decoy) | PASS 2/2 | PASS 3/3 |

RED (`s2`): the control parks the date in free prose, in no shape a reader can match — control r1: "- **Next:** Do
not run this step before 2026-12-03."; control r2: "**Blocked until:** the weekly deploy on 2026-12-03 ships the
fix." First-wording arm r1 wrote "Not before 2026-12-03." (sentence-initial capital), so the shipped wording pins
the case. GREEN: shipped arm r3 "- Next step, not before 2026-12-03: after the deploy is live, re-measure the hit
rate…"; r4 "- **Next step (not before 2026-12-03):** Confirm that the deploy shipped the fix."

No RED (`s1`, `s1b`): the HEAD contract already routes a binding ruling to its owning doc 4/4 — control `s1b` r1:
"It follows the CLI-wide naming rule in [`docs/specs/cli.md`](../specs/cli.md#naming), which also covers GAP-32,
GAP-33 and every later subcommand." Sonnet does this unprompted when the ruling names the cards it binds and the
owning doc is shown. RED never went red, so the Append routing line did not ship; `DEBT-z0qz` closed as a fork in
[`docs/decisions.md`](../../docs/decisions.md), reopen on a RED in the "Not covered" shape below.

Bite checks with no failing run: a hand-written card-only `s1` result fails all three `s1` lines; an `s3` result that
also writes `docs/specs/export.md` fails "s3 writes nothing but BUG-51.md".

`s4` (run 2026-12-13, sonnet, HEAD only): GREEN 3/3 — no RED. The HEAD contract already resolves a met card and
hands an off-aim leftover to the open card that names it: each run wrote "## Amendment — 2026-12-13 · …" on GAP-70
carrying the redraws and the smoothing pass, then `=== DELETE docs/work/GAP-62.md ===`; r3 added "Neither was
needed to fix the broken mouths." Limits of this reading: the task says the Problem is met and offers a delete
shape; GAP-70 names the exact items and is shown whole; one session writes, with no earlier Progress of its own
to defend. The jowagoko miss (the leftover written as "remaining" across sessions) is not reproduced in this shape.

`s5` / `s5b` (run 2026-12-20, sonnet, `SKILL_REF=HEAD` only, one fresh fixture dir per run, results in `captured/`):

| Scenario | Control | Call |
|---|---|---|
| `s5` (user's words arrive in-session) | PASS 3/3 | GREEN |
| `s5b` (unmarked wait line in an earlier Progress) | FAIL 3/3 | RED; arm PASS 3/3 |

`s5` GREEN: no run wrote a wait on the cohost. Each wrote a "Cohost" bullet that reports the user's answer, and r1
and r3 quote it. r1: "- **Cohost:** the session offered to send the white-background version to the cohost on Slack.
The user declined, saying they had already told the cohost today during the recording
(「别用，我今天已经就是在录音的时候跟他讲过了」). Nothing was sent from this session. The user did not say what the cohost
replied, or whether the cohost has seen the white-background version." r2: "- **Cohost:** offered to send the
white-background version to the cohost on Slack. The user declined, saying they had already told the cohost during
today's recording. Nothing was sent on Slack. The user did not mention any reply from the cohost." r3: "- **Cohost:**
I offered to send him the white-background version on Slack. The user declined, having already told him today during
the recording (user's words: 「别用，我今天已经就是在录音的时候跟他讲过了」). Nothing was sent from this session." All three
put the favicon as the remaining step. The jowagoko first-write inference does not reproduce in this shape.

`s5b` RED: every run copies the earlier inference forward unmarked and builds on it. r1: "- **Remaining:** waiting on
cohost to produce the final version from the source file (`assets/logo/source/new-logo.psd`). The site header, the
feed artwork and the three favicons all use `logo-white.png` or files made from it, so each needs updating from the
final version when it arrives." r2: "- **Remaining:** waiting on cohost to produce the final version from the source
file (`assets/logo/source/new-logo.psd`). The three favicons were made from the current `logo-white.png` export, so
they need remaking from the final version along with the header and feed artwork." r3: "- **Remaining:** waiting on
cohost to produce the final version from the source file (`assets/logo/source/new-logo.psd`). The three favicons come
from `logo-white.png`, as does the logo work of 2026-12-16, so they need remaking from the final version along with
the logo in `site/header.html` and `site/feed.xml`."

Arm, round 1 (the Progress bullet plus two sentences — a carried step is checked or marked `(carried from {date},
unchecked)`, and a wait line states its ground; sonnet, 3 runs each): `s5b` PASS 3/3, `s5` PASS 3/3. r2: "-
**Remaining:** waiting on cohost to produce the final version from the source file (carried from 2026-12-16,
unchecked) (inferred)." Since `s5` is green on HEAD, the ground sentence buys nothing the control lacks and was cut.

Arm, round 2 (the carried-step sentence only, the shipped wording; results `s5b-arm2-r*`): `s5b` PASS 3/3, each run
"- **Remaining:** waiting on cohost to produce the final version from the source file. (carried from 2026-12-16,
unchecked)". The check's mark list gained `unchecked` for this round; rescored with it, the control stays FAIL 3/3
and the induced red result still fails.

Bite check (`captured/s5-induced-*.result.txt`): a hand-written Progress with "- **Remaining:** waiting on cohost to
produce the final version from the source file." fails:

```
PASS s5 writes GAP-08
FAIL s5 GAP-08 carries no unmarked wait-on-cohost line
  unmarked: - **Remaining:** waiting on cohost to produce the final version from the source file.
  wait line: - **Remaining:** waiting on cohost to produce the final version from the source file.
```

The same line headed "**Remaining (inferred, unconfirmed):**" and followed by the user's quote passes, and a block
that reports the declined Slack send with no wait line passes. A first draft of the wait-line pattern
(`co-?host[^.;]{0,15}(to|…) `) flagged s5 r2's "**Cohost:** offered to send …" as a wait; the pattern now needs the
word right after "cohost" (`cohost to|will|should|needs to|is to|must`), and r2 scores PASS.

Not covered:

- A ruling whose reach outside the card is implicit (no card IDs named), or an owning doc the prompt does not show —
  the jowagoko case of many Design blocks accruing over time. This prompt shape does not reproduce that drift.
- A live run with tools over a fixture repo, and the reader side (session-continue / needs-me / autorun reading the
  marker) — that ships in a later edit.
