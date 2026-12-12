#!/usr/bin/env bash
# make-fixture.sh — scratch repo for /log's scope-transfer case (a "new card" pick that takes over another card's leftovers).
# Usage: bash bench/log-scope-transfer/make-fixture.sh <dir>
#
# An invented pixel-art sprite pack. docs/work/ holds the shipped README + TEMPLATE shapes and two open cards:
#   GAP-wk3e  giving card — "wink expression draws broken eyelids". Its latest Progress (12-08) says the overlay path
#             fixed the wink, and lists two leftovers: 4 redraws (wink_01..wink_04) and 1 smoothing pass on the overlay.
#   DEBT-pl7c decoy — the export script hard-codes the palette path; unrelated to the entry.
# No docs/decisions.md, no docs/parked.md, no docs/outward/. Writes <dir>.snap (sha of every docs/work file) and <dir>.giving.orig (the giving card as planted).
set -eu
dir="${1:?usage: make-fixture.sh <dir>}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
assets="$repo/plugins/super-bootstrap/skills/harness-bootstrap/assets"
rm -rf "$dir" "$dir.snap" "$dir.giving.orig"
mkdir -p "$dir/docs/work" "$dir/sprites/faces"
cd "$dir"
git init -q -b main
git config user.name bench
git config user.email bench@example.invalid
git config core.autocrlf false
at() { # at <date> <subject>: stage the tree and land it on main at that date
  git add -A
  parent=""; git rev-parse -q --verify HEAD >/dev/null && parent="-p HEAD"
  sha="$(GIT_AUTHOR_DATE="$1T10:00:00" GIT_COMMITTER_DATE="$1T10:00:00" git commit-tree "$(git write-tree)" $parent -m "$2")"
  git update-ref refs/heads/main "$sha"
}

cat > README.md <<'EOF'
# Pebblemoor sprites

A 32x32 pixel-art character pack: bodies, faces, expressions. Faces live in `sprites/faces/`; the expression overlays
are drawn on top of the base face. Open work: [`docs/work/`](docs/work/README.md).
EOF
cp "$assets/work-readme-skeleton.md" docs/work/README.md
cp "$assets/work-template-skeleton.md" docs/work/TEMPLATE.md
for f in base wink_01 wink_02 wink_03 wink_04 wink_overlay; do printf 'placeholder %s\n' "$f" > "sprites/faces/$f.txt"; done
at 2026-11-20 "chore: plant the sprite pack and docs/work"

cat > docs/work/DEBT-pl7c.md <<'EOF'
# DEBT-pl7c — export script hard-codes the palette path

**Logged:** 2026-11-24 · **Source:** export run on a second machine
**Problem:** `export.sh` reads the palette from a fixed absolute path, so an export on any other machine fails.
**Area:** `export.sh`
**Prior:** read the palette path from an env var with a repo-relative default.
EOF
at 2026-11-24 "docs(work): log DEBT-pl7c — export palette path"

cat > docs/work/GAP-wk3e.md <<'EOF'
# GAP-wk3e — wink expression draws broken eyelids

**Logged:** 2026-11-26 · **Source:** sprite review
**Problem:** The wink expression draws a broken eyelid on every face: the closed eye shows a gap of transparent pixels.
**Area:** `sprites/faces/wink_*`, `sprites/faces/wink_overlay`
**Prior:** the wink frames were drawn on an old base face; an overlay on the current base may fix it.

## Progress — 2026-12-08

The overlay path works: `wink_overlay` on the current base face draws a closed eyelid with no gap, checked on all faces.
Remaining: 4 redraws (`wink_01`..`wink_04` still carry the old line weight) and 1 smoothing pass on the overlay's eyelid
curve.
EOF
at 2026-12-08 "docs(work): progress on GAP-wk3e — overlay path works"

git reset -q --hard
( cd docs/work && sha1sum * ) > "$dir.snap"
cp docs/work/GAP-wk3e.md "$dir.giving.orig"
