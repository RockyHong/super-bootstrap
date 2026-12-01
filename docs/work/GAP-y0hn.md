# GAP-y0hn — The shipped doctrine loads every section in every session; most fire at one moment only

**Logged:** 2026-12-01 · **Source:** user ruling in session, verbatim: 「我要解决方法，不要再观测了」 — after a session traced harness degradation to ambient growth (device `CLAUDE.md` 1,069 → 2,056 words in two months; this doctrine 2,634 words)
**Problem:** `harness-bootstrap/assets/harness.md` is placed frontmatter-less, so all 2,634 words load into every session of every consumer. Anthropic's memory guide: "Longer files consume more context and reduce adherence"; "If an entry is a multi-step procedure or only matters for one part of the codebase, move it to a skill or a path-scoped rule" (code.claude.com/docs/en/memory). Sections by firing moment: § Doc Sync (744 words) fires at commit, and the commit skill body plus the `dimension-discipline` rule already hold most of it; § Dispatch (606) fires at a subagent dispatch; § Sizing (196) and § Cluster routing (210) fire at pickup. The user's ruling: keep every rule's content, move it to the layer that loads at its moment; no bench, no rollback.
**Area:** `plugins/super-bootstrap/skills/harness-bootstrap/assets/harness.md` (+ placed `.claude/rules/harness.md`), `plugins/super-bootstrap/skills/commit/SKILL.md`, `.claude/rules/dimension-discipline.md`, root `CLAUDE.md` § This repo's additions (its "takes over" lines cite doctrine lines by name), `harness-bootstrap` migration for consumers whose `CLAUDE.md` cites a doctrine line that moves
**Prior:** re-home, do not delete: § Doc Sync shrinks to the retrieval guarantee + a pointer to the commit door; § Dispatch's per-moment rules move to the surface that loads at a dispatch; the 2026-12-01 start-command sentence folds into the entry sentence it follows. Then a word cap on the placed doctrine, checked mechanically, so a later add needs a move or a cut. Risk to settle first: consumer `CLAUDE.md` additions that name a doctrine line ("takes over the doctrine's … line").

## Progress — 2026-12-01

Inventory of the 11 repos on this device that carry the placed doctrine: consumer `CLAUDE.md` additions key on the section headings (all eight cited by one repo), and name these lines — cluster rows 6 and 7, "Rename preference order", "Banned-terms list + pre-flight checklist", "Conventional commits", "No PR self-review", the "Dimension routing (state XOR history" label, and this repo's two § Doc Sync write-boundary route lines. Those stay in place and keep their wording.

Bound on the re-home, from `docs/decisions.md`: three earlier trims of this file are closed forks with measurements — the Dimension-routing bullet (a path-scoped rule fires on a `docs/**` read, which can come after the write it governs; the trimmed reader failed 3/3), the writer-run-mode tail, and the injector-stall exception. A line moves off the ambient layer only when its carrier loads before the governed action. `PARK-3bpp` holds the rest of § Dispatch and § Sizing behind an ablation bench the user has not approved.

Done in this pass: § Doc Sync no longer restates the commit door's three internal layers or its skip list — the skill body runs them when the door is invoked, so no fire moment moves. 2,634 → 2,470 words. Next: nothing further without a carrier that loads earlier or the `PARK-3bpp` spend; the device-layer `CLAUDE.md` is where the growth sits (hand-over to `claude-config-manager`, drafted 2026-12-01).

## Amendment — 2026-12-01 · BUG-8xne resolve

`BUG-8xne` resolved with the skill-body fix alone (needs-me, session-continue, session-close read unmerged branches). Its doctrine line for an ad-hoc "what work is open" answer was not added: a session that answers from the checkout without invoking a reader skill still sees only that checkout. Any carrier for it is this card's question.

## Progress — 2026-12-01

User ruling at session close, verbatim: 「我要把所有卡片都解完再发 release。我就是 only user。…下个 session 直接把剩下的卡片都做完，只有 rename 的那一个不要做。」
Done: § Doc Sync cut (2,634 → 2,464 words), consumer citation inventory, closed-fork bounds (Progress above).
Next: finish this card before the release. "Only user" changes one bound: all 11 consumer repos are the user's own, so a cited doctrine line may move when the same pass names the consumer `CLAUDE.md` lines to fix. The other bound stands until re-ruled: the three closed forks measured a trim that broke behavior, and `PARK-3bpp` wants a bench for § Dispatch / § Sizing. First step next session: state which remaining lines can leave the ambient layer with a carrier that loads before the governed action, and take the rest to the user as one ruling (cut in place / keep / approve the bench).
Watch-out: the user rejected bench-per-edit and add-a-layer fixes this session; prefer deletion of text an existing hook or skill body already enforces.

## Progress — 2026-12-01 · second pass

Done: four cuts whose carrier loads before the governed action, 2,464 → 2,317 words — § Doc Sync "Stale candidates" (the commit skill §4 holds it), § Dispatch "Doc-sync" bullet (commit skill §4 warm / cold lanes), the "Subagent commits" sentence the Build bullet already states (the `commit-channel` hook denies the act), and "Card resolution" cut to its trigger line (body: `dimension-discipline` item 5, loaded when the card is read). Cold audit: five findings, all applied or made moot by the restore below.
Tried and restored: the § Doc Sync Write boundary block. `bench/doc-sync-harness-cochange` is the surface that measured it, and its (a1) is red on every doctrine text (`BUG-1q5y`), so no reading supports the cut.
Kept after the closure check: the "Doc surface" definition (`docs/terminology.md` names this section as its home) and the § Context Hygiene ledger sentence (`docs/test-queue.md` checks for it).
Left for the user's ruling: § Dispatch (about 485 words), § Sizing (196) and § Cluster routing fire at a dispatch or at pickup, and no carrier loads earlier. Session's pick: keep them; close this card on that; `PARK-3bpp` stays the route for a bench.
