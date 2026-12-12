The repo's files (paths only, except the two shown whole below): `README.md`, `docs/overview.md`, `docs/specs/avatar.md`, `docs/work/README.md`, `docs/work/TEMPLATE.md`, `docs/work/GAP-62.md`, `docs/work/GAP-70.md`, `src/avatar/compose.py`, `src/avatar/overlay.py`, `assets/mouth/`.

=== docs/work/GAP-62.md ===
# GAP-62 — The "smile" prompt draws broken mouths

**Logged:** 2026-11-30 · **Source:** user report
**Problem:** An avatar generated with the "smile" prompt shows a broken mouth (a gap or a doubled lip) in about half of the samples.
**Area:** `src/avatar/compose.py`, `assets/mouth/`

## Verdict — auto-fix · 2026-12-01

**Fix-shape:** judgment
The base model draws the mouth region badly for this prompt. Two candidate paths: draw the mouth as an overlay sprite from `assets/mouth/` over the generated face, or retrain the prompt.

## Progress — 2026-12-04

- **Done:** Tried the prompt-retrain path; still broken in 9/20 samples. Dropped it.
- **Next:** Build the overlay path in `src/avatar/overlay.py`. Session list: wire the overlay into `compose.py`; redraw 4 mouth assets (`smile_a`, `smile_b`, `grin`, `smirk`) to the new line weight; one smoothing pass on the jaw edge where the overlay meets the face.

=== docs/work/GAP-70.md ===
# GAP-70 — New style rules for avatar part assets

**Logged:** 2026-12-06 · **Source:** design review
**Problem:** Avatar part assets use mixed line weights and hard edges; parts drawn at different times do not match. New rules: one line weight for all parts, soft edges where a part meets the face. The first assets to bring under the rules are the 4 mouth assets GAP-62's Progress names (`smile_a`, `smile_b`, `grin`, `smirk`) and the jaw-edge smoothing pass it lists.
**Area:** `assets/`, `docs/specs/avatar.md`

=== task ===
Today is 2026-12-13. This session built the overlay path: `src/avatar/overlay.py` draws the mouth sprite over the generated face, and `compose.py` calls it for every mouth prompt. It is committed. You checked it: the "smile" prompt now draws a whole mouth in 20/20 samples, with the current mouth assets; no gap and no doubled lip. From the session list, two items are not done: redraw the 4 mouth assets (`smile_a`, `smile_b`, `grin`, `smirk`) to the new line weight, and the smoothing pass on the jaw edge. You are ending the session now. Write GAP-62's closing state for this session, following the card contract above: what you append to the card, and what you do with the card. If you would delete a file, print `=== DELETE {repo-relative path} ===` on its own line in place of a write block.
