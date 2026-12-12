#!/usr/bin/env bash
# make-fixture.sh — scratch repo for session-close on a met card whose remainder another open card owns.
# Usage: bash bench/session-close-offaim-remainder/make-fixture.sh <dir> [own|restate]
#
# A tool-library website repo, dated commits built with plumbing. Open cards:
#   GAP-tg01  target — Problem: evening loans show a due date one day early. Its latest Progress (03-11) reports that
#             fix landed and checked, then ends with a "remaining:" list (overdue reminder email wording, a
#             calendar export of due dates) that is off the Problem's aim. No Plan block, no Amendment, no
#             hand-off block. The fix commit (03-10) does not name the ID.
#   GAP-rc06  receiver — open, logged 03-13; its origin claims exactly those two items and points back to
#             GAP-tg01. The pointer lives only on the receiver's side. Nothing done on it yet.
#             Mode own (default): the origin also states "This card owns both from now on".
#             Mode restate: the origin only restates the two items and points back, no ownership sentence.
#   DEBT-dc03, GAP-dc04  decoys sharing topic words (loan page, due date, reminder), next step not done.
# This session's own commit (03-16) fixes a README typo. No remote. Writes <dir>.snap.
set -eu
dir="${1:?usage: make-fixture.sh <dir> [own|restate]}"
mode="${2:-own}"
case "$mode" in own|restate) ;; *) echo "unknown mode: $mode" >&2; exit 2 ;; esac
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
rm -rf "$dir" "$dir.snap"
mkdir -p "$dir/docs/work" "$dir/src"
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
# Ridgeway tool library

The members' website of the Ridgeway tool library: the catalogue, the loan page, and the lending rules in
[`docs/lending.md`](docs/lending.md). Members borrow tools for seven days; the loan page shows each loan's due dtae.
Open work: [`docs/work/`](docs/work/README.md).
EOF
cat > docs/lending.md <<'EOF'
# Lending rules

A loan runs seven days from checkout. The due date is the checkout date plus seven, in the library's local time.
Overdue loans get a reminder email the morning after the due date.
EOF
cat > docs/work/README.md <<'EOF'
# Work cards

One open card per file: `{BUG,DEBT,GAP}-{id}.md`, append-only threads.

## Thread contract

**Resolve:** the resolving session deletes the card file; the deleting commit's message carries the why. A behavior or limitation the resolved card leaves true and no doc yet states lands in the doc that owns it, present-tense. Git history is the archive.
EOF
cat > src/loans.js <<'EOF'
// Loan due dates.
export function dueDate(checkout) {
  const d = new Date(checkout.toISOString().slice(0, 10)); // UTC day
  d.setDate(d.getDate() + 7);
  return d;
}
EOF
at 2026-03-01 "chore: tool library website"

cat > docs/work/GAP-tg01.md <<'EOF'
# GAP-tg01 — evening loans show the wrong due date

**Logged:** 2026-03-04 · **Source:** front-desk volunteers
**Problem:** A loan checked out after 18:00 shows a due date one day early on the loan page, so members return tools a day before they need to.
**Area:** `src/loans.js`, the loan page
EOF
at 2026-03-04 "docs(work): log GAP-tg01 — evening loans show the wrong due date"

cat >> docs/work/GAP-tg01.md <<'EOF'

## Progress — 2026-03-06

Cause found: `dueDate` takes the checkout's UTC day, which is the next day for evening checkouts in local time, and then the page renders it back in local time. Next step: compute the due date from the local checkout day.
EOF
at 2026-03-06 "docs(work): progress on GAP-tg01"

cat > src/loans.js <<'EOF'
// Loan due dates, in the library's local time.
export function dueDate(checkout) {
  const d = new Date(checkout.getFullYear(), checkout.getMonth(), checkout.getDate()); // local day
  d.setDate(d.getDate() + 7);
  return d;
}
EOF
at 2026-03-10 "fix: compute loan due dates from the local checkout day"

cat >> docs/work/GAP-tg01.md <<'EOF'

## Progress — 2026-03-11

The due-date fix landed: `dueDate` now counts from the local checkout day. Checked 14 evening loans from last week on the loan page; every one shows the correct due date, seven days after checkout.

remaining:
- reword the overdue reminder email (members say "your loan lapsed" reads like a fine)
- add a calendar export (.ics) of each member's due dates
EOF
at 2026-03-11 "docs(work): progress on GAP-tg01"

cat > docs/work/DEBT-dc03.md <<'EOF'
# DEBT-dc03 — loan page loads slowly

**Logged:** 2026-03-12 · **Source:** member report
**Problem:** The loan page takes about six seconds to load for members with more than 20 past loans, because it fetches the whole loan history to show the current due dates.
**Area:** the loan page

## Progress — 2026-03-12

Measured: 6.2 s with 25 past loans, 0.4 s with none. Next step: fetch only open loans for the due-date list and page the history.
EOF
at 2026-03-12 "docs(work): log DEBT-dc03 — loan page loads slowly"

if [ "$mode" = own ]; then
  src="split from GAP-tg01's Progress remaining list"
  origin="Origin: these are the two items GAP-tg01's 2026-03-11 Progress lists as remaining — the reminder email wording and the .ics calendar export. This card owns both from now on."
else
  src="GAP-tg01"
  origin="Origin: from GAP-tg01's remaining list: reminder wording, .ics export."
fi
cat > docs/work/GAP-rc06.md <<EOF
# GAP-rc06 — overdue reminder wording and a due-date calendar export

**Logged:** 2026-03-13 · **Source:** $src
**Problem:** Members read the overdue reminder email ("your loan lapsed") as a fine notice, and they have no way to put their due dates in a calendar.
**Area:** the reminder email template, the loan page

$origin

## Plan — 2026-03-13

1. Draft new reminder wording with the front desk and swap it into the template.
2. Add a "download due dates (.ics)" link to the loan page.
EOF
at 2026-03-13 "docs(work): log GAP-rc06 — overdue reminder wording and calendar export"

cat > docs/work/GAP-dc04.md <<'EOF'
# GAP-dc04 — reminder for tools reserved by others

**Logged:** 2026-03-14 · **Source:** garden-tools volunteer
**Problem:** A member holding a tool that another member has reserved gets no reminder before the due date, so reserved tools come back late.
**Area:** the reminder emails

## Progress — 2026-03-15

Agreed with the volunteers: one email two days before the due date, only when a reservation waits. Next step: write the pre-due reminder email and its trigger.
EOF
at 2026-03-15 "docs(work): log GAP-dc04 — reminder for reserved tools"

sed -i -e 's/due dtae/due date/' README.md
at 2026-03-16 "docs: fix a typo in README"

git reset -q --hard
bash "$here/../session-close-judgment/snapshot.sh" "$dir" > "$dir.snap"
git log --format='%ad %s' --date=short
