#!/usr/bin/env python3
"""summarize.py -> results.csv and results.json for every run under this folder.

One row per (mode, case): exit status, wall s, peak MB, step-1 taint count,
whether steps 2/3 ran, alarm sets of the last Boogie run of each step (from
alarms.py), rounds, and the selective-inlining decision (first line of
<e>-<stage>-si.log). status: done | timeout (exit 124) | killed | running | error."""
import csv, glob, json, os, re, subprocess, sys

R = os.path.dirname(os.path.abspath(__file__))
ALARMS = os.path.join(R, "..", "..", "script", "selective_inline", "results", "scripts", "alarms.py")


def runs():
    for line in open(os.path.join(R, "jobs.txt")):
        m, c, d, s = line.split()
        yield m, c, d, s
    for m in ("stock", "sie"):
        yield m, "P5_1", "Mbed-tls/RSA", "decrypt"


def one(m, c, d, s):
    rd = os.path.join(R, m, c, d)
    row = {"mode": m, "case": c, "dir": d, "entry": s}
    log = os.path.join(rd, "run.log")
    if not os.path.exists(log):
        row["status"] = "missing"
        return row
    txt = open(log, errors="ignore").read()
    ex = re.search(r"^exit (\d+)", txt, re.M)
    if not ex:
        row["status"] = "running"
    else:
        e = int(ex.group(1))
        row["status"] = {0: "done", 124: "timeout", 137: "killed"}.get(e, "error%d" % e)
    w = re.search(r"wall ([\d.]+) s, peak (\d+) KB", txt)
    row["wall"], row["peak_mb"] = (float(w.group(1)), int(w.group(2)) // 1024) if w else (None, None)
    o = os.path.join(rd, "one_and_two_and_three")
    tr = os.path.join(o, s + "-taintres.txt")
    if os.path.exists(tr):
        t = re.findall(r"all taint position!\s*(\d+)", open(tr, errors="ignore").read())
        row["taint"] = int(t[-1]) if t else None
    elif c == "P5_1":
        row["taint"] = "authors"
    for st in ("bool", "shadow"):
        lg = os.path.join(o, "%s-%s-si.log" % (s, st))
        if os.path.exists(lg):
            row["si_" + st] = open(lg, errors="ignore").readline().strip()
    try:
        a = json.loads(subprocess.check_output([sys.executable, ALARMS, rd], stderr=subprocess.DEVNULL))
    except Exception:
        a = {}
    for st, k in (("bool", "step2"), ("shadow", "step3")):
        x = a.get(st)
        row[k + "_ran"] = x is not None
        row[k + "_rounds"] = x["rounds"] if x else None
        row[k + "_alarms"] = x["alarms"] if x else None
        row[k + "_other"] = x["other"] if x else None
    return row


rows = [one(*r) for r in runs()]
json.dump(rows, open(os.path.join(R, "results.json"), "w"), indent=1)
keys = ["mode", "case", "dir", "entry", "status", "wall", "peak_mb", "taint",
        "step2_ran", "step2_rounds", "step3_ran", "step3_rounds", "n2", "n3", "si_bool", "si_shadow"]
with open(os.path.join(R, "results.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, keys, extrasaction="ignore")
    w.writeheader()
    for r in rows:
        r2 = dict(r)
        r2["n2"] = len(r["step2_alarms"]) if r.get("step2_alarms") is not None else ""
        r2["n3"] = len(r["step3_alarms"]) if r.get("step3_alarms") is not None else ""
        w.writerow(r2)
from collections import Counter
print(Counter(r["status"] for r in rows))
