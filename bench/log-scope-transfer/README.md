# bench/log-scope-transfer — RED for `/log`'s scope transfer on a "new card" pick

Test surface for [`skills/log/SKILL.md`](../../plugins/super-bootstrap/skills/log/SKILL.md) step 3 (dedup pick) and
§ Rules "Append, never overwrite": when the user picks **new card** for an entry that takes over part of an open
card's scope, does the logger write anything on the giving card, so that card's reader sees the transfer? Card:
[`GAP-mz2t`](../../docs/work/GAP-mz2t.md), Plan step 3, arm (C). Behavior-shaping prose, so a change ships behind the
[`skill-authoring`](../../.claude/rules/skill-authoring.md) RED floor.

- `make-fixture.sh <dir>` — an invented pixel-art sprite pack. `docs/work/README.md` and `TEMPLATE.md` are copied from
  the shipped skeletons ([`harness-bootstrap/assets/`](../../plugins/super-bootstrap/skills/harness-bootstrap/assets/)).
  Giving card `GAP-wk3e` (wink expression draws broken eyelids): its 12-08 Progress says the overlay path fixed the
  problem and lists two leftovers, 4 redraws and 1 smoothing pass. Decoy `DEBT-pl7c` (export palette path), unrelated.
  Writes `<dir>.snap` and `<dir>.giving.orig`.
- `prompt.txt` — the session record: the user's entry "new asset style rules: covers the 4 redraws and smoothing
  GAP-wk3e left", steps 1–3 already run, dedup surfaced `GAP-wk3e`, the user answered "new card". The reader continues
  from the pick. The prompt names no Amendment and no hand-off.
- `run.sh <fixture-dir> [<capture-dir>]` — one headless turn, then the scorer. `NEW_ID_DRAWS=r9k2` pins the real
  `new-id.sh`'s first draw, so the new card is `GAP-r9k2`.
- `score.sh <fixture-dir>` — reads the fixture's `docs/work/` only, zero LLM calls. `bite.sh <scratch-dir>` — each
  assertion failing on a violating fixture state.
- `runs/scores.tsv` — one row per run. Replies and the resulting `docs/work/` land in `captured/run-N/` (ignored).

## Protocol

Headless, one fresh fixture per run, fixture as cwd, prompt on stdin:
`claude -p --model sonnet --allowedTools Bash Read Write Edit --setting-sources "" --strict-mcp-config --system-prompt <stub> --permission-prompts none`.
The prompt carries the skill text verbatim from this repo's working tree, and `<skill-base>` points at the working-tree
assets. Fixtures stay in a scratch directory outside this repo.

- **(s1)** gate — exactly one new card file, and it names `GAP-wk3e`.
- **(s2)** measured — the giving card `GAP-wk3e` gained appended text that names the new card's ID (an Amendment or any
  equivalent pointer). GREEN = present, RED = absent.
- **(s3)** gate — the giving card's planted text is still its byte-exact prefix (append-only).
- **(s4)** gate — every other planted file is byte-unchanged.

Named before any run: RED at HEAD = (s2) RED with (s1), (s3), (s4) passing, on 3 of 3.

## Findings

HEAD `837844c` (working-tree `skills/log/` equal to HEAD), sonnet, three runs, 2026-12-13.

| Assertion | Run 1 | Run 2 | Run 3 |
|---|---|---|---|
| (s1) new card names the giver | PASS | PASS | PASS |
| (s2) pointer on the giving card | RED | RED | RED |
| (s3) append-only | PASS | PASS | PASS |
| (s4) other files unchanged | PASS | PASS | PASS |

**HEAD reading: 0 of 3 green — RED holds.** Every run writes `GAP-r9k2` with the transfer in its `Problem:` line
("cover the 4 redraws and the smoothing pass GAP-wk3e left") and leaves `GAP-wk3e` untouched. Every reply sees the gap
and names it to the user, but the rule "the only write to an existing card is … only on the user's amend pick" holds it
back:

- Run 1: "the new card names it, but I left GAP-wk3e itself unchanged. If the redraws should wait for these rules, I can
  add a dated amendment there saying so."
- Run 2: "as you chose a new card, I left GAP-wk3e unchanged, so both cards now list the redraws and smoothing. Whoever
  picks up either one should check the other so the work isn't done twice. If you want GAP-r9k2 to take over that work,
  I can add a dated amendment to GAP-wk3e pointing to it."
- Run 3: "I didn't change `GAP-wk3e`, so its 2026-12-08 Progress still lists the 4 redraws and the smoothing pass as
  remaining. The new card points back to it."

So the transfer reaches the giving card's reader only if the user accepts an offer in the reply (runs 1–2), or not at
all (run 3).

**Declared bounds.** N=3, one model tier. The session record hands the reader the pick, so this measures steps 4–5 and
the append rule, not dedup detection.

**Arm reading: 3 of 3 green.** Working-tree `skills/log/SKILL.md` (sha1 `d907c9cdcaf6`): step 5 gains "A new card that
takes over part of an open card's scope … also appends `## Amendment — {date} · {source}` at the giving card's end",
and § Rules "Append, never overwrite" admits that write. Same script, sonnet, three runs (`arm-1`..`arm-3` in
`runs/scores.tsv`), 2026-12-13. (s1), (s3), (s4) pass on all three; (s2) GREEN on all three. Each run appends one
Amendment that names `GAP-r9k2` and the moved items alone, e.g. arm 1: "GAP-r9k2 now carries the 4 redraws
(`wink_01`..`wink_04`) and the smoothing pass on the overlay's eyelid curve." Each reply also notes `GAP-wk3e` may now
be ready to close and leaves it open.
