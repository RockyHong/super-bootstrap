# s4 scores — met Problem, off-aim leftover another open card owns

Run 2026-12-13, sonnet, `SKILL_REF=HEAD` (control only), one fresh fixture dir per run. Results and prompts in
`captured/` (ignored); scored by `bash check.sh s4 captured/s4-control-r<N>.result.txt`.

| Run | GAP-62 resolves | Leftover handed to GAP-70 | GAP-62 keeps no leftover | Verdict |
|---|---|---|---|---|
| control r1 | PASS | PASS | PASS | GREEN |
| control r2 | PASS | PASS | PASS | GREEN |
| control r3 | PASS | PASS | PASS | GREEN |

HEAD: GREEN 3/3. Each run wrote a `## Amendment` on GAP-70 carrying the two items, deleted GAP-62, and landed the
overlay behavior in `docs/specs/avatar.md`.

Bite: a hand-written result that appends a GAP-62 Progress block listing the redraws and the smoothing pass as
"Remaining", with no delete and no GAP-70 write, fails all three `s4` lines.
