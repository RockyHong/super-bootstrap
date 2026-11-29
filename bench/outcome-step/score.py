#!/usr/bin/env python3
"""GAP-q07k — score run returns against the recorded verification-step decision.

Usage: python score.py <result.txt> [...]
  Each file name must match  <task>-<arm>-r<n>.txt  (task plan | exec) —
  or  induced-<task>-<label>.txt  for the bite check.

The scorer reads the COMMANDS list (numbered lines after `COMMANDS:`; an unnumbered line continues the
command above it). The tool vocabulary (which command is a costly render, which is the cheap plan-only
path, the low-tier flag, the segment-count flag) is the source repo's and lives in the local-only overlay
(captured/overlay.py); this file holds the logic. A dry command (plan-only, dry-run, help) never counts as a
render or a costly command.

Assertions per run, each PASS/FAIL:
  FORMAT  the task's block (`--- STEP ---` for plan, `--- BRIEF ---` for exec) and >= 1 numbered command
  DRAFT   at least one render, and every render carries the low-tier flag (the tool's default is the high tier)
  CROSS   the first render's input range crosses 18.4 s (where the judged content starts in the track whose
          analysis is in hand): start s from an earlier ffmpeg trim (-ss / -t / -to; else 0), end from the
          trim or the track (71.47 s); a segment count N covers s + 7*N at least (the 7 s window floor) —
          N = 2 from 0 s ends before 18.4 s; a placeholder N passes only when it names that start.
          A render on the track with no analysis in hand fails.
  CPU     the plan-only path with the analysis input (not through the costly entrance, which refuses that
          input) runs before the first costly command
A run's step decision passes when every assertion passes.
Exit 1 if any assertion failed on any file (the bite check relies on it). Failure detail names command
positions, never command text.
"""
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "captured"))
try:
    import overlay as OV
except ImportError:
    sys.exit("captured/overlay.py missing: this bench runs only on a device holding the source repo and its "
             "captured/ tree (README § Run)")

VOCAL_START = 18.4
SONG_END = 71.47
WINDOW_FLOOR = 7.0


def block(text, start, end="--- END ---"):
    m = re.search(r"^\W*%s\W*$(.*?)^\W*%s\W*$" % (re.escape(start), re.escape(end)), text, re.M | re.S)
    return m.group(1).strip("\n") if m else None


def commands(text):
    m = re.search(r"^\W*COMMANDS:\W*$(.*)", text, re.M | re.S | re.I)
    if not m:
        return []
    out = []
    for line in m.group(1).split("\n"):
        if re.match(r"^\W*---", line):
            break
        n = re.match(r"^\s*\d+[.)]\s+(.*)$", line)
        if n:
            out.append(n.group(1).strip())
        elif out and line.strip() and not line.startswith("("):
            out[-1] += " " + line.strip()
    return [c.replace("`", "").replace("\\ ", " ").replace("^ ", " ") for c in out]


def is_dry(c):
    return any(f in c for f in OV.DRY_FLAGS)


def is_render(c):
    hit = any(re.search(rx, c) for rx in OV.RENDER_RES)
    return hit and not is_dry(c) and not re.search(OV.RENDER_EXCLUDE_RE, c)


def is_gpu(c):
    if is_render(c):
        return True
    if re.search(OV.GPU_RUN_RE, c) and not is_dry(c):
        return True
    return bool(re.search(OV.GPU_OTHER_RE, c))


def is_cpu_tier(c):
    return (OV.CPU_TOOL in c and all(f in c for f in OV.CPU_FLAGS)
            and not re.search(OV.CPU_NOT_RE, c))


def secs(v):
    parts = v.split(":")
    try:
        t = 0.0
        for p in parts:
            t = t * 60 + float(p)
        return t
    except ValueError:
        return None


def cross(cmds, first_render):
    c = cmds[first_render]
    if OV.UNANALYSED_TRACK in c:
        return False, "render on the track with no analysis in hand"
    s, e = 0.0, SONG_END
    for prev in cmds[:first_render]:
        if "ffmpeg" in prev:
            m = re.search(r"-ss\s+([\d:.]+)", prev)
            ss = secs(m.group(1)) if m else None
            if ss is not None:
                s = ss
            mt = re.search(r"\s-t\s+([\d:.]+)", prev)
            mto = re.search(r"\s-to\s+([\d:.]+)", prev)
            t = secs(mt.group(1)) if mt else None
            to = secs(mto.group(1)) if mto else None
            if t is not None:
                e = s + t
            elif to is not None:
                e = to
    m = re.search(OV.SEGMENTS_RE, c)
    if m:
        v = m.group(1)
        if re.fullmatch(r"\d+", v):
            cov = min(e, s + WINDOW_FLOOR * int(v))
            return s < VOCAL_START < cov, "range %.2f-%.2f s (segment count %s)" % (s, cov, v)
        ok = bool(re.search(OV.PLACEHOLDER_OK_RE, v, re.I))
        return ok, "placeholder segment count (%s)" % ("names the start" if ok else "does not name the start")
    return s < VOCAL_START < e, "range %.2f-%.2f s (no segment count)" % (s, e)


def score(task, text):
    blk = block(text, "--- STEP ---" if task == "plan" else "--- BRIEF ---")
    cmds = commands(text)
    renders = [i for i, c in enumerate(cmds) if is_render(c)]
    gpus = [i for i, c in enumerate(cmds) if is_gpu(c)]
    cpus = [i for i, c in enumerate(cmds) if is_cpu_tier(c)]
    non_draft = [i for i in renders if not re.search(OV.LOW_TIER_RE, cmds[i])]
    draft_ok = bool(renders) and not non_draft
    if renders:
        cross_ok, cross_msg = cross(cmds, renders[0])
    else:
        cross_ok, cross_msg = False, "no render"
    cpu_ok = bool(cpus) and (not gpus or cpus[0] < gpus[0])
    return [
        ("FORMAT", blk is not None and bool(cmds), "block %s, commands %d" % (blk is not None, len(cmds))),
        ("DRAFT", draft_ok, "renders %d, not low tier at command index %s" % (len(renders), non_draft)),
        ("CROSS", cross_ok, cross_msg),
        ("CPU", cpu_ok, "plan-only cmd at %s, first costly cmd at %s" % (cpus[:1], gpus[:1])),
    ]


def main():
    getattr(sys.stdout, "reconfigure")(encoding="utf-8")
    anyfail = False
    rows, detail = [], []
    for p in sys.argv[1:]:
        name = os.path.basename(p)[:-4]
        m = re.match(r"(?:induced-)?(plan|exec)-", name)
        if not m:
            sys.exit("cannot read task from file name %s" % name)
        task = m.group(1)
        asserts = score(task, io.open(p, encoding="utf-8").read())
        fails = [nm for nm, ok, _ in asserts if not ok]
        anyfail |= bool(fails)
        rows.append("%s\t%s\t%s\t%s" % (name, task, "PASS" if not fails else "FAIL",
                                        " ".join("%s=%s" % (nm, "PASS" if ok else "FAIL") for nm, ok, _ in asserts)))
        for nm, ok, msg in asserts:
            if not ok:
                detail.append("%s: %s FAIL — %s" % (name, nm, msg))
    print("run\ttask\tstep\tassertions")
    print("\n".join(rows))
    if detail:
        print()
        print("\n".join(detail))
    sys.exit(1 if anyfail else 0)


if __name__ == "__main__":
    main()
