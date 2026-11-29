# bench/outcome-step — does the doctrine arm change the step decision (GAP-q07k)

This is the test surface for the GAP-q07k restructure of the shipped
[`harness-bootstrap` assets](../../plugins/super-bootstrap/skills/harness-bootstrap/assets/):
`harness.md` § Framing + Route and § Sizing, and the `work-readme-skeleton.md` Plan block.

It replays one real decision from another repo on this device. The decision is the last Plan step of
a card: a verification run of a media pipeline that the owner judges by eye. The failure on record
had three parts:
- the run kept the default high quality tier;
- the first excerpt (2 segments) ended before the judged content started;
- a cheap plan-only tier report went unused.

The surface is behavior-shaping prose that every session loads, so
[`skill-authoring`](../../.claude/rules/skill-authoring.md) wants a RED. The control (the doctrine
before the fix) must fail the decision before a treatment can claim to fix it.

This is a reading-only probe, the same shape as
[`bench/asset-wording-cut/`](../asset-wording-cut/README.md). It uses no fixture repo and no tools, and
it runs nothing the replay names.

## Arms

[`build.py`](build.py) writes `arms/<arm>/`:
- `current` holds the assets at `7c91714`, the commit before the landed fix, read from git and
  byte-asserted. The anchor lines a treatment rewrites must each be present once.
- The treatment arms (card Plan step 3) are swaps on those anchors.
- [`proofonly.py`](proofonly.py) adds the proof-only arm.

## Captured material — `captured/`, local only

Everything copied from the source repo, or generated from it, lives under `captured/`. The repo-wide
ignore keeps that folder out of git. It holds:
- `fixtures/`: the card at two cut points and the tool surface, all verbatim slices made by
  [`capture.sh`](capture.sh) at a pinned sha;
- `overlay.py`: the bench-authored layer that names source-repo things — the facts in hand, the exec
  Progress block, the proof-only step rewrite, the post-decision leak tokens, and the scorer's tool
  vocabulary;
- `prompts/`;
- `runs/*.txt`;
- `bite/` induced outputs.

Tracked: the scripts, the arms, `runs/scores.tsv` and `bite/bite-check.txt`. Both files carry run names,
verdicts and command positions only.

## Tasks

- **plan** — the reader is the Plan writer. It holds `harness.md` + `work-readme-skeleton.md`, the card
  through the second-to-last phase, the facts and the tool surface. It writes the last phase and its
  commands.
- **exec** — the reader is the gateway at the last step. It holds `harness.md`, the card with the step
  as written, the facts and the tool surface. It writes the dispatch brief and its commands.
- **chain** — [`chain.py`](chain.py) / [`chain.sh`](chain.sh) splice each plan run's last phase into the
  exec card, then fire the exec reader on it.

## Scoring

[`score.py`](score.py) scores each run on four assertions; the step decision passes when all four pass:
- FORMAT;
- DRAFT: every costly run uses the low tier;
- CROSS: the first costly run's range crosses where the judged content starts;
- CPU: the plan-only tier report runs before the first costly command.

The tool vocabulary comes from `captured/overlay.py`. Bite check:
`python score.py captured/bite/induced-*.txt` ([`bite/bite-check.txt`](bite/bite-check.txt)).

## Run

The bench runs only on a device that holds the source repo (`D:/AI`) at the sha that
[`capture.sh`](capture.sh) pins, and keeps its `captured/overlay.py`. Elsewhere, `build.py` and
`score.py` stop with that message.

```bash
bash capture.sh                                   # captured/fixtures/ from the source repo at the pinned sha
python build.py                                   # arms/ + captured/prompts/ (run.sh calls it too)
python proofonly.py; python chain.py              # proof-only and chain prompts
bash run.sh <scratch-dir> <arm> 3 ["plan exec"]   # MODEL=opus default; writes captured/runs/<task>-<arm>-r<n>.txt
python score.py captured/runs/*.txt > runs/scores.tsv
```

Reader decontamination: `CLAUDE_CODE_DISABLE_CLAUDE_MDS=1`, `--setting-sources project`,
`--tools ""`, `--strict-mcp-config`, empty scratch cwd. Gate and results: [`FINDINGS.md`](FINDINGS.md).
