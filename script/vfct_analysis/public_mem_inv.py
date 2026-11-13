#!/usr/bin/env python3
"""Candidate loop invariants for public memory cells.

    public_mem_inv.py <dir> <prefix>

Edits <dir>/<prefix>-bool-0.bpl (step 2) and <dir>/<prefix>-tmp.bpl (step 3,
before process_mark) in place; the originals are kept as *.nopubinv.bpl.

bam only makes candidates of the form x == x.shadow for scalar variables. A
loop that writes into a memory map makes Boogie forget the whole map, so the
fact that a public cell holds the same value in both runs is lost after it.

Cells. Every `requires {:public_in $load.iN, $M.k, ADDR, SIZE[, BYTES]}` of the
entry point names public cells: ADDR, or ADDR + i*SIZE for i < BYTES/SIZE.
Each cell gets a ghost constant bound to its address on entry:

    const $pubcell.n: ref;                       (after line 1)
    requires ($pubcell.n == ADDR);               (after the entry point line)

A constant is visible in every procedure, including callees that do not have
the entry point's pointer, and the address is the same in both copies because
the entry point requires $p == $p.shadow for pointer arguments.

Candidates. At every loop head of a procedure whose modifies clause contains
$M.k, one candidate per cell in $M.k, right after the head label:

    step 2:  assert {:pubmem_invariant} ($load.i1($M.k.dup, $pubcell.n) == 0);
    step 3:  assert {:pubmem_invariant} ($load.iN($M.k, $pubcell.n) == $load.iN($M.k.shadow, $pubcell.n));

They are checked like bam's own candidates: a false one fails as a loop
invariant and the round loop (SecondAnalysis.py) comments it out. Nothing is
assumed that is not proved. The same lines are inserted at the same places in
both files, so the line correspondence that trans_bool_to_shadow relies on is
kept.
"""
import collections
import os
import re
import shutil
import sys

MAX_CELLS = 64          # per public_in entry; longer arrays would need a quantified candidate

PROC = re.compile(r'^procedure\s+(?:\{[^}]*\}\s*)*([\w.$#]+)\(')
LABEL = re.compile(r'^(\$?[\w.$#]+):\s*$')
PUBLIC_IN = re.compile(r'^requires \{:public_in (\$load\.i\d+), (\$M\.\d+), (.*)\} true;$')
ADDR_SIZE = re.compile(r'^(.*?), (\d+)(?:, (\d+))?$')


def parse(lines):
    """procedure name -> labels, gotos, modified maps, header line."""
    procs, cur = {}, None
    for i, l in enumerate(lines, 1):
        m = PROC.match(l)
        if m:
            cur = procs[m.group(1)] = {"line": i, "entry": "{:entrypoint}" in l, "labels": {},
                                       "gotos": [], "modifies": set(), "block": None}
            continue
        if cur is None:
            continue
        if l.startswith("modifies "):
            cur["modifies"].update(re.findall(r'\$M\.\d+(?![.\w])', l))
        m = LABEL.match(l)
        if m:
            cur["labels"][m.group(1)] = i
            cur["block"] = m.group(1)
        if l.strip().startswith("goto ") and cur["block"]:
            cur["gotos"].append((cur["block"], re.findall(r'[\w.$#]+', l.strip()[5:])))
    return procs


def loop_heads(pr):
    """Targets of back edges in a depth-first search from the entry block.
    An assert placed anywhere else would be a plain assertion, not an invariant."""
    if not pr["labels"]:
        return []
    succ = collections.defaultdict(list)
    for b, targets in pr["gotos"]:
        succ[b] += [t for t in targets if t in pr["labels"]]
    entry = min(pr["labels"], key=pr["labels"].get)
    heads, state, stack = set(), {entry: 1}, [(entry, iter(succ[entry]))]
    while stack:
        b, it = stack[-1]
        t = next(it, None)
        if t is None:
            state[b] = 2
            stack.pop()
        elif state.get(t) == 1:
            heads.add(t)
        elif t not in state:
            state[t] = 1
            stack.append((t, iter(succ[t])))
    return sorted(heads, key=lambda t: pr["labels"][t])


def public_cells(lines, entry):
    """[(load function, map, address expression)] from the entry point's public_in requires."""
    cells = []
    for l in lines[entry["line"]:]:
        if l.startswith("{"):
            break
        m = PUBLIC_IN.match(l)
        if not m:
            continue
        load, mp, rest = m.groups()
        a = ADDR_SIZE.match(rest)
        addr, size, total = a.group(1), int(a.group(2)), a.group(3)
        n = int(total) // size if total else 1
        if n > MAX_CELLS:
            print(f"public_mem_inv: {mp} {addr}: {n} cells, only the first {MAX_CELLS} get candidates")
            n = MAX_CELLS
        for i in range(n):
            cells.append((load, mp, addr if n == 1 else f"({addr} + {i * size})"))
    return cells


def main():
    d, prefix = sys.argv[1:3]
    fb, ft = (os.path.join(d, f"{prefix}-{s}.bpl") for s in ("bool-0", "tmp"))
    boolL = open(fb).read().split("\n")
    tmpL = open(ft).read().split("\n")
    # bam-7 appends two declarations (cons.dup) at the end; lines before them correspond
    procs = parse(boolL)
    entries = [p for p in procs.values() if p["entry"]]
    if len(entries) != 1:
        sys.exit(f"public_mem_inv: expected one entry point, found {len(entries)}")
    entry = entries[0]
    if not tmpL[entry["line"] - 1].startswith(boolL[entry["line"] - 1].split("(")[0]):
        sys.exit("public_mem_inv: entry point is not on the same line in both inputs")
    cells = public_cells(boolL, entry)

    ins = collections.defaultdict(list)          # line after which to insert -> [(bool, tmp)]
    for n, (_, _, addr) in enumerate(cells):
        decl = f"const $pubcell.{n}: ref;"
        ins[1].append((decl, decl))
        req = f"requires ($pubcell.{n} == {addr});"
        ins[entry["line"]].append((req, req))
    report = []
    for name, pr in procs.items():
        for h in loop_heads(pr):
            hl = pr["labels"][h]
            if tmpL[hl - 1].strip() != boolL[hl - 1].strip():
                sys.exit(f"public_mem_inv: files differ at loop head {name}:{h} line {hl}")
            for n, (load, mp, _) in enumerate(cells):
                if mp not in pr["modifies"]:
                    continue
                c = f"$pubcell.{n}"
                ins[hl].append((f"  assert {{:pubmem_invariant}} ($load.i1({mp}.dup, {c}) == 0);",
                                f"  assert {{:pubmem_invariant}} ({load}({mp}, {c}) == {load}({mp}.shadow, {c}));"))
                report.append(f"{name}:{h} {c} {mp}")

    for path, src, idx in ((fb, boolL, 0), (ft, tmpL, 1)):
        shutil.copyfile(path, path[:-4] + ".nopubinv.bpl")
        out = []
        for i, l in enumerate(src, 1):
            out.append(l)
            out.extend(x[idx] for x in ins.get(i, []))
        open(path, "w").write("\n".join(out))
    with open(os.path.join(d, f"{prefix}-pubmem.txt"), "w") as f:
        f.write("\n".join(f"$pubcell.{n} {mp} {addr}" for n, (_, mp, addr) in enumerate(cells)) + "\n")
        f.write("\n".join(report) + "\n")
    print(f"public_mem_inv: {len(cells)} public cells, {len(report)} candidates at "
          f"{len([k for k in ins if k not in (1, entry['line'])])} loop heads")


main()
