#!/usr/bin/env python3
"""Selective inlining of a bam product program, before its first Boogie run.

    apply.py <product.bpl> [--save <copy-of-input.bpl>] [--report <decision.json>]

Rewrites <product.bpl> in place (step 2: <e>-bool-0.bpl, step 3:
<e>-shadow-0.bpl).  The dependence analysis (demand.py) decides, per procedure,
whether Boogie inlines it (it may write something an obligation reads, or its
result is needed) or treats it as a contract.  A contract procedure loses
`{:inline 1}` and gets:

  * the modifies set of its body and callees;
  * a frame per memory region whose writes have a known extent
    (`ensures (forall a: ref :: <outside the written buffers> ==> R[a] == old(R)[a])`),
    and the same frame as a loop invariant at each loop head of it and of its
    inlined callees, against snapshot locals taken at entry;
  * restated preconditions for the parameters its obligations need public
    (`requires ($pK.dup == 0)` in step 2, `requires ($pK == $pK.shadow)` in step 3)
    and for the memory cells they read at a fixed offset from a parameter
    (`requires ($M.x.dup[$add.ref($pK, off)] == 0)`, or both runs' cells
    equal in step 3; off with --no-cell-requires);
  * with --ret-policy ensures, a public-return postcondition when only its
    result is needed (`ensures ($r.dup == 0)` / `($r == $r.shadow)`); by
    default (--ret-policy inline) such a procedure is inlined instead.

Its body stays as an `implementation`, so every obligation inside it is still
checked, once, under its preconditions.  The added clauses are marked
(`requires {:si}`, `ensures {:si}`, `assert {:frame_inv}`) so the round loop can
drop one that Boogie does not verify (rounds.py), as it drops bam's own loop
invariants.  A failed public-return postcondition (`ensures {:si_ret}`) instead
makes the pipeline redo the stage with that procedure inlined (--inline).

The rewrite is line-preserving, like incslice's `bpltool summarize`: the
contract goes on the declaration line, the `{` line becomes
`implementation <signature> {`, snapshot locals and frame invariants are
appended to existing lines.  Every original statement keeps its line number, so
the step-2 error lines still index decrypt-tmp.bpl (trans_bool_to_shadow).
"""
import argparse
import json
import os
import re
import shutil
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import demand                                    # noqa: E402
import contracts                                 # noqa: E402

ENTRY = re.compile(r"^procedure\s+(?:\{[^}]*\}\s*)*\{:entrypoint\}")
ATTRS = re.compile(r"^procedure\s+((?:\{[^}]*\}\s*)*)")


def find_entry(path):
    pat = re.compile(r"^procedure\s+((?:\{[^}]*\}\s*)*)([\w.$#]+)\(")
    for line in open(path, errors="ignore"):
        m = pat.match(line)
        if m and "{:entrypoint}" in m.group(1):
            return m.group(2)
    raise SystemExit("no {:entrypoint} procedure in " + path)


def paren_depth(s):
    return s.count("(") - s.count(")")


def signature(lines, decl):
    """(last line of the signature, `name(params) returns (outs)` text)"""
    text = ATTRS.sub("", lines[decl - 1].strip())
    last, depth = decl, paren_depth(text)
    while last < len(lines):
        nxt = lines[last].strip()
        if depth > 0 or nxt.startswith("returns"):
            text += " " + nxt
            depth += paren_depth(nxt)
            last += 1
            continue
        break
    return last, text.rstrip(";").strip()


def spec_lines(lines, sig_last, name):
    """(modifies lines, `{` line) between the signature and the body"""
    mods, brace = [], None
    for ln in range(sig_last + 1, min(len(lines), sig_last + 500) + 1):
        t = lines[ln - 1].strip()
        if t == "{":
            brace = ln
            break
        if t.startswith("modifies"):
            mods.append(ln)
            continue
        if t.startswith(("requires", "ensures", "free")) or not t or t.startswith("//"):
            continue
        raise SystemExit("unexpected line %d between %s's signature and its body: %s" % (ln, name, t))
    if brace is None:
        raise SystemExit("no body for " + name)
    return mods, brace


def decide(prod, a):
    fps = demand.Footprints(prod) ## a memory cell a procedure may write

    def analysis(seed):
        return demand.Analysis(prod, fps, seed=seed, ret_policy=a.ret_policy, force_inline=a.inline,
                               local_demand=not a.no_local_demand, requires_demand=not a.no_requires,
                               cell_requires=not a.no_cell_requires,
                               log=lambda m: None).run()
    an = analysis(set())
    if a.context_budget:
        # greedy, as selinline's --context-budget: give the procedures with the
        # most obligations their context (the whole call path from the entry
        # inlined) while the frame estimate stays within the budget
        est = demand.frame_count(prod, an.inline)
        cands = sorted((n for n in prod.live if prod.sites.get(n) and n not in an.inline),
                       key=lambda n: (-len(prod.sites[n]), n))
        for c in cands:
            if c in an.inline:
                continue
            path = {c} | demand.ancestors(prod, c)
            trial = analysis(an.inline | path)
            e2 = demand.frame_count(prod, trial.inline)
            if e2 <= a.context_budget:
                trial.why.update({k: v for k, v in an.why.items() if k not in trial.why})
                trial.why[c] = "context budget (%d sites)" % len(prod.sites[c])
                for q in path - {c}:
                    if q not in an.inline:
                        trial.why[q] = "context budget (on the path to %s)" % c
                an, est = trial, e2
    dec, why = an.decision()
    return fps, an, dec, why


def contract_text(prod, builder, an, n, a):
    """(requires, ensures, public-return ensures) of contract procedure n"""
    ens = [cl for _, cl in builder.ensures_text(n)]
    ret = []
    if a.ret_policy == "ensures" and "ret" in an.relevant_why.get(n, ()):
        for r in prod.ret_names[n]:
            tw = r + prod.suffix
            if r.endswith(prod.suffix) or tw not in prod.ret_names[n]:
                continue
            ret.append("(%s == 0)" % tw if prod.stage == "bool" else "(%s == %s)" % (r, tw))
    req = []
    if n in an.entry_demand and not a.no_requires:
        params = {x for x, _ in prod.P.procs[n].params}
        cells = [] if a.no_cell_requires else an.entry_demand[n][1] + an.entry_demand[n][2]
        for cell in demand.restated_cells(prod, cells):
            if prod.stage == "bool":
                cl = "(%s == 0)" % demand.cell_text(cell)
            else:
                reg, root, rng = cell
                if reg.endswith(".shadow"):
                    reg, root = reg[:-len(".shadow")], demand.twin_root(root)
                tw = (reg + ".shadow", demand.twin_root(root), rng)
                if not (demand.root_args(root) | demand.root_args(tw[1])) <= params \
                        or tw[0] not in prod.P.gvars:
                    continue
                cl = "(%s == %s)" % (demand.cell_text((reg, root, rng)), demand.cell_text(tw))
            if cl not in req:
                req.append(cl)
        for pn in sorted(an.entry_demand[n][0]):
            if prod.stage == "bool":
                if pn.endswith(".dup"):
                    req.append("(%s == 0)" % pn)
            else:
                base = pn[:-len(".shadow")] if pn.endswith(".shadow") else pn
                cl = "(%s == %s.shadow)" % (base, base)
                if cl not in req:
                    req.append(cl)
    return req, ens, ret


def rewrite(path, prod, builder, an, dec, a):
    lines = open(path, errors="ignore").read().split("\n")
    replace, append = {}, {}

    def add(ln, text):
        append.setdefault(ln, []).append(text)

    contract = sorted(n for n, v in dec.items() if v == "contract")
    summary = {}
    for n in contract:
        p = prod.P.procs[n]
        sig_last, sig = signature(lines, p.line)
        mods, brace = spec_lines(lines, sig_last, n)
        declared = set()
        for ln in mods:
            declared |= {v.strip() for v in lines[ln - 1].strip().rstrip(";")[len("modifies"):].split(",")
                         if v.strip()}
        modset = sorted((set(prod.mods.get(n, ())) | declared) & set(prod.P.gvars))
        req, ens, ret = contract_text(prod, builder, an, n, a)
        text = "procedure %s;" % sig
        if modset:
            text += " modifies %s;" % ", ".join(modset)
        text += "".join(" requires {:si} %s;" % q for q in req)
        text += "".join(" ensures {:si} %s;" % q for q in ens)
        text += "".join(" ensures {:si_ret} %s;" % q for q in ret)
        replace[p.line] = text
        for ln in range(p.line + 1, sig_last + 1):
            replace[ln] = "// selective-inline: signature folded onto the contract line"
        for ln in mods:
            replace[ln] = "// selective-inline: modifies folded onto the contract line"
        replace[brace] = "implementation %s {" % sig
        summary[n] = {"requires": req, "ensures": ens, "public_return": ret, "modifies": modset}

    # frame invariants at the loop heads of contract procedures and of the
    # procedures inlined into them
    instr, work = set(contract), list(contract)
    while work:
        n = work.pop()
        for c in prod.calls.get(n, ()):
            if dec.get(c) == "inline" and c not in instr:
                instr.add(c)
                work.append(c)
    n_inv = 0
    for n in sorted(instr):
        p = prod.P.procs[n]
        if not p.has_body or not prod.loop_headers.get(n):
            continue
        invs, snaps = builder.invariant_text(n)
        if not invs:
            continue
        sig_last, _ = signature(lines, p.line)
        _, brace = spec_lines(lines, sig_last, n)
        label = p.block_line[p.order[0]]
        before = label - 1
        while before > brace and not lines[before - 1].strip():
            before -= 1
        t = lines[before - 1].strip()
        if before != brace and not (t.startswith("var ") and t.endswith(";")):
            raise SystemExit("%s: no place for the snapshot assignments before line %d" % (n, label))
        add(brace, " ".join("var %s: %s;" % (contracts.snap_name(g), prod.P.gvars[g]) for g in sorted(snaps)))
        add(before, " ".join("%s := %s;" % (contracts.snap_name(g), g) for g in sorted(snaps)))
        for h in sorted(prod.loop_headers[n]):
            hl = p.block_line[h]
            if not lines[hl - 1].strip().endswith(":"):
                raise SystemExit("%s: line %d is not a block label" % (n, hl))
            for _, t in invs:
                add(hl, t)
                n_inv += 1
        summary.setdefault(n, {})["frame_invariants"] = [t for _, t in invs]

    out = []
    for i, line in enumerate(lines, 1):
        line = replace.get(i, line)
        if i in append:
            line = line.rstrip() + " " + " ".join(append[i])
        out.append(line)
    if len(out) != len(lines):
        raise SystemExit("rewrite is not line-preserving")
    return "\n".join(out), summary, n_inv


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("bpl")
    ap.add_argument("--save", help="keep a copy of the input here")
    ap.add_argument("--report", help="write the decision here (json)")
    ap.add_argument("--ret-policy", default="inline", choices=("inline", "ensures"),
                    help="a callee whose result is needed: inline it (default), or keep it a contract "
                         "with a public-return postcondition (promoted to inline by the pipeline if "
                         "that fails)")
    ap.add_argument("--no-local-demand", action="store_true",
                    help="obligations inside contract procedures do not pull their callees inline")
    ap.add_argument("--no-requires", action="store_true", help="no restated preconditions")
    ap.add_argument("--no-cell-requires", action="store_true",
                    help="restate parameters only, no memory cells")
    ap.add_argument("--inline", default="", help="comma list: force inline")
    ap.add_argument("--context-budget", type=int, default=0,
                    help="also inline the call paths to the procedures with the most obligations "
                         "while the frame estimate stays within this many frames (0 = off)")
    a = ap.parse_args()
    a.inline = [x for x in a.inline.split(",") if x]

    t0 = time.time()
    if a.save:
        shutil.copyfile(a.bpl, a.save)
    entry = find_entry(a.bpl)
    prod = demand.Product(a.bpl, entry)
    fps, an, dec, why = decide(prod, a)
    builder = contracts.FrameBuilder(prod, fps)
    text, summary, n_inv = rewrite(a.bpl, prod, builder, an, dec, a)
    with open(a.bpl, "w") as f:
        f.write(text)
    n_in = sum(1 for v in dec.values() if v == "inline")
    n_ct = sum(1 for v in dec.values() if v == "contract")
    frames = demand.frame_count(prod, an.inline)
    print("selective-inline %s (%s): %d inlined, %d contracts, %d frame invariants, frame estimate %d, %.1f s"
          % (os.path.basename(a.bpl), prod.stage, n_in, n_ct, n_inv, frames, time.time() - t0))
    if a.report:
        with open(a.report, "w") as f:
            json.dump({"program": os.path.basename(a.bpl), "stage": prod.stage, "entry": entry,
                       "seconds": round(time.time() - t0, 2), "frame_estimate": frames,
                       "procedures": {n: {"decision": dec[n], "why": why[n], **summary.get(n, {})}
                                      for n in sorted(dec)}}, f, indent=1)


if __name__ == "__main__":
    main()
