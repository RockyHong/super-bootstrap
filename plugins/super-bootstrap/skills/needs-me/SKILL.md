---
name: needs-me
description: "Session opener for the work that needs you. Scans what is open — every card thread at the cold-reader read set, the test queue, outward threads, parked items when present — cuts it into three or four lenses that exist in this repo right now and asks which one (a free slot takes any focus in prose), then recommends up to five items in that lens with why they need you. A prose argument is the focus and skips the question. Items that need no one are counted, not listed — they belong to /super-bootstrap:autorun. Read-only."
tags: [needs-me, pickup, attention, session-opener]
---

# needs-me — what deserves your attention now

A recommender, not a board. The full list is the card folder itself; this door answers one question — *what is worth my sitting down for* — and hands the pick straight into pickup.

## Scan

`docs/work/` absent → "No runway installed. Run `/super-bootstrap:setup`." and stop.

Otherwise read, inline:

- each open card (`docs/work/{BUG,DEBT,GAP}-*.md`) at the cold-reader read set (`docs/work/README.md` § Thread contract) — the same read autorun's § Pick runs — the wall's evidence sits in block bodies (a `waiting on {party}` in a Design, a `not before YYYY-MM-DD` later than today in the latest Progress or Design — the card is not yet due, named with its date, never a recommendation —, an approval line, a surface Verdict's `###` sub-heading), never in a heading alone;
- each card an unmerged local branch touches — a worktree's branch included. `git branch --no-merged HEAD --format='%(refname:short)'` lists the branches; none → skip this read, the checkout's cards are the whole set. Per branch, `git diff --name-status HEAD...{branch} -- docs/work/` names the cards it added (`A`), changed (`M`) or deleted (`D`): read each added or changed card via `git show {branch}:docs/work/{ID}.md` at the same read set and tag it `@{branch}`; a deleted card is resolved on that branch — say so. A card whose thread differs across the checkout and branches shows once per thread, side by side with its tags, never merged into one;
- `docs/test-queue.md` § Pending entries, `docs/outward/OUT-*.md` origin + latest block, `docs/parked.md` entries — each only when the file exists;
- with `docs/parked.md` present, `bash "${CLAUDE_PLUGIN_ROOT}/skills/needs-me/assets/parked-expiry.sh"` from the repo root — each `ID<TAB>date` line names an entry on or past its exit date: it needs you — kill it (delete the entry and record it in `## Sweep log`) or extend it (a new `**Expires:**` date, then ` — ` and a one-line reason) — named with that date; each stderr line names an entry with no valid date, which needs you to set one;
- `docs/overview.md` Problem / User — the product anchor the ranking leans on.

Root `SESSION-STATE/` holds carry files → print `{N} carries ({M} stale) → /super-bootstrap:session-continue` before the lens question, `({M} stale)` dropped when none. A carry is stale when its load-bearing pointer is gone — the card ID or doc path its **Read first** slot names no longer resolves (a deleted card = resolved), the **stale** row of `/super-bootstrap:session-continue` § 2's sort, alone. Read only that slot per carry and resolve a card ID against the `docs/work/` listing and branch cards this scan already holds and a doc path by an existence check; the rest of each carry stays unread. The pointer line prints whether or not the lens question runs.

Sort every item by the test in `${CLAUDE_PLUGIN_ROOT}/shared/user-wall.md`: **needs you** or **runs without you**. Only the first set goes further.

## Lenses — cut live, never fixed

Partition the needs-you set into three or four lenses that exist in *this* repo today, one concern each, named by what the user would sit down to do. Illustrations only — never a menu to copy: *decisions that unblock parked autorun work* · *product-anchor / taste items worth a long session* · *verify on device* · *outward — your move*. Each option carries a count and one line. Ask once with `AskUserQuestion`; its built-in Other slot takes a focus in prose. Empty needs-you set → skip the question and print `Nothing needs you right now.`, then § Recommend's two count lines (the `{M}` line only when any).

A prose argument (`/super-bootstrap:needs-me 只看 product`, `不碰 business`) is the focus — apply it, skip the question.

## Recommend

Rank the candidates in the chosen lens on what § Scan read. Print at most five lines, leverage first (what its resolution unblocks, then how close it sits to the product anchor):

```
{ID}  {title}  — {why you, ≤ 8 words}
…
{N} items run without you → /super-bootstrap:autorun
{M} look done or premise-dead: {IDs} → offered for resolve at /super-bootstrap:session-close        (omit when none)
```

Reply with an ID and the session is in pickup — framing line + route per the harness doctrine (`.claude/rules/harness.md`; `CLAUDE.md` in a repo not yet split), no re-scan. An expired `PARK` ID in the reply is a pickup too, past this skill's read-only scan: the session asks kill or extend, writes that pick to `docs/parked.md`, and is done when the entry is gone or carries the new date.

## Rules

- **Read-only.** Never edits, never commits; git and `parked-expiry.sh` run only for § Scan's reads.
- **Needs-you only.** An item that runs without the user is the count line, never a row — `/super-bootstrap:autorun` owns it.
- **No board, no footer, no sub-verbs.** Zero rows in the lens → say so and name the next-fullest lens in one line.
