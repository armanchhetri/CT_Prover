#!/usr/bin/env python3
"""compare.py <result root> [cases file] -> one line per case, stock against
selective (wall, peak MB, alarm counts per step, and the differing alarms).
Writes <root>/<case>.json with both alarm sets."""
import glob, json, os, subprocess, sys
R = sys.argv[1]
here = os.path.dirname(os.path.abspath(__file__))
rows = []
cases = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, "cases.txt")
for line in open(cases):
    c, libdir, stem = line.split()
    res = {}
    for m in ("stock", "si"):
        d = os.path.join(R, m, c, libdir)
        res[m] = json.loads(subprocess.check_output([sys.executable, os.path.join(here, "alarms.py"), d]))
    json.dump(res, open(os.path.join(R, c + ".json"), "w"), indent=1)
    s, t = res["stock"], res["si"]
    def g(x, st, k="alarms"):
        return set(x[st][k]) if x.get(st) else set()
    print("%-6s wall %7s/%-7s MB %5s/%-5s | step2 %3d/%3d +%d -%d | step3 %3d/%3d +%d -%d" % (
        c, s["wall"], t["wall"], s["peak_mb"], t["peak_mb"],
        len(g(s, "bool")), len(g(t, "bool")), len(g(t, "bool") - g(s, "bool")), len(g(s, "bool") - g(t, "bool")),
        len(g(s, "shadow")), len(g(t, "shadow")), len(g(t, "shadow") - g(s, "shadow")), len(g(s, "shadow") - g(t, "shadow"))))
    for st in ("bool", "shadow"):
        for x in sorted(g(t, st) - g(s, st)):
            print("    + %s %s" % (st, x))
        for x in sorted(g(s, st) - g(t, st)):
            print("    - %s %s" % (st, x))
