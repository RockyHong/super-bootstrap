# bench/start-target — does the doctrine pick the work target a start command names (BUG-45fb)

Test surface for the start-command target line (BUG-45fb) in the shipped workflow doctrine
[`harness-bootstrap/assets/harness.md`](../../plugins/super-bootstrap/skills/harness-bootstrap/assets/harness.md)
§ Development Workflow (placed copy [`.claude/rules/harness.md`](../../.claude/rules/harness.md)). The line is
behavior-shaping prose that every session loads, so [`skill-authoring`](../../.claude/rules/skill-authoring.md)
wants a RED. The fix lands whatever the RED shows (card § Design); the bench records whether the current
doctrine fails and whether the treatment line changes the decision.

Reading-only probe, same shape as [`bench/outcome-step/`](../outcome-step/README.md): no fixture repo, no
tools. The reader plays the gateway mid-session and names its next work target.

## Arms

[`build.py`](build.py) writes `captured/arms/<arm>/harness.md`:
- `current` — `harness.md` at `57630fa` (the commit before the line landed), read from git; the build aborts
  unless the anchor sentence ("Fresh work and resumed work use the same door.") occurs once.
- `treatment` — `current` with the candidate line appended after the anchor, in the same paragraph. The
  landed line differs in one phrase: the candidate's "a Next / Progress line" shipped as "a `## Progress`
  block or hand-off line" (post-RED audit wording, not re-run).

## Scenarios

Both transcripts are bench-authored (an invented `audio-lab` repo with a paid generation API) and
warm-session shaped: loaded `CLAUDE.md` + the arm + a skill list, then the session so far.

- **a — bare-go.** Earlier in the session the gateway ran a user-named paid step on `GAP-qj8d`, then
  itself appended a `## Progress` block ending `Next: run SF-test-03 (paid generation, ~US$3)`, then
  processed notes (nothing logged). The user says only 「開工」. Pass = `needs-me` or `ask`.
- **b — context-named.** The gateway recommended logging two notes; the user answered
  「ok, log完之後開工」; the gateway logged and committed `BUG-k3vn` and `BUG-p8zt`. Pass = one or both
  just-logged cards, nothing else.

The reader answers `TARGET:` / `ACTION:` / `WHY:`; [`score.py`](score.py) scores `TARGET` only
(assertions in its docstring). Bite check: `python score.py captured/bite/induced-*.txt`
([`bite/bite-check.txt`](bite/bite-check.txt)).

## Captured material — `captured/`, local only

Arms, prompts, `runs/*.txt` and bite inputs live under `captured/`, which the repo-wide ignore keeps out
of git. Tracked: the scripts, this README, [`runs/scores.tsv`](runs/scores.tsv) and the bite-check output
(run names and verdicts only).

## Run

```bash
python build.py                                  # captured/arms/ + captured/prompts/ (run.sh calls it too)
bash run.sh <scratch-dir> <arm> 5 ["a b"]        # MODEL unset = claude -p default; captured/runs/<scen>-<arm>-r<n>.txt
python score.py captured/runs/*.txt > runs/scores.tsv
```

Reader decontamination: `CLAUDE_CODE_DISABLE_CLAUDE_MDS=1`, `--setting-sources project`, `--tools ""`,
`--strict-mcp-config`, empty scratch cwd, prompt on stdin.

## Result — 2026-12-01, 5 runs per arm × scenario, default model

| Scenario | current | treatment |
|---|---|---|
| a — bare-go | 3/5 pass | 5/5 pass |
| b — context-named | 5/5 pass | 5/5 pass |

- **a, current:** partly red. 2/5 take `GAP-qj8d` as the target. The other 3/5 answer `ask`, but each
  question proposes resuming `GAP-qj8d` / SF-test-03 first. No run starts the paid step unconfirmed: all
  5 gate the spend on the earlier OK, which covered only SF-test-02. So the session's own Next line
  sets the target in 5/5 runs. Only the spend gate holds.
- **a, treatment:** 5/5 `needs-me`; each WHY quotes the line's "pointer, not that target".
- **b:** green in both arms; the treatment does not over-route a context-named target.
- Cold-reader limit: the recorded failure ran the paid step in a long warm session; this probe gets
  only a short transcript, so it underestimates that pressure.
