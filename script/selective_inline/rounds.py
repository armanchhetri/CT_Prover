#!/usr/bin/env python3
"""One step of the invariant loop for a program rewritten by apply.py.

    rounds.py <report.txt> <in.bpl> <out.bpl> [<promote.txt>]

Does what SecondAnalysis.py does (comment out every bam loop invariant Boogie
reports as failed, write their lines to errorline.txt) and also removes the
selective-inlining clauses Boogie did not verify:

  * a frame invariant (`assert {:frame_inv}`) that fails, as a loop invariant
    or, where its block is not a loop head for Boogie, as a plain assertion;
  * a restated precondition (`requires {:si}`) that fails at some call;
  * a frame postcondition (`ensures {:si}`) that fails.

A public-return postcondition (`ensures {:si_ret}`) that fails is removed too,
and its procedure is appended to <promote.txt>: the pipeline then redoes the
stage with that procedure inlined.

Each clause is blanked in place, so the program keeps its lines and columns.
Removing a failed clause and running again until nothing fails is the same
fixpoint CT-Prover computes for bam's invariants: in the last run every
remaining clause is checked, and nothing is assumed that is not checked.
The clause lines never enter errorline.txt, which keeps bam's meaning (the
lines of failed bam invariants).
"""
import re
import sys

LOC = re.compile(r"\((\d+),(\d+)\): (Error|Related location): (.*)")
MARKERS = {"inv": "assert {:frame_inv}", "req": "requires {:si}", "ens": "ensures {:si}",
           "ret": "ensures {:si_ret}"}
PROC = re.compile(r"^procedure\s+(?:\{[^}]*\}\s*)*([\w.$#]+)\(")


def failures(report):
    """[(kind, line, col)]: kind in inv (loop invariant), assert, pre, post;
    for pre and post the location is the clause (the related location)."""
    out, pending = [], None
    for raw in open(report, errors="ignore"):
        m = LOC.search(raw)
        if not m:
            continue
        ln, col, what, msg = int(m.group(1)), int(m.group(2)), m.group(3), m.group(4)
        if what == "Error":
            pending = None
            if "This loop invariant might not" in msg:
                out.append(("inv", ln, col))
            elif "This assertion might not" in msg:
                out.append(("assert", ln, col))
            elif "A precondition for this call might not" in msg:
                pending = "pre"
            elif "A postcondition might not" in msg:
                pending = "post"
        elif pending:
            out.append((pending, ln, col))
    return out


def clause_at(line, kinds, col):
    """(start, end, kind) of the marked clause of `kinds` at 1-based column col:
    the last one that starts at or before it."""
    best = None
    for k in kinds:
        for m in re.finditer(re.escape(MARKERS[k]), line):
            if m.start() + 1 <= col and (best is None or m.start() > best[0]):
                best = (m.start(), k)
    if best is None:
        return None
    start, k = best
    depth, i = 0, start
    while i < len(line):
        ch = line[i]
        depth += ch == "("
        depth -= ch == ")"
        if ch == ";" and depth == 0:
            return start, i + 1, k
        i += 1
    return None


def classify(report, lines):
    """(bam invariant lines, {line: [(start, end, kind)]} clauses to remove)"""
    bam, ours = set(), {}
    for kind, ln, col in failures(report):
        text = lines[ln - 1] if 0 < ln <= len(lines) else ""
        if kind in ("inv", "assert") and "{:frame_inv}" in text:
            c = clause_at(text, ("inv",), col)
            if c is None:               # column not on one of them: drop them all
                for m in re.finditer(re.escape(MARKERS["inv"]), text):
                    c2 = clause_at(text, ("inv",), m.start() + 1)
                    if c2 and c2 not in ours.setdefault(ln, []):
                        ours[ln].append(c2)
                continue
        elif kind == "inv":
            bam.add(ln)
            continue
        elif kind == "pre":
            c = clause_at(text, ("req",), col)
        elif kind == "post":
            c = clause_at(text, ("ens", "ret"), col)
        else:
            continue                    # a failed obligation: an alarm, as before
        if c and c not in ours.setdefault(ln, []):
            ours[ln].append(c)
    return bam, ours


def pending(report, bpl):
    """whether the loop has to run again: a failed bam invariant or a failed clause"""
    lines = open(bpl, errors="ignore").read().split("\n")
    bam, ours = classify(report, lines)
    return bool(bam or ours)


def main():
    report, src, dst = sys.argv[1:4]
    promote = sys.argv[4] if len(sys.argv) > 4 else None
    lines = open(src, errors="ignore").read().split("\n")
    bam, ours = classify(report, lines)
    promoted, removed = [], 0
    for ln, cs in ours.items():
        text = lines[ln - 1]
        for start, end, kind in cs:
            text = text[:start] + " " * (end - start) + text[end:]
            removed += 1
            if kind == "ret":
                m = PROC.match(lines[ln - 1])
                if m:
                    promoted.append(m.group(1))
        lines[ln - 1] = text
    for ln in bam:
        lines[ln - 1] = "  // " + lines[ln - 1]
    with open(dst, "w") as f:
        f.write("\n".join(lines))
    with open("errorline.txt", "w") as f:
        f.write(",".join(map(str, bam)))
    if promote and promoted:
        with open(promote, "a") as f:
            f.write("".join(p + "\n" for p in promoted))
    print("rounds: %d bam invariants commented out, %d selective-inlining clauses removed%s"
          % (len(bam), removed, (", promote " + ", ".join(promoted)) if promoted else ""))


if __name__ == "__main__":
    main()
