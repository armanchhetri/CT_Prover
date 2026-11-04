#!/usr/bin/env python3
"""alarms.py <run dir (containing one_and_two_and_three)> -> json of alarm sets.
Alarms = 'This assertion might not hold' in the final report of each stage
(as geterror_pos_of_boogie_report.py), mapped to the nearest preceding
sourceloc. Other errors (preconditions, postconditions) listed separately."""
import glob, json, os, re, sys
LOC = re.compile(r"\.bpl\((\d+),(\d+)\): (Error|Related location): (.*)")
SRC = re.compile(r'assume \{:sourceloc "([^"]+)", (\d+), (\d+)\}')

def final(d, stem, st):
    best = None
    for f in glob.glob(os.path.join(d, "%s-%s-*.bpl" % (stem, st))):
        m = re.search(r"-%s-(\d+)\.bpl$" % st, f)
        if m:
            n = int(m.group(1))
            txt = os.path.join(d, "%s-%s-0.txt" % (stem, st) if n == 0 else "%s-%s%d.txt" % (stem, st, n))
            if os.path.exists(txt) and (best is None or n > best[0]):
                best = (n, f, txt)
    return best

def srcloc(lines, ln):
    for i in range(ln - 1, -1, -1):
        m = SRC.search(lines[i])
        if m:
            return "%s:%s:%s" % (os.path.basename(m.group(1)), m.group(2), m.group(3))
        if lines[i].startswith(("procedure", "implementation")):
            break
    return "bpl:%d" % ln

def stage(d, stem, st):
    b = final(d, stem, st)
    if b is None:
        return None
    n, bpl, txt = b
    lines = open(bpl, errors="ignore").read().split("\n")
    asserts, other, pending = set(), [], None
    for raw in open(txt, errors="ignore"):
        m = LOC.search(raw)
        if not m:
            continue
        ln, what, msg = int(m.group(1)), m.group(3), m.group(4)
        if what == "Error":
            pending = None
            if "This assertion might not" in msg:
                asserts.add(srcloc(lines, ln))
            elif "loop invariant" in msg:
                other.append(("inv", srcloc(lines, ln)))
            else:
                pending = ("pre" if "precondition" in msg else "post", srcloc(lines, ln))
        elif pending:
            cl = lines[ln - 1] if 0 < ln <= len(lines) else ""
            other.append(pending + ("si" if "{:si" in cl else "bam",))
            pending = None
    return {"rounds": n + 1, "alarms": sorted(asserts), "other": sorted(set(map(tuple, other)))}

d = sys.argv[1]
o = os.path.join(d, "one_and_two_and_three")
stem = os.path.basename(glob.glob(os.path.join(d, "*.c"))[0])[:-2]
out = {"bool": stage(o, stem, "bool"), "shadow": stage(o, stem, "shadow")}
log = open(os.path.join(d, "run.log"), errors="ignore").read()
m = re.search(r"wall ([\d.]+) s, peak (\d+) KB", log)
out["wall"], out["peak_mb"] = (float(m.group(1)), int(m.group(2)) // 1024) if m else (None, None)
print(json.dumps(out))
