#!/usr/bin/env python3
"""cmp_big.py <batch dir>: step-2/3 alarm sets of the large-case runs (big =
default, big-ens = --ret-policy ensures) against the earlier runs in prev.json
(file:line, so the column is dropped). prev.json is a copy of
../table3-large/earlier-prototype.json."""
import json, os, subprocess, sys
B = sys.argv[1]
prev = json.load(open(os.path.join(B, "prev.json")))
cases = [l.split() for l in open(os.path.join(B, "cases_big.txt"))]
out = {}
for c, libdir, stem in cases:
    for run in ("big", "big-ens"):
        d = os.path.join(B, run, "si", c, libdir)
        if not os.path.isdir(d):
            continue
        r = json.loads(subprocess.check_output([sys.executable, os.path.join(B, "alarms.py"), d]))
        o = os.path.join(d, "one_and_two_and_three")
        done = {"bool": os.path.exists(os.path.join(o, stem + "-shadow-0.bpl")),
                "shadow": "exit" in open(os.path.join(d, "run.log"), errors="ignore").read()}
        out.setdefault(c, {})[run] = r
        for st in ("bool", "shadow"):
            if not r.get(st):
                continue
            s = set(":".join(x.split(":")[:2]) for x in r[st]["alarms"])
            line = "%-6s %-7s %-6s %-8s rounds %2d alarms %3d" % (c, run, st, "final" if done[st] else "running", r[st]["rounds"], len(s))
            for arm, a in sorted(prev.get(c, {}).get(st, {}).items()):
                p = set(a["alarms"])
                line += " | %s %d +%d -%d" % (arm, len(p), len(s - p), len(p - s))
            print(line)
        print("   wall", r["wall"], "MB", r["peak_mb"])
json.dump(out, open(os.path.join(B, "big.json"), "w"), indent=1)
