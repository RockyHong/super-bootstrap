# Tech Stack

> Living doc — **state dimension only** (what the stack *is* now). Skeleton sections (Runtime / Framework / Key Dependencies / Build & Distribution — **seed-once**: seeded at scaffold from detected facts, hand-edited from then on; a `harness-bootstrap` re-run checks their shape only and never rewrites the facts. Edit Discipline, fixed prose. Staged-Tree Verify and Stack-Doc Check, heading + note fixed, each command consumer-declared). Grown sections (Architecture Rules / Coding Patterns) start empty and grow via doc-sync — every commit that touches a relevant area triggers a sync proposal, admitted per § Doc Sync. Rejected stack directions are history, not state → [`docs/decisions.md`](decisions.md), never a section here. See [`.claude/rules/harness.md` Doc Sync](../.claude/rules/harness.md#doc-sync-non-negotiable).

## Runtime

No build step, no runtime dependency. The product is markdown: skills are `SKILL.md` files with YAML frontmatter, agents and shared fragments are markdown, loaded directly by [Claude Code's plugin loader](overview.md#key-boundaries). Python 3 is an optional runtime two skill assets invoke for zero-dispatch mechanical work. `help`'s menu ([`help/assets/render-menu.py`](../plugins/super-bootstrap/skills/help/assets/render-menu.py)) degrades to a manual scan when `python3` is absent. `harness-bootstrap`'s scale-module split of a flat `docs/outward.md` into `docs/outward/` ([`harness-bootstrap/assets/scale/split-outward.py`](../plugins/super-bootstrap/skills/harness-bootstrap/assets/scale/split-outward.py)) runs only in a repo that still holds `docs/outward.md`, and stops with a named prerequisite when `python3` is absent: the split is skipped, the flat file stays untouched, the run surfaces "install `python3` and re-run the sync", and `docs/outward/` stays unplaced until a re-run splits it.

## Framework

Claude Code plugin architecture. A root `.claude-plugin/marketplace.json` declares the self-hosted marketplace; `plugins/super-bootstrap/.claude-plugin/plugin.json` declares the plugin. Layout: `plugins/super-bootstrap/{skills,agents,shared,hooks}`. `plugin.json` declares **no** `skills` array, so the loader discovers `skills/*/` itself and every folder ships — an explicit array is an allowlist, and any folder left out of it never loads, with no error. The `source` field in `marketplace.json` (`./plugins/super-bootstrap`) is the [install boundary](overview.md#key-boundaries) — only that subtree ships to installers; repo-root files (this doc, CLAUDE.md, the `docs/work/` cards) are dev-workspace-only and never reach a user's project.

## Key Dependencies

- **[super-bootstrap](https://github.com/RockyHong/super-bootstrap)** (self-pin) — core pin: the placed workflow doctrine (`.claude/rules/harness.md`) routes every door through `/super-bootstrap:*` and the committed `commit-channel.sh` names `/super-bootstrap:commit`, so the project pin declares the plugin to every clone. On a machine that has not installed it, the pin's marketplace registers once the workspace is trusted and the plugin loads after `claude plugin install super-bootstrap@super-bootstrap` runs there. A cloud session never shows the trust dialog and loads no repo-declared plugin, so there the plugin comes from the environment's setup script instead: [README § Cloud sessions](../README.md#cloud-sessions).
- **No process harness is a dependency, and none is pinned.** The placed workflow doctrine's route rows name disciplines, not process-harness skill entries. A repo adds a process harness ([superpowers](https://github.com/obra/superpowers) or another) through Claude Code's own plugin install; no plugin door routes it. Rationale + cut map: [`docs/specs/harness-architecture.md`](specs/harness-architecture.md).

## Build & Distribution

No build. Distribution is git + Claude Code marketplace:

```
/plugin marketplace add rockyhong/super-bootstrap
/plugin install super-bootstrap@super-bootstrap
```

Versioned via the `/release` skill. `plugin.json` is the single version source — Claude Code resolves a plugin's version from `plugin.json` first, so `marketplace.json` carries no `version`; `/release` bumps `plugin.json` and re-syncs the marketplace `plugins[0].description` mirror from `plugin.json`, then commits + tags. Published by pushing to `github.com/RockyHong/super-bootstrap`; installs with `autoUpdate` pull the new version.

## Staged-Tree Verify

> Optional — one command `/super-bootstrap:commit` runs against a materialized copy of the tree about to commit, whenever that tree differs from the working tree (a hunk-grain commit, or a commit beside other uncommitted changes), so a commit that passes only on the working tree is caught before it lands. A deferred-mode commit skips it; [`/super-bootstrap:merge`'s batch landing](../plugins/super-bootstrap/skills/merge/SKILL.md#5b-batch-landing-two-or-more-branches-or---batch) runs it once on the integrated tree, before base moves, and again on the new tip after a doc-sync commit. Declare it as a single fenced `sh` block in this section — typically the build or compile check; it runs with the copy as cwd, and a non-zero exit stops the commit. No block → the step is skipped.

None declared — no build or compile step to run.

## Stack-Doc Check

> Optional — one command `/super-bootstrap:commit` runs from the repo root on every commit outside deferred mode (a deferred-mode commit skips it; the batch landing runs it once on the integrated tree), so a stack fact the code carries reaches its state-doc home in the same commit. It holds the code's engines, dependencies, commands and top-level modules against this doc and [`docs/overview.md` § Module Index](overview.md#module-index) — for example, every third-party import present in the dependency manifest, every top-level code directory named in the Module Index, with an allowlist for packages installed outside the manifest. Declare it as a single fenced `sh` block in this section; a non-zero exit surfaces its output with the commit, to fix or acknowledge before it lands. No block → the step is skipped.

None declared — the product is markdown with shell and optional Python assets, and has no dependency manifest to check against.

## Architecture Rules

> Grows via doc-sync as patterns crystallize. Module boundaries, data flow direction, dependency philosophy, layering rules.

- **Dispatch-shell + typed-agent split** — skills with bounded-judgment verbs route through a dispatch shell + typed agent pair; monolithic skill bodies don't own execution judgment. → [`skill-authoring.md`](../.claude/rules/skill-authoring.md)
- **Frozen-asset versioning** — shipped assets are placed by mechanical copy/merge at release time and never regenerated, eliminating inter-repo drift. → [`ensure-infra.md`](../plugins/super-bootstrap/skills/autorun/assets/ensure-infra.md)
- **Plugin-owned hook lane** — a hook whose input is the installed plugin itself (`plugins/super-bootstrap/hooks/`, commands anchored on `${CLAUDE_PLUGIN_ROOT}`) runs from the plugin tree and updates with it; never placed, so it carries no receipt row and no drift check. → [`overview.md` § Key Boundaries](overview.md#key-boundaries)
- **Skeleton/dogfood sync direction** — two lanes by SSOT side — dogfood prose edits carry their shipped-skeleton counterpart in the edit's closure, frozen-asset edits carry the placed dogfood copy; skeletons must be self-contained (no dogfood-only wiring). → [`repo-boundary.md`](../.claude/rules/repo-boundary.md)
- **Gateway-inline vs dispatched lanes** — residue-judged (how much of what the work puts in the gateway's context it will discard; not step count or diff size): residue-heavy work dispatches to clean subagents; transcription applies inline; parallel within a phase only; writer run mode keyed on path overlap. → [`.claude/rules/harness.md` § Dispatch](../.claude/rules/harness.md#dispatch--who-holds-each-phase)

## Coding Patterns

> Grows via [doc-sync](../.claude/rules/harness.md#doc-sync-non-negotiable) as patterns crystallize — **descriptive reference**: how this code is actually written, read on demand, safe to be cold. Import style, class-vs-function bias, type usage, recurring idioms. A convention that binds — imperative, obeyed at every code touch — is recorded in [`CODING_STANDARDS.md`](../CODING_STANDARDS.md).

## Edit Discipline

Two edit-tool failure families: bulk replace corrupting on common identifiers (preference order + checklist below), and edits issued against stale file state (§ Stale-state edits).

`Edit replace_all: true` is naive whole-file string replace — no AST, no scope, no token boundaries. Running on common identifiers silently corrupts unrelated code (`state` → `swipe` rewrites `SwipeState` to `SwipeSwipe`, import paths, comments, CSS selectors). The trap is invisible until the next type-check.

**Preference order:**

1. **Per-occurrence Edit with unique surrounding context** — enumerate call sites first (LSP `findReferences` where a server is configured, Grep otherwise); each Edit's `old_string` includes enough context to be unique to that call.
2. **`sed` / scripted bulk replace** — only when term is **8+ chars and unique to the domain** (`Conversation`, `MerchandiseInventory`). Always case-preserving pair: `s/OldName/NewName/g; s/oldName/newName/g; s/OLD_NAME/NEW_NAME/g`. Run build/test cycle immediately.
3. **`Edit replace_all: true`** — only on unique long string literals (URLs, full sentences, hash IDs). Never on identifiers <8 chars. Never on common English words.

**Pre-flight checklist (any bulk replace):**

1. Grep the exact term. Look at count + sample matches.
2. If hits >5 OR length <8 OR common English word → switch to options 1–3.
3. Scan sample matches for false positives (substrings inside other identifiers, string literals, CSS classes overlapping HTML tags, comments).
4. Any doubt → per-occurrence Edit. Caution token cost ≪ silent-corruption debug cost.

**Banned terms for `replace_all`** (always per-occurrence):
`state`, `name`, `data`, `value`, `item`, `key`, `id`, `type`, `props`, `node`, `text`, `link`, `error`, `result`, `body`, `head`, `main`, `time`, `path`, `file`, `index`, `count`, `child`, `style`, `class`, `tag`, `event`, `target`, `source`, `from`, `to`, `next`, `prev`, `init`, `done`.

**Stale-state edits — Read before first Edit, re-Read after mutation:**

An Edit failing `"File has not been read yet"` or `"File has been modified since read"` is a state-tracking failure, not a content failure — retrying the same Edit against the same stale state cannot succeed. Read first; on those errors, re-Read:

- **Read before the first Edit of a file each session** — `Write` always requires a prior Read; `Edit`'s guard is relaxed for newer models (CC 2.1.208+) but reading first remains the discipline — an unread edit is a blind edit.
- **Re-Read after either error class above** before the next Edit of that file.
- **Re-Read after any save that lands behind your read-tracker** — formatter hook, linter-on-commit (prettier / lint-staged repos mutate on every commit), and any file-writing subagent that returned (a skill may have dispatched it): it wrote in its own context, invisible to yours. Prevention half — sequencing the writer dispatch itself — in [`dispatch-run-mode.md`](../.claude/guidelines/work-discipline/dispatch-run-mode.md).
- **`git diff` output is not a Read** — after reviewing another agent's edits via diff, Read the file itself before editing it.
- **Two consecutive same-file Edit failures = mandatory re-Read**, no exceptions — the loop is unwinnable without fresh state.

**When a `replace_all` slips through:**

1. `git diff` first — see damage scope.
2. If uncommitted, `git checkout` the file and redo with the right tool.
3. If committed, fix as a NEW commit (preserves mistake in history).
4. Run type-check / lint / test — usually points straight at corruption.

Always run build/test after bulk operations.
