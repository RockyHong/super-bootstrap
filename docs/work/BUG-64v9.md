# BUG-64v9 — Seeded CLAUDE.md § Rules lead says every rule is path-scoped, but the placed doctrine loads eagerly

**Logged:** 2026-11-29 · **Source:** device note from `magnetized-remake` (handoff, 2026-11-29T06:12:25Z), a legacy → split migration + 5.10.2 → 7.4.0 re-sync of a consumer Godot repo
**Problem:** `assets/claude-md-skeleton.md` § Rules opens "`.claude/rules/*.md` files attach to file reads via `paths:` frontmatter — full-body rule fires at the decision moment, zero ambient cost when irrelevant", but `assets/harness.md` ships with no frontmatter, so the placed `.claude/rules/harness.md` loads in every session — the rules-index skeleton itself says "A rule with no frontmatter at all takes the same eager lane". A cold harness audit in the consumer flagged it. CLAUDE.md is seed-once and project-owned, so already-seeded consumers keep the old wording unless a sync lane reaches it. (scope per the magnetized-remake note, unconfirmed)
**Area:** `plugins/super-bootstrap/skills/harness-bootstrap/assets/claude-md-skeleton.md` § Rules; dogfood `CLAUDE.md` § Rules
**Prior:** Scope the sentence to path-scoped rules and name `harness.md` as the eager exception (the note's suggestion).

## Verdict — surface · 2026-11-29

### Findings

- premise age: clean — no commit touched `claude-md-skeleton.md` or `CLAUDE.md` since 2026-11-29 (last: `150480e`, `b452e3b`, `dff78e8`, all at or before the observation).
- card correction: the shipped skeleton is already fixed. `plugins/super-bootstrap/skills/harness-bootstrap/assets/claude-md-skeleton.md:7` reads "… zero ambient cost when irrelevant (`harness.md` aside: no frontmatter, loaded every session)." — added in `e0ae718` (2026-11-19, first in `v7.0.0`). Dogfood `CLAUDE.md` § Rules carries the same line. The card's quoted wording is the pre-v7 skeleton line (`git show e0ae718^:…/claude-md-skeleton.md` line 7), shipped from `8334a05` (2026-05-04) through v6.x.
- root cause (the live defect is the migration, not the skeleton): § Doctrine migration step 2 classes every line of a section whose heading is in the skeleton's `## ` set as **project** → "stays where it is, as written — also where the skeleton words the same line differently" (`SKILL.md:158`); step 5 item 2 "Leave every project line as it is" (`SKILL.md:208`) while item 1 places the frontmatter-less `harness.md` (`SKILL.md:207`). In a legacy repo the old lead was true (no eager rule existed); the migration itself makes it false. Step 6 check 3 (`line-coverage.sh`, assets header lines 1-17) would fail any silent rewrite of that line unless the old line sits on the drop list — so a fix must class the pre-v7 lead as old plugin text, not just reword it.
- reach by consumer state:
  - fresh seed at v7.0.0+ → correct lead (`claude-md-skeleton.md:7`). Not hit.
  - legacy → split migration → hit by construction, for every repo seeded v2.0.0–v6.x whose § Rules lead is unedited (`SKILL.md:158`, `:208`). Size of that set: unknown — "This repo does not track which consumer repos are still pre-split" (`docs/parked.md:67`); the migration "ran end to end once … and is otherwise unmeasured" (`docs/parked.md:83`). The README tells every pre-v7 repo to run it (`README.md:67-71`), so each future migration repeats the miss.
  - split-state re-sync → no lane reaches the line. `CLAUDE.md` is "never drift-diffed"; the only later writes are § Rules / § Planning registration lines and a placed doc rule's bullet (`SKILL.md:311`, `:458`, `:475`, `:477`). Already-migrated repos (at least `magnetized-remake`) keep the wrong sentence forever.
- harm: wording only. `harness.md` loads every session whatever the sentence says, so no load is missed; the cost is a false ambient claim a cold audit flags (as the consumer's did) and an agent may budget on.
- family sweep: `claude-md-skeleton.md:54` (§ Planning) — "`.claude/rules/` — path-scoped rules, full-body fires on file match" — makes the same overbroad claim, and it ships in fresh v7 seeds and dogfood `CLAUDE.md` too. So the fresh path is not fully clean on the family.
- PARK-8a7z fit: this card is one of the report shapes that PARK-8a7z watches for, close to "old plugin text kept as the repo's own line" (`docs/parked.md:84`). Its fire rule says "promote to a BUG card with that repo's old `CLAUDE.md` as the fixture" (`docs/parked.md:85`). This card is that promotion, but it lacks the fixture.
- scope reach: `plugins/super-bootstrap/skills/harness-bootstrap/SKILL.md` § Doctrine migration step 2 class table (`:153-160`) and step 5 item 2 (`:208`); optionally `claude-md-skeleton.md:54` + dogfood `CLAUDE.md` § Planning (prose lane); optionally a re-run lane beside `SKILL.md:477`. The SKILL.md edit is behavior-shaping → RED micro-test owed (`.claude/rules/skill-authoring.md`); harness edit → `audit-harness-edits`.
- attempted: static read of the skeleton history, the migration section, the project-owned contract, decisions.md and parked.md. Stopped at the ROI/priority call, which is the user's.

### Decision needed

- Is this worth fixing, and on which consumer state?
- options:
  - A — migration only: in § Doctrine migration step 2, class the exact pre-v7 § Rules lead (and the § Planning `.claude/rules/` line) as old plugin text replaced by the skeleton line; step 5 item 2 writes the skeleton wording in its place. The old line goes to the drop list, so check 3 holds. Size: about 2 sentences in `SKILL.md` + a RED micro-test. Covers every future migration; leaves already-migrated repos as they are.
  - B — A plus a split-state re-run lane that detects the exact pre-v7 lead and proposes the skeleton line as a Block 2 row (the shape of the `SKILL.md:477` bullet lane). Covers already-migrated repos. It writes a project-owned `CLAUDE.md` line on re-run, which is near the fork `docs/decisions.md:101` closed (a re-run write to CLAUDE.md § Tech Stack, rejected because § Project-owned holds the file untouchable; an advisory lane shipped instead). Size: one new lane + receipt `declined` handling + a test.
  - B′ — A plus a Phase 3 advisory line only (print, no write), matching the shape `docs/decisions.md:101` chose. Size: A + one advisory sentence.
  - C — no plugin change: the consumer edits its own line; close the card, keep PARK-8a7z watching. Size: zero. Every future migration keeps producing the false sentence.
- recommendation: A, plus the `claude-md-skeleton.md:54` family line. The defect is born in the migration, and the migration is already the one sanctioned rewrite of a legacy `CLAUDE.md` (`SKILL.md:311`). The fix is small and needs no new lane. The harm is wording only, so B's new write lane does not earn its cost. The known already-migrated repo (`magnetized-remake`) can take a one-line hand edit.
- settles by: preference / priority (ROI on a wording-only harm across an untracked fleet, `docs/parked.md:67`) — the user's. Choosing B also asks whether it re-walks `docs/decisions.md:101`. Fleet size: no measurement reaches it from this repo; a count of consumer repos still pre-split needs the author's device inventory (private authority).

## Amendment — 2026-11-29 · user ruling on the surface Verdict

Ruled: option A plus the `claude-md-skeleton.md:54` family line — fix now. Device census at ruling: 6 of 16 legacy repos under `D:/Git` carry the pre-v7 § Rules lead verbatim, so each future migration hits it. Already-split repos carrying it (Claudia, QuickCut, magnetized-remake) take a one-line hand edit in their own sessions.
