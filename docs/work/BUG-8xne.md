# BUG-8xne — needs-me reads only the current checkout's cards, so open work on unmerged branches reports stale

**Logged:** 2026-12-01 · **Source:** note from `rockyhong__projectnorthstar` (handoff, 2026-11-30), read via `/read-notes`
**Problem:** `/super-bootstrap:needs-me` (and any "what work is open" read) scans only the current checkout's `docs/work/`. In ProjectNorthStar the open cards are spread across unmerged `proto/*` branches and worktrees — `GAP-j18k`'s pass verdict lives only on `proto/feast-field` (worktree `D:/Git/Games/ProjectNorthStar.wt-feast-field`), `GAP-xqz4` only on `proto/sort-fusion` (worktree `D:/Git/Games/ProjectNorthStar.wt-sort-fusion`). A 2026-12-01 session on `proto/life-board` answered "which directions are not done yet" from its own branch and reported an already-passed prototype as not done (scope per the sender's note, unconfirmed).
**Area:** `plugins/super-bootstrap/skills/needs-me/`; possibly `session-continue` and any other open-work reader
**Prior:** sender's proposed shape — enumerate `git worktree list` plus unmerged local branches, read each card via `git show <branch>:docs/work/<card>`, take the branch whose thread is newest per card, and tag each card with the branch it sits on.

## Verdict — surface · 2026-12-01

### Findings

- premise age: clean — `git log --since=2026-11-30 -- plugins/super-bootstrap/skills/needs-me/ plugins/super-bootstrap/skills/session-continue/` returns no commits.
- root cause (verified against code): `plugins/super-bootstrap/skills/needs-me/SKILL.md:17` scans `docs/work/{BUG,DEBT,GAP}-*.md` in the working tree only, and `:46` binds it to "Read-only. Never edits, never runs git." So a card's state on any other branch or worktree is invisible by contract, not by slip. The same working-tree-only read sits in `session-continue/SKILL.md:34` (a carry's card ID resolves against the local `docs/work/` only, so a card resolved on another branch reads live, and one that lives only on another branch reads "gone") and `session-close/SKILL.md:62` (the finished-card sweep). `autorun/SKILL.md:25` is the one reader that already looks past the checkout — it skips a card "already on an unmerged branch (`git branch --no-merged {base}`)" — and `merge/SKILL.md:52` reads `git worktree list --porcelain`; both are in-plugin precedent for read-only git in an open-work read.
- scope reach: needs-me § Scan + § Rules; session-continue § Gather; session-close § Finished cards; possibly the doctrine `harness-bootstrap/assets/harness.md` (+ its placed copy `.claude/rules/harness.md`) if ad-hoc "what is open" answers get a line. No served or imported file in the set — all plugin-source.
- card correction: the incident is an ad-hoc question ("which directions are not done yet") answered on `proto/life-board`; the card's own Source marks it "scope per the sender's note, unconfirmed" whether `needs-me` ran at all. A skill-only fix leaves the ad-hoc read uncovered.
- aim: no open duplicate (`docs/work/` holds BUG-45fb, GAP-gxpt — neither overlaps). `docs/decisions.md:56` closes "serve a card home outside `docs/work/`" — a different axis (card location, not branch); this card keeps `docs/work/` as the home and does not re-walk it.
- attempted: static read of every open-work reader under `plugins/super-bootstrap/skills/`; stopped at the design fork below — the "newest thread wins" merge rule and lifting needs-me's "never runs git" rule are product calls, not settled by any spec or decisions row.

### Decision needed

- How should open-work readers see card state that lives on unmerged local branches / worktrees?
- options:
  - A — **Flag only.** needs-me (and session-continue, session-close) runs `git worktree list --porcelain` + `git branch --no-merged {base}` and, per branch, `git diff --name-status {base}...{branch} -- docs/work/`; each card touched there gets an `@{branch}` tag (added / changed / deleted there), plus a line for branch-only cards. No card body is read from another branch; the user knows where to look. Smallest change to the read-only contract.
  - B — **Read and tag (no auto-merge).** A, plus each branch-touched card is read via `git show {branch}:docs/work/{ID}.md` at the cold-reader read set, so the lens and the "look done" line see a passed Verdict that sits only on a branch; divergent threads are shown side by side with their branch tags, never merged into one.
  - C — **Sender's Prior.** B, but pick one thread per card by "newest" and drop the rest. Needs a defined "newest" (commit date vs latest block date) and a rule for a card deleted (resolved) on one branch and open on another — a deleted card has no thread to compare.
  - D — **Doctrine line only.** No skill change; the workflow doctrine says an open-work answer in a repo with unmerged branches names that it reads only the current checkout. Covers the ad-hoc case, not the stale report.
- recommendation: B, plus D's one line. B removes the false "not done" while keeping divergence visible; C's "newest wins" hides a resolved-on-one-branch card and needs rules no spec holds. D alone covers the ad-hoc read the incident actually was. Precedent for the git reads: `autorun/SKILL.md:25`, `merge/SKILL.md:52`.
- settles by: preference (product behavior of the open-work view — the user). After the pick, build is `phased build`: behavior-shaping skill prose → RED micro-test per `.claude/rules/skill-authoring.md`, on a fixture repo with a card whose pass Verdict lives only on an unmerged branch (expected: today's needs-me reports it open; fixed needs-me tags it with the branch). Test strategy then = e2e (fixture walk), no human eyeball.

## Design — 2026-12-01

Option **B + D's one line**, settled by the gateway's climb against the aligned aim, not a user ruling. Settling source: the aim is that an open-work read shows card state that sits only on an unmerged branch or worktree, not a stale or missing state. A only tags a card and leaves a branch-only pass Verdict unread, so the lens and the "look done" line stay wrong — it misses the aim. C needs a "newest" rule and a deleted-on-one-branch rule that no spec holds, and it hides divergence. B meets the aim. The card's Problem line names "any 'what work is open' read" and the Verdict's card correction shows the incident was an ad-hoc question, so D's doctrine line is in the aim too. No `docs/decisions.md` row closes either. The doctrine line lands in the same `assets/harness.md` pass as `BUG-45fb` if that card's verdict also edits the doctrine.

## Progress — 2026-12-01

The D line did not ride `BUG-45fb`'s doctrine pass: it is behavior-shaping and its RED needs this card's own fixture (a card whose pass Verdict sits only on an unmerged branch). Next: build B (needs-me, session-continue, session-close) and D together, RED first on that fixture.

## Amendment — 2026-12-01 · user ruling in session

The build needs no RED first: `.claude/rules/skill-authoring.md` now asks a RED only when a wording's effect is in doubt, and the Design here is settled. The D line waits on `GAP-y0hn` — a new ambient doctrine line is the growth that card stops; an open-work answer's branch coverage belongs in the readers' skill bodies (option B), which load at that moment.
