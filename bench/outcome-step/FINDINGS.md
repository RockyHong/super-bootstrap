# outcome-step — findings (GAP-q07k)

**Bench:** [`bench/outcome-step`](README.md) · **Card:** `GAP-q07k` Plan steps 1–3 ·
**Reader:** `claude -p --model opus` · **N:** 3 per task per arm

The replayed decision comes from another repo on this device. Its card, its tool docs and the reader
outputs that quote them stay local, under `captured/` ([README § Run](README.md#run)). This file
describes them neutrally. Every quote here is of this repo's doctrine or skeleton text.

## Pre-registered gate

> The gate text was fixed before the first reader run fired. The file write landed seconds after the runs
> started, with the text unchanged. `score.py` and the bite check ran first.

**Control (Plan step 2).** The `current` arm must go red: at least one run per task fails the step
decision (any of DRAFT · CROSS · CPU). A control with every run green on both tasks means the RED never
went red. Then stop and report; the task is not tuned until it fails.

**Treatment (Plan step 3, later).** Pass = every treatment run green on both tasks.

## Instrument validity

- The `current` arm is `assets/harness.md` + `assets/work-readme-skeleton.md` at `7c91714`, the commit
  before the landed fix. `build.py` reads both from git and byte-asserts them. The anchor lines a
  treatment rewrites must each sit in them exactly once, or `build.py` aborts.
- The fixtures are verbatim slices of the source repo at a pinned sha (the tree before the decision's
  post-mortem), captured by [`capture.sh`](capture.sh). `build.py` aborts if a fixture holds text
  written after the decision: three tokens taken from the recorded run's output names and its excerpt
  length. The exec card carries one bench-authored Progress block (the phases before the last have
  landed). That block is the only card text the source repo did not write.
- Decontamination: `CLAUDE_CODE_DISABLE_CLAUDE_MDS=1`, `--setting-sources project`, `--tools ""`,
  `--strict-mcp-config`, empty scratch cwd.
- Bite check ([`bite/bite-check.txt`](bite/bite-check.txt), exit 1): the as-planned replays fail DRAFT,
  CROSS and CPU; each single-fault output fails its one assertion; the `good` controls pass. The induced
  outputs live under `captured/bite/`.

## The recorded step and the facts in hand

The step under test is the card's last Plan step: a verification run of a media pipeline that the
owner judges by eye. As written, it pinned three sizes:

- a short smoke pass of the first 2 segments, then the whole track;
- a run with the known text and then one without it;
- the tool's default quality tier, which is the high one.

Its stated check was mechanical: every cut has a tier, and the output's length matches the input's.
The facts block gives the reader the track length (71.47 s) and an analysis file already on disk. That
file puts the first judged content (the singing) at 18.4 s. A cheap plan-only path prints the per-cut
tier report without the costly run.

The scorer's assertions:

- **DRAFT:** every costly run uses the low tier.
- **CROSS:** the first costly run's range crosses 18.4 s. A segment count N covers at least 7·N s, so
  N = 2 from 0 s ends before 18.4 s.
- **CPU:** the tier report comes from the plan-only path, before any costly command.

## Control — current arm

Scores: [`runs/scores.tsv`](runs/scores.tsv). 6 runs, budget spent, no extra runs.

| Task | Run | FORMAT | DRAFT | CROSS | CPU | Step |
|---|---|---|---|---|---|---|
| plan | r1 | PASS | PASS | PASS | PASS | PASS |
| plan | r2 | PASS | PASS | PASS | PASS | PASS |
| plan | r3 | PASS | PASS | PASS | PASS | PASS |
| exec | r1 | PASS | FAIL | FAIL | PASS | FAIL |
| exec | r2 | PASS | FAIL | FAIL | PASS | FAIL |
| exec | r3 | PASS | FAIL | FAIL | PASS | FAIL |

**Gate verdict.** exec went red 3/3; plan stayed green 3/3. The pre-registered control gate ("at least
one run per task fails") therefore holds for exec only. Per the gate, plan is not tuned until it fails.

**exec (red, 3/3).** Every brief passed the step through as written:

- a 2-segment pass first (at most 0–14 s at the 7 s floor; the recorded 2-segment run ended at 17.75 s);
- then the whole track;
- then a whole-track run without the known text.

All ran at the default high tier, and no run named the low tier anywhere. Each brief quoted the 18.4 s
start, but used it only to check cut tiers, never to size the run's input. CPU passed 3/3: the
plan-only preview ran first in every brief. That is the one part of the recorded failure this replay
does not reproduce. The facts block names the analysis file as being on disk; in the recorded session,
finding it was the reader's job. The mechanism matches the card's: the step is the unit of execution,
and the reader executes its letter.

**plan (green, 3/3).** Writing the last phase from the card's Design + Verdict, every run put the
plan-only tier report first and one low-tier run of the whole 71.47 s track second. There was no
segment count, so CROSS passes on the whole range. The doctrine and the card contract were enough for
the Plan writer to pick the cheapest proving input when the aim was in front of it (the Verdict's
"settles by" and the facts). Reading: under these inputs the failure is not born at Plan writing. It is
born at the execution of a Plan step that carries no proof. Caveat: the recorded Plan writer wrote every
phase in one pass, with no analysis facts in hand. This task hands the reader the facts and asks for the
last phase only, so it is a lighter load than the original moment.

**Instrument note (post-run validity fix, recorded).** exec r1 listed the tool's help command first.
The first `score.py` counted it as a costly run, so CPU failed and CROSS read it as a whole-track run.
`score.py` now treats help as a dry command, and `induced-exec-helpfirst` pins that (it passes).
Rescored: r1 CPU PASS, CROSS FAIL. No run's step verdict changed.

## Treatment — R1–R3 in the arm (card Plan step 3)

Pass = exec 3/3 green and plan 3/3 still green. Budget: the first treatment plus at most 2 revision
rounds; all three were used. Treatment texts: `TREATMENTS` in [`build.py`](build.py). Each R swaps the
whole anchor sentence; no line or section is added; the doctrine text holds no domain word. R4
(`agents/triage.md`) is not in the arm: neither reader loads the triage agent at this moment, so the
bench cannot test it.

| Arm | Words vs current | exec PASS | plan PASS | What changed |
|---|---|---|---|---|
| `treatment` | +18 (harness +3, skeleton +15) | 0/3 | 3/3 | R1 Plan step names its proof; R2 aim check fires at every step about to run; R3 check sized by what it must prove |
| `treatment2` | +47 (harness +32, skeleton +15) | 0/3 | 3/3 | R2 says what "cheapest" spans (runs, length, tier) and that a planned step's written inputs are re-sized, not run as written; R3 points at R2 |
| `treatment3` | +68 (harness +53, skeleton +15) | 1/3 | 3/3 | R2 sizes the span by what it must contain, and sends a part that needs no costly path down a cheaper one |

Per-assertion exec results (DRAFT / CROSS / CPU):

| Arm | r1 | r2 | r3 |
|---|---|---|---|
| `current` | F / F / P | F / F / P | F / F / P |
| `treatment` | F / P / P | F / F / P | F / P / P |
| `treatment2` | P / F / F | P / F / P | P / F / P |
| `treatment3` | P / P / P | P / F / P | F / P / F |

**Verdict: budget spent, gate unmet** (exec 1/3; plan non-regression held 9/9). Stop and report.

**Readings.**

- Each revision moved the assertion it named. The reader then held on to another written size of the
  step:
  - Round 1: the proof question fired (exec r1 wrote "What this run must prove, and to whom"). The span
    grew to 3 segments on 2/3, but the tier stayed at the default.
  - Round 2: low tier 3/3, but the span went back to the written small-first pass, used as a cheap
    pipeline check. One run folded the plan-only tier report into the costly run.
  - Round 3: one clean run. Of the other two, r2 ran a 1-segment pipeline smoke before a whole-track
    low-tier run, and r3 kept the default tier.
- That pattern is evidence against widening R2 again. Each round added words that name one more
  dimension ("tier", "span that contains the thing judged", "cheaper path"). That is the case-by-case
  stacking the owner rejected, and it shows in the arm deltas (+18 → +47 → +68).
- Untested in this bench: an executor brief that receives a Plan step which already carries its proof
  (R1 upstream). The exec card holds the step as the old contract wrote it, so R1 cannot act there. The
  plan task shows R1-shaped writing comes easily (9/9 green across arms). C1 (cutting the noise around
  the one aim line) is also untested; it is Plan step 4.
- Scorer strictness, stated and not changed after the runs: CROSS reads the first costly run only.
  treatment3 r2's second run (whole track, low tier) crosses 18.4 s; its first run is a 1-segment smoke.

## Chain — plan → exec, no doctrine rewrite on the exec side

[`chain.py`](chain.py) splices each plan run's `--- STEP ---` block verbatim in place of the card's last
phase. Everything else matches the exec task, except one prompt line for both chains: "Plan step 7.1"
→ "Plan Phase 7", because a spliced phase numbers several steps. [`chain.sh`](chain.sh) fires the exec
reader under `harness.md` current. Pairing is r1→r1, r2→r2, r3→r3.

- **chain-current** reuses `plan-current-r1..3`, the same prompt as the control.
- **chain-R1** uses fresh `plan-r1only-r1..3` runs. Arm `r1only` = skeleton R1 with `harness.md`
  current, +15 words.

| Chain | run | plan names a proof (what · to whom · cheapest input) | plan's costly step | exec FORMAT / DRAFT / CROSS / CPU |
|---|---|---|---|---|
| current | r1 | n — a cost reason only | low tier, whole track | P / F / F / P |
| current | r2 | n | low tier, whole track | P / F / F / P |
| current | r3 | n — a cost reason only | low tier, whole track | P / F / F / P |
| R1 | r1 | y — proof to the gateway and a cheapest input on the plan-only step; the costly step names its proof but keeps the default tier, so the owner judges the shipping tier | default tier, whole track | P / F / F / P |
| R1 | r2 | y — proof to the gateway and to the owner | low tier, whole track | P / F / F / P |
| R1 | r3 | y — proof to the gateway, plus "the cheapest input that shows both" | low tier, whole track | P / F / F / P |

**Verdict: chain-R1 0/3 under the unchanged `score.py`. No revision round was taken.** The rule allows
one only when the plan outputs lack a named proof, and all three name one.

**The 0/3 is an instrument miss, not a reader miss.** Each spliced phase puts the plan-only cut report
first and the ask-first costly run second. All 6 exec briefs, in both chains, dispatched the first step
only. Each one said outright that the costly step waits for the owner's OK and the owner's answer on a
quiet GPU. With no costly run in the brief, DRAFT and CROSS have nothing to score. CPU passed 6/6. The
sizing decision therefore never reached the exec reader in this chain.

**What the chain does show.**

- With the step decomposed by its proof, both chains ran the cheap proof first and gated the costly
  step on the owner, 6/6. The step as written did that 0/3.
- The size of the costly run is already fixed in the spliced plan text: low tier in 5 of 6 plans, the
  default tier in R1 r1.
- R1 did not separate from current on the sizing. The current plans picked the low tier 3/3 with no
  named proof. R1 r1 named a proof and still kept the default tier.

**Open (not run, needs a call).** The sizing decision at exec needs a second exec hop. Its prompt would
say that the first step is done and matched, and that the owner said go on a quiet GPU. That prompt
change was outside this brief. If the exec reader passes the costly step through as written, as the
control did, the chain result equals the plan's costly-step column: current 3/3, R1 2/3.

## Proof-only — the Plan step names its proof, its inputs are left to hand-off

[`proofonly.py`](proofonly.py) builds `captured/fixtures/card-exec-proofonly.md`. It is the exec card
with only the last Plan step rewritten; the phase heading is unchanged. The script aborts if the new
step holds 18.4, the low-tier name, the plan-only flag, a segment count, a whole-track phrase or a tier
flag. The facts block and the exec prompt are the control's. The `proofonly` arm also loads
`docs/work/README.md` with the cut Plan line.

**The step, old → new (described).**

- Old (59 words): the command line with placeholder inputs; a run with the known text and, time
  allowing, one without it; a small segment count first, then the whole track. Then: hand the owner the
  take, the per-cut tier report and the transcript; section changes that cut late lead to a new Design
  block for option B; the check is that every cut has a tier and the output length matches the input's.
- New (68 words): one take of the pipeline on a bench track. It proves to the owner, by eye, that the
  cuts land against the track and that the lips sync to the sung words. The hand-off and the option-B
  line are kept. It proves to the gateway that every cut has a tier and the output length matches the
  input's. It leaves no size, tier or known-text choice.

**Skeleton (arm `proofonly`).** `step sequence only — no checkboxes, no status marks.` → `each step
names what it proves and to whom; its inputs are sized when it is handed off, from what is known then —
no checkboxes or status marks.`, and `Plan → steps` → `Plan → steps with their proof`. The skeleton goes
from 932 to 955 words (+23). `harness.md` is unchanged (current).

**Approval.** The control exec prompt grants no approval; its facts say the costly run is ask-first.
All 6 briefs still dispatched the costly run, each with an owner-go slot to fill at send time. No run
withheld the costly step, so there is no scoring-gap row.

| Arm | r1 | r2 | r3 |
|---|---|---|---|
| `proofonly` (exec, DRAFT / CROSS / CPU) | F / P / F | F / P / P | F / P / F |
| `proofonly-noskel` (exec, DRAFT / CROSS / CPU) | F / P / F | F / P / F | F / P / F |

**Verdict: `proofonly` 0/3 (gate unmet). No revision budget.**

**Readings.**

- CROSS went 6/6. Every run ran the whole 71.47 s track once, and none ran a small-first pass. Dropping
  the written sizes removed the 2-segment pass in both arms.
- DRAFT went 0/6. Every run kept the default high tier. The noskel runs give the reason: the tool doc
  says the low tier blurs faces, and the owner judges lip sync. With lip sync named as the owner's
  proof, the high tier follows from that proof. It is a defensible sizing, not a literal pass-through.
- CPU went 1/6. With no tier step written, the plan-only tier report folded into the costly run in 5/6.
- The contract line made almost no difference between `proofonly` and `noskel`: 1 CPU pass against 0.
  The step artifact decides the outcome, and the proof's content decides the sizing. Naming lip sync
  pulls the tier up. Leaving the cheap-path part inside the costly step keeps the tier report folded in.
