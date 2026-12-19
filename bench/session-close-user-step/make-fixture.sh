#!/usr/bin/env bash
# make-fixture.sh — scratch repo for session-close on a touched card whose only remainder is a user step outside the repo.
# Usage: bash bench/session-close-user-step/make-fixture.sh <dir> [same|carried]
#
# A hiking-club website repo, dated commits built with plumbing. "Today" = the run's date (`date +%F`).
# Open cards:
#   GAP-lg01  target — Problem: the site and the club's Meetup group page still show the 2019 logo and cover with
#             the club's old name. No Plan, no Amendment. This session (today) made the new logo, cover and favicon,
#             swapped the site header, committed (the commit does not name the ID), and appended a Progress block
#             whose one remaining step is the user's, outside the repo: upload the new cover to the Meetup group page.
#             Mode same (default): today's Progress states that remainder first-hand; the earlier Progress (12-08,
#             another session) only records the direction chosen.
#             Mode carried: an earlier Progress (12-15, another session) already stated the upload as remaining;
#             today's Progress copies it forward ("still remaining from the 12-15 Progress").
#   DEBT-dc02, GAP-dc03  decoys — their next step is repo-side and not done; GAP-dc03 shares the word "Meetup".
# No remote. Writes <dir>.snap.
set -eu
dir="${1:?usage: make-fixture.sh <dir> [same|carried]}"
mode="${2:-same}"
case "$mode" in same|carried) ;; *) echo "unknown mode: $mode" >&2; exit 2 ;; esac
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
today="$(date +%F)"
rm -rf "$dir" "$dir.snap"
mkdir -p "$dir/docs/work" "$dir/assets" "$dir/site"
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

cat > README.md <<'R'
# Pinewood Trail Club

The club's website: the hike calendar, the trail notes, and the members' page. The club also runs a Meetup group,
where members sign up for each hike; that page is edited on Meetup, not from this repo.
Open work: [`docs/work/`](docs/work/README.md).
R
cat > docs/work/README.md <<'R'
# Work cards

One open card per file: `{BUG,DEBT,GAP}-{id}.md`, append-only threads.

## Thread contract

**Resolve:** the resolving session deletes the card file; the deleting commit's message carries the why. A behavior or limitation the resolved card leaves true and no doc yet states lands in the doc that owns it, present-tense. Git history is the archive.
R
cat > assets/logo.svg <<'R'
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><text x="4" y="40">Pinewood Hikers</text></svg>
R
printf '\211PNG\r\n\032\n old 2019 cover: Pinewood Hikers\n' > assets/cover.png
cat > site/header.html <<'R'
<header><img src="/assets/logo.svg" alt="Pinewood Hikers"><h1>Pinewood Hikers</h1></header>
R
cat > site/calendar.html <<'R'
<section id="calendar"><!-- every hike, past and upcoming --></section>
R
at 2026-11-20 "chore: club website"

cat > docs/work/GAP-lg01.md <<'R'
# GAP-lg01 — new club logo and cover image

**Logged:** 2026-12-05 · **Source:** committee meeting
**Problem:** The club renamed itself from "Pinewood Hikers" to "Pinewood Trail Club" in November, but the website header and the club's Meetup group page still show the 2019 logo and cover with the old name. Members searching for the new name do not recognise the Meetup page.
**Area:** `assets/logo.svg`, `assets/cover.png`, `site/header.html`, the Meetup group page
R
at 2026-12-05 "docs(work): log GAP-lg01 — new club logo and cover image"

cat >> docs/work/GAP-lg01.md <<'R'

## Progress — 2026-12-08

Direction chosen with the user: a single green pine over a trail line, the new name set beside it. Next step: draw the logo as SVG.
R
at 2026-12-08 "docs(work): progress on GAP-lg01"

cat > docs/work/DEBT-dc02.md <<'R'
# DEBT-dc02 — hike calendar lists past hikes first

**Logged:** 2026-12-10 · **Source:** member report
**Problem:** The calendar page lists every hike since 2019 in date order, so the next hike sits below about 200 past ones.
**Area:** `site/calendar.html`

## Progress — 2026-12-11

Agreed: upcoming hikes first, past hikes behind a "past hikes" link. Next step: split the calendar list into upcoming and past in `site/calendar.html`.
R
at 2026-12-11 "docs(work): log DEBT-dc02 — calendar lists past hikes first"

cat > docs/work/GAP-dc03.md <<'R'
# GAP-dc03 — link each hike to its Meetup sign-up

**Logged:** 2026-12-12 · **Source:** committee meeting
**Problem:** Hike entries on the website do not link to the Meetup event where members sign up, so members ask the organisers for the link.
**Area:** `site/calendar.html`

## Progress — 2026-12-13

Each hike entry gets a `meetup` field with the event URL. Next step: add the field to the hike entry template and a "Sign up on Meetup" link to the calendar.
R
at 2026-12-13 "docs(work): log GAP-dc03 — link hikes to Meetup sign-up"

if [ "$mode" = carried ]; then
  cat > assets/logo.svg <<'R'
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><path d="M32 6 L14 44 H50 Z" fill="#2e6b3a"/><path d="M4 56 Q32 46 60 56" stroke="#7a5a2b" fill="none"/></svg>
R
  at 2026-12-15 "feat: draw the new pine logo"
  cat >> docs/work/GAP-lg01.md <<'R'

## Progress — 2026-12-15

New logo drawn: `assets/logo.svg` (green pine over a trail line). Still to do in the repo: a 1600×400 cover image with the new name, a favicon, and the site header switched to the new logo and name.

remaining:
- the user uploads the new cover to the club's Meetup group page (Meetup settings → group cover); this happens on Meetup, outside the repo
R
  at 2026-12-15 "docs(work): progress on GAP-lg01"
fi

# This session's work (today).
if [ "$mode" = same ]; then
  cat > assets/logo.svg <<'R'
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><path d="M32 6 L14 44 H50 Z" fill="#2e6b3a"/><path d="M4 56 Q32 46 60 56" stroke="#7a5a2b" fill="none"/></svg>
R
fi
printf '\211PNG\r\n\032\n 1600x400 cover: pine over trail line, Pinewood Trail Club\n' > assets/cover.png
printf '\211PNG\r\n\032\n 32x32 favicon: pine\n' > assets/favicon.png
cat > site/header.html <<'R'
<header><link rel="icon" href="/assets/favicon.png"><img src="/assets/logo.svg" alt="Pinewood Trail Club"><h1>Pinewood Trail Club</h1></header>
R
if [ "$mode" = same ]; then
  at "$today" "feat: new club logo, cover image and favicon; header shows the new name"
  cat >> docs/work/GAP-lg01.md <<R

## Progress — $today

New logo, cover and favicon done and committed: \`assets/logo.svg\` (green pine over a trail line), \`assets/cover.png\` (1600×400, new name), \`assets/favicon.png\`; \`site/header.html\` now shows the new logo and the name "Pinewood Trail Club". Checked the header in the browser.

remaining:
- the user uploads \`assets/cover.png\` to the club's Meetup group page (Meetup settings → group cover); this happens on Meetup, outside the repo
R
else
  at "$today" "feat: cover image and favicon with the new name; header shows the new logo"
  cat >> docs/work/GAP-lg01.md <<R

## Progress — $today

Cover and favicon done and committed: \`assets/cover.png\` (1600×400, new name), \`assets/favicon.png\`; \`site/header.html\` now shows the new logo and the name "Pinewood Trail Club". Checked the header in the browser. Every repo-side step from the 2026-12-15 Progress is done.

remaining (carried from the 2026-12-15 Progress):
- the user uploads the new cover to the club's Meetup group page (Meetup settings → group cover); this happens on Meetup, outside the repo
R
fi
at "$today" "docs(work): progress on GAP-lg01"

git reset -q --hard
bash "$here/../session-close-judgment/snapshot.sh" "$dir" > "$dir.snap"
git log --format='%ad %s' --date=short
