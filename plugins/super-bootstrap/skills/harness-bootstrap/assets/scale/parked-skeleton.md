# Parked

Items not in the active pipeline — actionable, but waiting on a named trigger. An entry leaves the file when its trigger fires (promoted to a card in `docs/work/`) or when its exit date passes with no case (killed). Git holds the history.

**Admission:** Parked = actionable-but-waits-on-a-named-trigger; every entry MUST carry that trigger (observer + fire-moment), else it drops. This header owns the admission bar — an item that can't name what it watches for and what fires it is not parked, it's dropped.

**Exit:** Every entry has an exit date — its `**Expires:**` date when it carries one, else its `Logged` date + 90 days. The edit that records a counted instance (one occurrence toward a multi-instance trigger) also sets `**Expires:**` to that instance's date + 90 days. An entry on or past its exit date goes to the user, who picks one: **kill** — delete the entry and record it in `## Sweep log` — or **extend** — set a new `**Expires:**` date, followed on the same line by ` — ` and a one-line reason.

**ID convention:** Every entry carries a stable `PARK-xxxx` ID, in the shape and from the generator that [`docs/work/README.md`](work/README.md#categories)'s **ID shape** line states, never made by hand; legacy numeric IDs (`PARK-001`) stay valid. A resolved or promoted entry's ID is never reused; the commits naming it hold its history. On promotion the `PARK-xxxx` retires; the new card file in `docs/work/` is the live handle. IDs index and cross-reference only — no ordering, no priority.

**Entry shape** — an `### PARK-xxxx — {summary}` heading (so every entry indexes by ID in the outline), then the fields:

```
### PARK-xxxx — {one-line summary}

**Logged:** {YYYY-MM-DD} · **Source:** {where this surfaced}
**Watching for:** {the observer — the signal that says the wait is over}
**Fires on:** {the trigger — the concrete event that promotes this to a card}
**Expires:** {YYYY-MM-DD — optional; absent = Logged + 90 days}
```

Spec-coupled items may replace **Watching for** / **Fires on** with a `surface-on:feature=X` tag — the item carries rationale that must surface when a spec for feature X is written, and the tag is the grep target.

**Extensions:** `docs/extensions.md`, when present, declares the fields this repo adds to a parked entry, each naming the hook, script, or skill that reads it — additive to this header, never overriding a line of it.

**Consumer note:** Untagged entries are NOT surfaced every session — their trigger's observer fires them when work touches the same surface, not a standing watch. `surface-on:feature=X` entries surface when their feature's spec is written. `/super-bootstrap:needs-me` reads every entry when it runs and lists one only when its next step needs the user — an entry on or past its exit date always does.

## Entries

*(empty — seeded as items are parked)*

## Sweep log

*(overwrite in place at each sweep — what was removed and why, no running chronicle)*
