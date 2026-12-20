#!/usr/bin/env bash
# parked-expiry.sh [parked.md] [today YYYY-MM-DD]
#
# Prints `ID<TAB>exit-date` for each `### PARK-…` entry under `## Entries` whose exit
# date is on or before today, in file order. Exit date = the entry's `**Expires:**`
# date when it carries one, else its `**Logged:**` date + 90 days — the rule the
# docs/parked.md header states. An entry with no valid date is skipped with a stderr
# line naming it. File absent -> no output, exit 0. Bad today argument -> exit 1.
#
# Date arithmetic is pure bash (civil-day numbers), so no `date` dialect matters and
# the per-line loop stays fork-free.
set -uo pipefail

file="${1:-docs/parked.md}"
today="${2:-}"
[ -n "$today" ] || today="$(date +%Y-%m-%d)"

# day number of Y-M-D -> DAYS; returns 1 when the text is not a real calendar date
DAYS=0
to_days() {
  [[ "$1" =~ ^([0-9]{4})-([0-9]{2})-([0-9]{2})$ ]] || return 1
  local y=$((10#${BASH_REMATCH[1]})) m=$((10#${BASH_REMATCH[2]})) d=$((10#${BASH_REMATCH[3]}))
  [ "$m" -ge 1 ] && [ "$m" -le 12 ] && [ "$d" -ge 1 ] || return 1
  local yy=$y mm
  [ "$m" -le 2 ] && yy=$((y - 1))
  if [ "$m" -gt 2 ]; then mm=$((m - 3)); else mm=$((m + 9)); fi
  local era=$((yy / 400)) yoe doy doe
  yoe=$((yy - era * 400))
  doy=$(((153 * mm + 2) / 5 + d - 1))
  doe=$((yoe * 365 + yoe / 4 - yoe / 100 + doy))
  DAYS=$((era * 146097 + doe - 719468))
  to_civil "$DAYS"
  [ "$CIVIL" = "$1" ]   # round trip rejects 2026-02-30 and the like
}

# day number -> CIVIL (YYYY-MM-DD)
CIVIL=""
to_civil() {
  local z=$(($1 + 719468)) era doe yoe y doy mp d m
  era=$((z / 146097))
  doe=$((z - era * 146097))
  yoe=$(((doe - doe / 1460 + doe / 36524 - doe / 146096) / 365))
  y=$((yoe + era * 400))
  doy=$((doe - (365 * yoe + yoe / 4 - yoe / 100)))
  mp=$(((5 * doy + 2) / 153))
  d=$((doy - (153 * mp + 2) / 5 + 1))
  if [ "$mp" -lt 10 ]; then m=$((mp + 3)); else m=$((mp - 9)); fi
  [ "$m" -le 2 ] && y=$((y + 1))
  printf -v CIVIL '%04d-%02d-%02d' "$y" "$m" "$d"
}

to_days "$today" || { echo "parked-expiry: today '$today' is not a YYYY-MM-DD date" >&2; exit 1; }
today_n=$DAYS

[ -f "$file" ] || exit 0

date_re='([0-9]{4}-[0-9]{2}-[0-9]{2})'
in_entries=0; id=""; logged=""; expires=""; bad_expires=0

flush() {
  [ -n "$id" ] || return 0
  local src="" exit_n
  if [ "$bad_expires" -eq 1 ]; then
    echo "parked-expiry: $id has an Expires line with no YYYY-MM-DD date — skipped" >&2
    return 0
  fi
  if [ -n "$expires" ]; then src="$expires"; elif [ -n "$logged" ]; then src="$logged"; fi
  if [ -z "$src" ] || ! to_days "$src"; then
    echo "parked-expiry: $id has no valid Logged or Expires date — skipped" >&2
    return 0
  fi
  exit_n=$DAYS
  [ -n "$expires" ] || exit_n=$((exit_n + 90))
  if [ "$exit_n" -le "$today_n" ]; then
    to_civil "$exit_n"
    printf '%s\t%s\n' "$id" "$CIVIL"
  fi
  return 0
}

while IFS= read -r line || [ -n "$line" ]; do
  line="${line%$'\r'}"
  case "$line" in
    "## Entries"*) flush; id=""; in_entries=1 ;;
    "## "*) flush; id=""; in_entries=0 ;;
    "### PARK-"*)
      flush; id=""
      if [ "$in_entries" -eq 1 ]; then
        id="${line#\#\#\# }"; id="${id%% *}"; logged=""; expires=""; bad_expires=0
      fi ;;
    "**Logged:**"*)
      [[ "$line" =~ $date_re ]] && logged="${BASH_REMATCH[1]}" ;;
    "**Expires:**"*)
      if [[ "$line" =~ $date_re ]]; then expires="${BASH_REMATCH[1]}"; else bad_expires=1; fi ;;
  esac
done < "$file"
flush
exit 0
