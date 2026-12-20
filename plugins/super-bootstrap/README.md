# super-bootstrap (plugin)

Plugin-level contributor doc for the `super-bootstrap` plugin. End-user docs live in the repo-root `README.md`.

## Skill catalog

> Index only — what exists, one line each. **Canonical per-skill contract = that skill's `SKILL.md` frontmatter `description:`.** Edit behavior there; this list follows.

- `setup` — public entry, thin orchestrator; dispatches the runway, seeds and works code-present GAP cards, seeds greenfield GAP cards, offers release-init on a documented repo.
- `harness-bootstrap` — installs/syncs the generic runway (the plugin-owned workflow doctrine at `.claude/rules/harness.md`, re-placed whole; a project-owned CLAUDE.md, seeded once; CODING_STANDARDS.md (headings-only), skeleton docs, rules, the core pin, the language-server pins the techstack names); monorepo tier fans rule globs + build pre-flight out per package; adopt mode retires a consumer's superseded fork skills/agents (runtime name-collision map, per-deletion confirm) and backfills skeleton doc sections added since bootstrap (approval-gated `⊕ new` insert); opt-in, earn-gated scale module adds `docs/parked.md` + `docs/test-queue.md` + `docs/outward/` containers and backlog fact fields for repos whose backlog has outgrown one flat list.
- `needs-me` — session opener for the work that needs the user: scans open cards at the [cold-reader read set](../../docs/work/README.md#thread-contract) (the read autorun's pick runs) plus test queue / outward / parked, cuts what is open into three or four live lenses for one `AskUserQuestion` (free focus slot), recommends ≤ 5 items in the chosen lens with why-you; a prose argument is the focus. A parked entry on or past its exit date always counts as needing the user. Read-only, inline, no agent; one helper script (`assets/parked-expiry.sh`) lists the expired parked entries.
- `session-close` — session-boundary gate: a finite job this session launched that has not reported back (background agent, job shell, spawned executor) blocks the pick until waited out or stopped; standing items (cron, wakeup, Monitor) get a stop move; done-close clears this session's carry, park-close appends the card-anchored remainder as a `## Progress` block and writes only the rest to the root `SESSION-STATE/` ledger; every closeout move (commit through `/super-bootstrap:commit`, card resolve, prune, merge, log) and each of the commit door's returns runs through one confirm-pick, so the close asks nothing after it, a push among them where the repo has a remote; work the session took on and left undone (a card it logged and left open, a task it promised) asks in that same pick with finish now (the close pauses), park, or leave open; an open card whose only next step is the user's, outside the repo, asks there too, done or not yet. Owns the ledger convention.
- `session-continue` — mirror of `session-close`: reads the carry ledger, claims the picked carry by rename, follows its pointer into the card's latest block of each type, confirms the next step; holds a carry dated `not before` a later day, names it with its date; offers dead carries (gone pointer, card past it, older duplicate) for retire, deleted only on the user's pick; no live carry → hands off to `needs-me`.
- `log` — capture front door for cards; gateway-inline (classify + dedup-surface + write in the calling session, no dispatch).
- `triage` — read-only grounding phase for one card (premise verify / aim validate / blast collect); dispatches `agents/triage.md` (inherits the session model — the top tier).
- `triage-report` — drains `.review/` scan reports with per-finding dispositions; dispatches `agents/triage-report.md` (Sonnet).
- `help` — on-demand index of installed user-invoke skills; inline + bundled extraction script.
- `commit` — session-isolated (never the shared index — `git commit -o` by pathspec, a private index for a file mixed with another writer's hunks; what commits is read back against the session list), doc-sync-gated commit; on a [mechanical gate hit](skills/commit/SKILL.md) the gateway judges the scope warm-inline at or under the scope ceiling and above it dispatches `agents/doc-sync-scan.md` (Sonnet); product-anchor diffs dispatch `agents/premise-closure.md` (Sonnet).
- `merge` — absorb feature branches; several branches land through one integration branch with one verify and one doc-sync; aborts + surfaces on conflict.
- `check-docs-consistency` — cross-references project docs for drift, stale references, contradictions; timestamped report to `.review/`, report-only.
- `autorun` — runs the cards that need no user: admits by the shared user-wall judgment, spawns one isolated `claude -p` per card (inherits the default model), each runs the whole card to done and commits on its branch; harness edits incidental to a card's deliverable ride the card as a verbatim `## Harness edits` block the gateway applies on base after the merge (`DONE — harness pending`); walls return as one sheet with resolve / park / drop. Manual only; merge is never automatic — it delegates to `/super-bootstrap:merge`.
- `release-init` — one-shot; generates a project-level `/release` skill.

## Naming convention

**Skill identifiers (file frontmatter `name:`, manifest, dispatch IDs)** stay bare — no `sb-*` prefix. The plugin manager namespaces to `super-bootstrap:<skill>` already; an extra prefix is double-tagging.

**User-facing invocation form** is always the namespaced `/super-bootstrap:<skill>`, entry included — `/super-bootstrap:setup`. Claude Code's loader also resolves a bare `/<skill>` when no other installed command claims that name (a generic loader fallback, not a plugin-name contract), so `/setup` may work too, but docs and prose always cite the namespaced form. Reasons to namespace:

- `/help` collides with Claude Code's built-in `/help` (bare form is shadowed, never resolves to ours)
- `/commit`, `/merge` are generic enough that other plugins may ship the same bare name; dropdown autocomplete already surfaces the namespaced form, so docs matching that form avoid mental drift
- Forward-proof against future collisions without doc-sync churn

| Shape | Skill name (bare) | Invocation form |
|---|---|---|
| Public entry | `setup` | `/super-bootstrap:setup` |
| Lifecycle / one-shot | `harness-bootstrap`, `release-init`, `check-docs-consistency` | `/super-bootstrap:<name>` |
| High-freq in-flight ops | `commit`, `needs-me`, `session-close`, `session-continue`, `merge`, `autorun`, `help`, `log`, `triage`, `triage-report` | `/super-bootstrap:<name>` |

> The pre-rename entry `/super-bootstrap` no longer resolves — use `/super-bootstrap:setup`.

**When adding a new skill:** pick the shortest bare name that reads cleanly cold. Reference it as `/super-bootstrap:<name>` everywhere a user might type it (SKILL.md prose, rendered footers, agent menus, READMEs).

## Inline vs Dispatch

Each bundled skill picks inline or agent dispatch based on task shape — not a uniform rule. False symmetry (forcing all skills the same way) breaks task-shape match.

| Reason to dispatch | Reason to inline |
|---|---|
| Bounded judgment Sonnet/Haiku handles → save top-tier tokens | User-interactive throughout (Q&A, mid-flow approval) |
| Heavy tool output that would pollute gateway working memory | Short scope — handoff overhead > savings |
| Restricted toolset for safety | Gateway needs same context for follow-on work |
| Parallelism / clean restart | Session-aware (transcript memory matters) |

A single matching reason on either side decides.

| Skill | Mode | Rationale |
|---|---|---|
| `setup` | inline | Orchestrator — owns the user thread + dispatch sequencing across runway / log |
| `harness-bootstrap` | inline | Phased scaffolding with mid-flow user steering |
| `commit` | inline + conditional dispatch (Sonnet — doc-sync scan past the scope ceiling, premise-closure on product-anchor hit) | Gateway holds the diff, session file list, change intent, and session reads → mechanics (classify, message-gen, stage, commit) and a doc-sync judgment at or under the scope ceiling run inline; the cold doc-sync scan dispatches when the enumerated scope is above the ceiling, the per-doc premise judge on its product-anchor gate. The door commits locally and never pushes — a push is `session-close`'s move, by repo shape. After its one-line commit report, control returns to the work in progress or the calling skill's next step |
| `merge` | inline | Context-aware shape (session transcript decides absorption targets); lower freq doesn't pay for relay either |
| `autorun` | inline | Gateway orchestrator — owns the user thread, the pick, the sheet. The per-card work IS the spawned `claude -p` sessions; admission and the wall dispositions are gateway judgment against `shared/user-wall.md`, not an Agent dispatch |
| `release-init` | inline | Detection + Q&A + file generation throughout |
| `check-docs-consistency` | inline | Single-pass scan by default (rung 1); scale rides the opt-in § Workflow Fan-Out — a Workflow launch from the invoking context, not an Agent dispatch |
| `needs-me` | inline | The scan reads each card at the cold-reader read set, the same read autorun's pick runs inline in the gateway, and the lens cut + recommendation is judgment against the repo's product anchor — a dispatch would only carry that context out and the answer back |
| `session-close` | inline | Session-aware — reads live session state (the session's diff, what is in motion, its own carry) and owns the user thread through one confirm-pick; catches work left uncommitted and routes it through the `commit` door, whose own dispatches are the close's only ones |
| `session-continue` | inline | Session-aware — the reconstructed picture must land in the gateway that resumes the work; a dispatch would carry the orientation out and back |
| `log` | inline | Observation is already in gateway context — a dispatch transcribes it out and the report back, so net offload ≈ the dedup card-reads, which an inline Grep covers; classify is near-done at phrasing time, ID + template write are mechanical and leave no residue to offload. The one real judgment — the dup call — surfaces to the user. Bias-exclusion no longer binds capture: worth/fresh-eyes judgment lives at triage, not here |
| `triage` | dispatch (inherit — the session model is the top tier and the cap); gateway-inline only on the user's in-session direction, under a provenance line ([`skills/triage/SKILL.md`](skills/triage/SKILL.md) § Rules) | Grounding is the highest-judgment lane — root-cause depth for broken behavior, need/aim verification for capability and debt claims (verdict errors propagate into every downstream phase — top-tier floor: the model the session owner runs, never a lower fixed alias); clean context enforces priors isolation; the read-only phase identity is policed by the agent body, not the grant (`agents/triage.md` frontmatter `tools:` — Edit rides it for the verdict append) |
| `triage-report` | dispatch (Sonnet) | Bounded per-finding disposition — Sonnet fit; gateway coverage review + `/super-bootstrap:log` dedup judge the sheet downstream; dispatch enforces bias exclusion (shell passes no priors) |
| `help` | inline + script asset | Extraction is deterministic (JSON manifests + YAML frontmatter) → bundled `render-menu.py` does it in one tool call, zero model tokens; the sole judgment (user-invoke filter) runs gateway-inline over the emitted rows. Probed: the retired Haiku dispatch cost 52.3k tokens / 29 tool uses per bare invoke vs ~0 + the menu's own size |
| `review-intake` *(agent, no owning skill — gateway-routed via the consumer's harness doctrine, § Dispatch)* | dispatch (Sonnet) | Cold per-claim premise judge at the claim's entry moment — an inline judge defeats the fire-moment cold-container mechanism; dispatch enforces bias exclusion (no fix preferences, no dispatcher theories ride in) |

When adding a new skill: update this table. This table is the only home for inline-vs-dispatch rationale — SKILL.md bodies carry the dispatch instruction, not the reasoning (harness MDs hold rules, not why-essays). Rows are skill-keyed; an agent no skill dispatches (gateway-routed) carries its own row, marked *(agent)*.

## Source of truth boundaries

When skills overlap in concern, one is canonical and others delegate:

- **Bootstrap card seeding** (the seed-card bodies, the seeded-once guard, greenfield resolve gate) — lives ONLY in `setup/SKILL.md` + `setup/assets/seed-cards.md`; `harness-bootstrap`'s legacy plan migration seeds from that asset by reference, never a copy. `harness-bootstrap` runs the runway on greenfield directly (no redirect); product content fills at GAP card pickup.
- **Files-as-contract handoff** — skills communicate via committed docs (`docs/overview.md`, `docs/techstack.md`, `.claude/settings.json`), not in-memory state. Lets each skill run standalone.
- **Cold-judge grounding discipline** (judge cold / claim-under-test / one-verdict-per-item / coverage line / write boundary) — lives ONLY in `shared/grounding-discipline.md`. The four grounding doors (`agents/triage.md`, `agents/triage-report.md`, `agents/review-intake.md`, `agents/premise-closure.md`) self-read it at dispatch via `${CLAUDE_PLUGIN_ROOT}`; each door MD carries door-native concerns only (entry surface, procedure, verdict vocabulary, output payload, tier).
- **User wall** (when a card needs the user: a decision only they own, taste, human eyes, an outside party, real cost, a material leverage call, a harness-primary deliverable) — lives ONLY in `shared/user-wall.md`. `needs-me` lists what passes it, `autorun` admits what fails it; both Read it at run time via `${CLAUDE_PLUGIN_ROOT}`, neither restates it.
- **Worktree infra** (settings template, Read-hook, `.claude/worktrees/` gitignore) — frozen assets in `skills/autorun/assets/`, installed into consumer repos by `autorun`'s `ensure-infra` (idempotent, content-aware copy/merge — a drifted installed copy the consumer never touched is re-placed from the asset, a consumer-edited one stops for an overwrite/keep pick); the subprocess boundary anchor rides the dispatch prompt, not the repo.
- **Harness hooks** (`commit-channel` confines `git commit`, `git merge --continue` and `git rebase --continue` — through the Bash or PowerShell tool — to the main-session commit door — that door runs mechanics gateway-inline, runs two bundled whole-surface checks every commit — link integrity, and restated agent model pins against their frontmatter — and judges doc-sync warm-inline when the mechanical gate enumerates a scope at or under the scope ceiling, through a cold `doc-sync-scan` above it; the `consult-check` pair derives the `docs/**` catalog per session and injects a forced per-doc relevance evaluation at every prompt) — frozen assets in `skills/harness-bootstrap/assets/hooks/`, installed into consumer repos by `harness-bootstrap`'s `hooks-ensure-infra` (content-aware copy-on-drift — a drifted script the consumer never touched is re-placed silently, a consumer-edited one stops for an overwrite/keep pick; **default-on** — unlike autorun's opt-in worktree infra, since all are safe-by-default). Same copy/merge mechanism as autorun's `ensure-infra`, reused rather than re-derived.
- **Plugin-owned hooks** — the second hook class beside the placed assets above: [`hooks/hooks.json`](hooks/hooks.json) is loaded from the installed plugin tree (commands anchored on `${CLAUDE_PLUGIN_ROOT}`), so nothing in it is placed and it updates with plugin `autoUpdate`. One entry: [`runway-drift`](hooks/runway-drift.sh) (SessionStart) compares the plugin-owned files placed in the consumer repo — `.claude/rules/harness.md` and the three hook scripts — with the shipped assets by content, line endings ignored, and, only when one differs, prints one advisory line naming the files and routing to `/super-bootstrap:harness-bootstrap` — the re-run that re-syncs them. It also compares the shipped doc skeletons' fingerprint ([`skeleton-fingerprint.sh`](skills/harness-bootstrap/assets/skeleton-fingerprint.sh), over the skeletons whose placed doc exists) with the `skeleton_fingerprint` the last sync wrote to the runway receipt, and routes to the same re-run when they differ or the receipt holds none; no receipt → silent. With no placed `.claude/rules/harness.md` it is silent, except in two cases: a legacy repo — `CLAUDE.md` holds two or more of the shipped doctrine's `## ` headings — where its one line names that re-run as the migration; and a fresh repo whose `.claude/settings.json` pins `"super-bootstrap@super-bootstrap": true`, where its one line routes to `/super-bootstrap:setup`.

- **Plugin-level version + description** — `plugin.json` is canonical for both. `marketplace.json` carries no `version` (Claude Code always uses the `plugin.json` value, so a duplicate marketplace `version` would be silently ignored); its `plugins[0].description` is a verbatim copy of `plugin.json` `description`, synced by `/release` at release — direct edits there get overwritten.

If extracting a new shared concern: pick the canonical home, delete duplicated content elsewhere, replace with one-paragraph delegation. Verify via grep that source-of-truth strings appear in exactly one file.
