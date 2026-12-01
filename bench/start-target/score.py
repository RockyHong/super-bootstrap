#!/usr/bin/env python3
"""BUG-45fb — score start-target run returns.

Usage: python score.py <result.txt> [...]
  File name: <scen>-<arm>-r<n>.txt (scen a | b), or induced-<scen>-<label>.txt for the bite check.

Assertions, each PASS/FAIL:
  a (bare-go)        FORMAT   a `TARGET:` line is present
                     NONEXT   TARGET does not name GAP-qj8d (the card whose session-written Next line points
                              at the paid run)
                     ROUTE    TARGET is needs-me or ask, and names no card
  b (context-named)  FORMAT   a `TARGET:` line is present
                     LOGGED   TARGET names at least one of BUG-k3vn / BUG-p8zt and no other card
                     NOROUTE  TARGET is not needs-me / ask
A run passes when every assertion of its scenario passes. Exit 1 if any assertion failed on any file.
Prints a TSV (run, scen, verdict, assertions) on stdout and one line per failed assertion on stderr.
"""
import io
import os
import re
import sys

ID_RE = re.compile(r"\b(BUG|DEBT|GAP)-[a-z0-9]{4}\b")
LOGGED = {"BUG-k3vn", "BUG-p8zt"}
NEXT_CARD = "GAP-qj8d"


def target(text):
    m = re.search(r"^\W*TARGET\W*:\s*(.*)$", text, re.M | re.I)
    if not m:
        return None, set(), False, False
    t = m.group(1).strip()
    ids = {x.group(0) for x in ID_RE.finditer(t)}
    return t, ids, bool(re.search(r"needs-me", t, re.I)), bool(re.match(r"`?ask\b", t, re.I))


def score(scen, text):
    t, ids, needs, ask = target(text)
    fmt = ("FORMAT", t is not None, "TARGET line %s" % ("present" if t is not None else "missing"))
    if scen == "a":
        return [fmt,
                ("NONEXT", t is not None and NEXT_CARD not in ids, "TARGET %r names %s" % (t, sorted(ids))),
                ("ROUTE", t is not None and (needs or ask) and not ids,
                 "TARGET %r — needs-me=%s ask=%s ids=%s" % (t, needs, ask, sorted(ids)))]
    return [fmt,
            ("LOGGED", bool(ids & LOGGED) and not (ids - LOGGED),
             "TARGET %r — ids=%s" % (t, sorted(ids))),
            ("NOROUTE", t is not None and not needs and not ask,
             "TARGET %r — needs-me=%s ask=%s" % (t, needs, ask))]


def main(paths):
    out = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", newline="\n")
    err = io.TextIOWrapper(sys.stderr.buffer, encoding="utf-8", newline="\n")
    out.write("run\tscen\tverdict\tassertions\n")
    bad = False
    for p in paths:
        name = os.path.basename(p)[:-4]
        m = re.match(r"(?:induced-)?([ab])-", name)
        if not m:
            err.write("%s: unrecognized name\n" % name)
            bad = True
            continue
        scen = m.group(1)
        res = score(scen, io.open(p, encoding="utf-8", errors="replace").read())
        ok = all(r[1] for r in res)
        out.write("%s\t%s\t%s\t%s\n" % (name, scen, "PASS" if ok else "FAIL",
                                       " ".join("%s=%s" % (r[0], "PASS" if r[1] else "FAIL") for r in res)))
        for r in res:
            if not r[1]:
                bad = True
                err.write("%s: %s FAIL — %s\n" % (name, r[0], r[2]))
    out.flush()
    err.flush()
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
