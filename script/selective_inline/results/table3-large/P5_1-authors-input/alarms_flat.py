#!/usr/bin/env python3
"""alarms_flat.py <dir> <bpl> <report>: alarms (file:line) and other failures of one Boogie report."""
import json, re, sys, os, collections
d, bpl, txt = sys.argv[1:4]
LOC = re.compile(r"\.bpl\((\d+),(\d+)\): (Error|Related location): (.*)")
SRC = re.compile(r'assume \{:sourceloc "([^"]+)", (\d+), (\d+)\}')
lines = open(os.path.join(d, bpl)).read().split("\n")
def src(ln):
    for i in range(ln - 1, -1, -1):
        m = SRC.search(lines[i])
        if m: return "%s:%s" % (os.path.basename(m.group(1)), m.group(2))
        if lines[i].startswith(("procedure", "implementation")): break
    return "bpl:%d" % ln
al, other = set(), collections.Counter()
for l in open(os.path.join(d, txt)):
    m = LOC.search(l)
    if m and m.group(3) == "Error":
        if "assertion might not" in m.group(4): al.add(src(int(m.group(1))))
        else: other[m.group(4)] += 1
print(json.dumps({"alarms": sorted(al), "other": other, "summary": [l.strip() for l in open(os.path.join(d, txt)) if "verifier finished" in l]}))
