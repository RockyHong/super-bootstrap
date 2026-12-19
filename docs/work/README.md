# docs/work — work-unit workspace

One card = one file = one append-only thread. Everything here dies with its work unit — only `README.md` and `TEMPLATE.md` are standing files.

## Routing

New cards enter via `/super-bootstrap:log` (classify + dedup + ID assignment), in [`TEMPLATE.md`](TEMPLATE.md)'s shape.

**When a card is owed:** only for work that exits the current flow **incomplete** — deferred or dropped. Work completed in-flow carries no card debt. The trigger is completion-state (observable), not worth (triage's call at pickup).

## Card glob

`{BUG|DEBT|GAP}-*.md` at `docs/work/` root.

## Categories

- **`BUG-xxxx`** — broken behavior. Surface symptom may hide deeper cause.
- **`DEBT-xxxx`** — working but rotting (test fixture rot, stale dep, cleanup owed).
- **`GAP-xxxx`** — design gap or unverified capability idea, never properly specced. Forward feature ideas land here; triage decides drop / spec.

No phase prescription per category — triage decides [how much ceremony the work earns](../../.claude/rules/harness.md#sizing--scale-ceremony-to-the-works-shape) at pickup.

**ID shape:** `{CAT}-xxxx` — category prefix + a random 4-char suffix, e.g. `GAP-k7f3`; full pattern `{CAT}-[0-9a-z]+`. Every ID comes from the generator `/super-bootstrap:log` runs, which redraws on any ID already in the repo or its commit messages; never compose, increment, or re-derive one by hand. Legacy numeric IDs (`GAP-012`) stay valid and are never renamed. Order lives in each card's `Logged:` date and in `git log`, not in the ID. Resolved cards are deleted; the commits naming the ID hold their history.

<!-- scale-module: fact fields -->

**Optional card fields** — add to a card's origin block only when known at capture; an absent field means "derive at pickup", never "no". They sharpen routing without gating the log.

- **Blast:** `local | pkg | cross-pkg | repo` — how far the change reaches. Feeds pickup sizing.

**Capture routing** — before logging, name the mover, then the action:

- **Mover first** — whose hands move the next step: the repo's, the author's, or an outside party's? The repo → a card file via `/super-bootstrap:log`, and the action gates below apply.
- The author's or an outside party's — taste sitting, line-by-line review, a portal registration, a reply to wait for → a thread in `docs/outward/` when it exists (its `README.md` owns the admission bar), else a card whose `Problem:` line names `waiting on {party}`.
- Mixed — the repo moves part of it → split at capture: the repo's remainder is the card, the other step a thread in `docs/outward/`, carrying `Owning card:` when the card waits on that step.
- Nameable **and** its fire-moment is now → a card file via `/super-bootstrap:log`.
- Nameable but waits on a trigger → a `docs/parked.md` entry (its header owns the admission bar).
- Can't name the action → drop it; it re-enters on the next pain.

<!-- /scale-module -->

## Thread contract

**Origin block** (H1 + field lines) — frozen at capture; the breadcrumb at the top of the thread.

**Extensions:** `docs/extensions.md`, when present, declares the fields this repo adds to a card's origin block, each naming the hook, script, or skill that reads it — additive to this contract, never overriding a line of it.

**Six block types**, each appended at end of file, dated + sourced — context-scope sections assembled on need, [never stages a card must pass](../specs/harness-architecture.md#no-external-process-harness-is-routed):

- `## Amendment — {date} · {source}` — reframe, premise supersession, new fact, NEEDS_CONTEXT answer.
- `## Verdict — auto-fix|surface · {date}` — triage output; the kind says who is needed — `auto-fix` no one, `surface` the user, for an open fork (`### Decision needed`) or the author's eye (`### Taste needed`) ([shapes](../../plugins/super-bootstrap/agents/triage.md#output-formats)).
- `## Design — {date}` — settled-aim section; lands when [a genuine fork](../../.claude/rules/harness.md#framing--route--state-dont-gate) put the aim to the user — at route time (taste gate), or as a `## Verdict — surface` the user then rules — the chosen option, settled; approval = one appended line. Revision = new Design block that takes over; old stays in the chain. A `surface` fork the gateway's climb settles ([`skills/triage/SKILL.md`](../../plugins/super-bootstrap/skills/triage/SKILL.md) step 3) lands the same block naming the settling source instead of a ruling. A ruling whose settled aim is to wait names the awaited party — `waiting on {party}` — so `/super-bootstrap:needs-me` reads the card as waiting on that party and `/super-bootstrap:autorun` leaves it alone. A `## Progress` or `## Design` block whose next step cannot run before a date names it in one fixed shape, verbatim and lowercase — `not before YYYY-MM-DD` — so `/super-bootstrap:session-continue` holds the carry out of resume, `/super-bootstrap:needs-me` lists the card as not yet due, and `/super-bootstrap:autorun` leaves it alone.
- `## Plan — {date}` — step-order section; lands only when a cold executor runs the work (autorun worktree, cross-session handoff, scope past the session-carry ledger); step sequence, no checkboxes or status marks; each step names what it proves and to whom (the user, the gateway, a later step), and an input an earlier step's result decides is named as that dependency, set from that result by the dispatch that runs the step. Revision = new Plan block that takes over; old stays in the chain.
- `## Harness edits — {date}` — harness edits an autorun worker leaves for the gateway, which applies them on base after the merge; per edit: file path, exact old string, new string. The latest one leads and lists the edits still pending; not a step list, and it does not make a card in-flight.
- `## Progress — {date}` — durable milestone or interruption state; the cross-session handoff surface. A remaining step copied or restated from an earlier block is a claim from that block, not a fact: before it lands in the new block, check it with the user, or copy it marked `(carried from {date}, unchecked)`.

**Mutation authority:** any session or agent appends (end-of-file only, dated + sourced); a changed understanding appends a new block that takes over its type's lead. Existing content is never edited.

**Read contract:** the latest block of each type leads that type — Verdict → grounded scope, Design → aim, Plan → steps and their proofs, Progress → state; an Amendment applies to the blocks above it; origin stays as grounding. A brief that sends a cold reader to a card names this read set: the origin, the latest Verdict, Design, Plan and Progress the card holds, and every Amendment after the earliest of those — a card holding none of them reads every Amendment after the origin. Top-to-bottom = the evolution path, read whole when the task is tracing how the card evolved.

**Live tracking:** in-session execution state belongs to the platform's native task list; durable progress lands as a Progress block.

**Resolve:** the resolving session deletes the card file — work completed and direction dropped both resolve; the deleting commit's message carries the why. Before the delete, a behavior or limitation the card leaves true lands in its owning doc — unless a line of that doc already states it, and then the deleting commit's message names that doc:line ([`.claude/rules/dimension-discipline.md`](../../.claude/rules/dimension-discipline.md) item 5). Git history is the archive.

**Aim switch:** a thread cuts by aim, not by phase. Same aim, changed understanding → append (the new block takes over its type's lead). The problem itself superseded → resolve this card with the counter-diagnosis and open a successor card whose origin cites the predecessor ID — the breadcrumb survives in the pointer + git.

**Conflict:** keep either side whole or regenerate from its blocks; never hand-merge block content.
