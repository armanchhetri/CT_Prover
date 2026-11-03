"""Demand analysis over a bam product program (step 2 `bool` or step 3 `shadow`).

Reuses ddquery's parser (`bpl.py`) and backward demand slicer (`slicer.py`) and
adds what the per-site decision needs:

  * the call graph, transitive modifies sets, the entry, the stage;
  * write footprints per procedure, inferred from the body (stores through
    pointers derived from parameters, plus the footprints of callees mapped
    through the call arguments), with lengths from `footprints.py`;
  * a multi-criterion slice (`DemandSlice`): every site of a procedure, the
    cells its callers demand after a call to it, and its demanded return values,
    all at once;
  * an interprocedural fixpoint (`analyse`) that propagates entry demand up to
    callers and exit demand down to callees until nothing changes;
  * the decision: a procedure is `inline` if some call to it is relevant in some
    slice (its result is demanded, or it may write a demanded cell), `contract`
    otherwise.

Nothing here affects soundness: the slice only decides what is inlined and what
the contracts protect.  A wrong decision costs precision (an alarm the baseline
would not report), never a missed alarm, because every de-inlined procedure is
still verified once and every contract clause is either checked by Boogie or
dropped.
"""
import os
import re
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:            # bpl.py and slicer.py are ddquery's, copied here
    sys.path.insert(0, HERE)

import bpl                                                   # noqa: E402
import slicer                                                # noqa: E402
from slicer import (Slice, Bases, CFG, UNKNOWN, cells_alias, cell_of, const_val,  # noqa: E402
                    control_deps, dropped_call, evars, is_trivial_assume, loads,
                    reach_from, reach_to)
import footprints as fpr                                     # noqa: E402


# --------------------------------------------------------------------------
# program wrapper
# --------------------------------------------------------------------------

HEAD = re.compile(r"^procedure\s+((?:\{[^}]*\}\s*)*)([\w.$]+)\(")


class Product:
    """A parsed product program plus the facts the decision needs."""

    def __init__(self, path, entry):
        self.path = path
        self.P = bpl.Program(path)
        self.entry = entry
        if entry not in self.P.procs:
            raise SystemExit("entry %s not found in %s" % (entry, path))
        self.consts = self.P.consts
        # stage: bam-7 (taint) programs carry `.dup` twins, bam-991 `.shadow`
        ent = self.P.procs[entry]
        names = [a for a, _ in ent.params]
        self.suffix = ".dup" if any(n.endswith(".dup") for n in names) else ".shadow"
        self.stage = "bool" if self.suffix == ".dup" else "shadow"
        self.regions = sorted(g for g in self.P.gvars if g.startswith("$M."))
        self.value_regions = [g for g in self.regions if not g.endswith(self.suffix)]
        self.declared_mods = self._declared_modifies()
        self.calls = {n: self._callees(p) for n, p in self.P.procs.items()}
        self.has_body = {n: p.has_body for n, p in self.P.procs.items()}
        self.mods = self._modsets()
        self.rev_topo = self._rev_topo()
        self.live = self._live()
        self.sites = {n: self._sites(p) for n, p in self.P.procs.items()}
        self.ret_names = {n: [a for a, _ in p.rets] for n, p in self.P.procs.items()}
        self.loop_headers = {n: loop_headers(p) for n, p in self.P.procs.items() if p.has_body}
        self.srcloc = self._srcloc()

    # -- text-level facts ----------------------------------------------------
    def _declared_modifies(self):
        """`modifies` clauses as written, per procedure (needed for bodiless ones)."""
        out = defaultdict(set)
        cur = None
        for line in open(self.path, errors="ignore"):
            m = HEAD.match(line)
            if m:
                cur = m.group(2)
                continue
            if line.startswith("implementation") or line.startswith("{"):
                cur = None
            if cur and line.startswith("modifies"):
                for v in line[len("modifies"):].strip().rstrip(";").split(","):
                    v = v.strip()
                    if v:
                        out[cur].add(v)
        return out

    def _srcloc(self):
        """line -> nearest preceding C location (file:line), like incslice."""
        pat = re.compile(r'sourceloc "([^"]+)", (\d+), \d+')
        res, cur = {}, None
        for i, line in enumerate(open(self.path, errors="ignore"), 1):
            m = pat.search(line)
            if m:
                cur = "%s:%s" % (os.path.basename(m.group(1)), m.group(2))
            res[i] = cur
        return res

    # -- call graph ----------------------------------------------------------
    def _callees(self, p):
        out = set()
        for b in p.order:
            for st in p.blocks[b]:
                if st[0] == "call":
                    out.add(st[3])
        return out

    def _modsets(self):
        direct = defaultdict(set)
        for n, p in self.P.procs.items():
            if not p.has_body:
                direct[n] |= self.declared_mods.get(n, set())
                continue
            for b in p.order:
                for st in p.blocks[b]:
                    if st[0] in ("assign", "call", "havoc"):
                        for l in st[2]:
                            if l in self.P.gvars:
                                direct[n].add(l)
        ms = {}

        def go(n, stack):
            if n in ms:
                return ms[n]
            if n in stack:
                return set(direct[n])
            stack.add(n)
            s = set(direct[n])
            for c in self.calls.get(n, ()):
                s |= go(c, stack)
            stack.discard(n)
            ms[n] = s
            return s
        for n in self.P.procs:
            go(n, set())
        return ms

    def _rev_topo(self):
        """callees before callers (cycles broken arbitrarily)."""
        seen, out = set(), []

        def go(n):
            if n in seen:
                return
            seen.add(n)
            for c in sorted(self.calls.get(n, ())):
                if c in self.P.procs:
                    go(c)
            out.append(n)
        for n in sorted(self.P.procs):
            go(n)
        return out

    def _live(self):
        seen, work = {self.entry}, [self.entry]
        while work:
            n = work.pop()
            for c in self.calls.get(n, ()):
                if c in self.P.procs and c not in seen:
                    seen.add(c)
                    work.append(c)
        return seen

    def _sites(self, p):
        """the CT obligations: asserts over $nondet that are not loop invariants."""
        out = []
        for b in p.order:
            for i, st in enumerate(p.blocks[b]):
                if st[0] != "assert":
                    continue
                if any("invariant" in a for a in st[3]):
                    continue
                if "$nondet" in evars(st[2], set()):
                    out.append((b, i))
        return out

    # -- parameter positions ---------------------------------------------------
    def cindex(self, name):
        """C position of a Boogie parameter name ($p3, $i3.dup, $p3.shadow)."""
        m = re.match(r"^\$[pi](\d+)(\.dup|\.shadow)?$", name)
        return (int(m.group(1)), bool(m.group(2))) if m else (None, None)

    def param_by_c(self, proc, k, twin=False):
        for a, _ in self.P.procs[proc].params:
            ci, tw = self.cindex(a)
            if ci == k and tw == twin:
                return a
        return None


def fast_control_deps(cfg, exits):
    """block -> set of branch blocks it is control dependent on.

    Same result as slicer.control_deps, but the immediate postdominators come
    from the Cooper-Harvey-Kennedy iteration on the reverse graph instead of
    the quadratic set fixpoint, which does not finish on 1000-block bodies."""
    EXIT = "$EXIT"
    nodes = list(cfg.order)
    succ = {b: list(cfg.succs(b)) for b in nodes}
    for x in exits:
        succ[x] = succ[x] + [EXIT]
    succ[EXIT] = []
    pred = defaultdict(list)
    for b, ss in succ.items():
        for s in ss:
            pred[s].append(b)
    # postorder of the reverse graph from EXIT (edges: node -> its CFG successors)
    post, seen = [], set()
    stack = [(EXIT, iter(pred[EXIT]))]
    seen.add(EXIT)
    while stack:
        b, it = stack[-1]
        nxt = next(it, None)
        if nxt is None:
            post.append(b)
            stack.pop()
        elif nxt not in seen:
            seen.add(nxt)
            stack.append((nxt, iter(pred[nxt])))
    num = {b: i for i, b in enumerate(post)}          # higher = earlier in RPO
    ipdom = {EXIT: EXIT}
    rpo = [b for b in reversed(post) if b != EXIT]

    def intersect(a, b):
        while a != b:
            while num[a] < num[b]:
                a = ipdom[a]
            while num[b] < num[a]:
                b = ipdom[b]
        return a
    changed = True
    while changed:
        changed = False
        for b in rpo:
            cand = None
            for s in succ[b]:
                if s in ipdom:
                    cand = s if cand is None else intersect(s, cand)
            if cand is not None and ipdom.get(b) != cand:
                ipdom[b] = cand
                changed = True
    cd = defaultdict(set)
    for x in nodes:
        ss = succ[x]
        if len(ss) < 2:
            continue
        for s in ss:
            y = s
            while y != ipdom.get(x) and y != EXIT and y is not None and y in ipdom:
                cd[y].add(x)
                y = ipdom.get(y)
    return cd


def loop_headers(p):
    """labels that are targets of back edges (DFS from the entry block)."""
    if not p.order:
        return set()
    entry = p.order[0]
    color, heads = {}, set()
    stack = [(entry, iter(p.succs(entry)))]
    color[entry] = 1
    while stack:
        b, it = stack[-1]
        nxt = next(it, None)
        if nxt is None:
            color[b] = 2
            stack.pop()
            continue
        c = color.get(nxt, 0)
        if c == 1:
            heads.add(nxt)
        elif c == 0:
            color[nxt] = 1
            stack.append((nxt, iter(p.succs(nxt))))
    return heads


# --------------------------------------------------------------------------
# pointer roots in a shadow product
# --------------------------------------------------------------------------

SHADOW = ".shadow"


class TwinBases(Bases):
    """ddquery's Bases, aware of the copies bam writes in a shadow product.

    Where a value is the same in both runs, bam-5 writes `$x.shadow := $x`
    (step 1 did not mark it tainted) and process_mark writes `$x := $x.shadow`
    (step 2 proved it public).  Such a copy is a second definition of the
    variable whose root names the other run's buffer (`$p0` for `$p22.shadow`),
    so Bases would see two different roots and give up.  Here a copy is left
    out when the variable has other definitions, and otherwise stands for the
    twin of the other variable's root.  A bool product has no such copies."""

    def __init__(self, proc, consts):
        super().__init__(proc, consts)
        self.params = {a for a, _ in proc.params}
        self.copy_of = {}
        for v, ds in list(self.defs.items()):
            t = twin(v)
            rest = [d for d in ds if not (d[0] == "e" and d[1] == ("var", t))]
            if len(rest) == len(ds):
                continue
            if rest:
                self.defs[v] = rest
            else:
                self.copy_of[v] = t

    def twin_root(self, root, shadow):
        """the root of the other run's copy: in the `.shadow` run if `shadow`"""
        if root is UNKNOWN:
            return root
        if root[0] == "arg":
            base = root[1][:-len(SHADOW)] if root[1].endswith(SHADOW) else root[1]
            name = base + SHADOW if shadow else base
            return ("arg", name) if name in self.params else UNKNOWN
        if root[0] == "deref":
            base = root[1][:-len(SHADOW)] if root[1].endswith(SHADOW) else root[1]
            inner = self.twin_root(root[2], shadow)
            if inner is UNKNOWN:
                return UNKNOWN
            return ("deref", base + SHADOW if shadow else base, inner, root[3])
        return root                         # fresh, const, null: one object for both runs

    def of_var(self, v, depth=0):
        if v not in self.copy_of or v in self.memo:
            return super().of_var(v, depth)
        self.memo[v] = (UNKNOWN, None)      # cycle guard
        root, off = super().of_var(self.copy_of[v], depth + 1)
        root = self.twin_root(root, v.endswith(SHADOW))
        r = (root, off if root is not UNKNOWN else None)
        self.memo[v] = r
        return r


def twin(v):
    return v[:-len(SHADOW)] if v.endswith(SHADOW) else v + SHADOW


# --------------------------------------------------------------------------
# cells in callee terms -> caller terms (from ddquery/build.py)
# --------------------------------------------------------------------------

def subst_cell(cell, argmap):
    reg, root, rng = cell

    def sr(root):
        if root is None:
            return (None, None)
        if root[0] == "arg":
            return argmap.get(root[1], (None, None))
        if root[0] == "deref":
            r2, o2 = sr(root[2])
            if r2 is None:
                return (None, None)
            off = None if (o2 is None or root[3] is None) else o2 + root[3]
            return (("deref", root[1], r2, off), 0)
        return (root, 0)
    nr, off = sr(root)
    if nr is None:
        return (reg, None, None)
    nrng = None if (rng is None or off is None) else (rng[0] + off, rng[1] + off)
    return (reg, nr, nrng)


def argmap_of(prod, caller_bases, callee, st):
    """callee parameter name -> (root, offset) of the actual argument in the caller."""
    params = prod.P.procs[callee].params
    out = {}
    for (pn, _), a in zip(params, st[4]):
        out[pn] = caller_bases.of_expr(a)
    return out


# --------------------------------------------------------------------------
# write footprints
# --------------------------------------------------------------------------

MEM_MODELS = ("$memcpy.i8", "$memset.i8")


def deinterleave(args):
    """product-program memcpy/memset arguments: copy 0 and copy 1 (twins)."""
    return args[0::2], args[1::2]


class Footprints:
    """(region, root, range) cells each procedure may write, in its own terms.

    Roots are ("arg", param) for a pointer parameter, ("deref", preg, root, off)
    for a pointer loaded from memory, ("fresh", line) for memory the procedure
    allocates itself (invisible to callers, dropped), None for unknown.
    """

    def __init__(self, prod):
        self.prod = prod
        self.cells = {}         # proc -> list of cells
        self.unknown = {}       # proc -> set of regions with an unknown-rooted write
        self.bases = {}
        for n in prod.rev_topo:
            self._infer(n, set())

    def _infer(self, n, stack):
        if n in self.cells:
            return
        prod = self.prod
        p = prod.P.procs.get(n)
        if p is None or not p.has_body:
            regs = [r for r in prod.declared_mods.get(n, ()) if r.startswith("$M.")]
            self.cells[n] = [(r, UNKNOWN, None) for r in regs]
            self.unknown[n] = set(regs)
            return
        if n in stack:                       # recursion: give up on this one
            regs = [r for r in prod.mods.get(n, ()) if r.startswith("$M.")]
            self.cells[n] = [(r, UNKNOWN, None) for r in regs]
            self.unknown[n] = set(regs)
            return
        stack.add(n)
        b = TwinBases(p, prod.consts)
        self.bases[n] = b
        out, unk = [], set()

        def add(reg, root, rng):
            if root is not None and root[0] == "fresh":
                return
            if root is None:
                unk.add(reg)
                out.append((reg, None, None))
            else:
                out.append((reg, root, rng))

        for blk in p.order:
            for st in p.blocks[blk]:
                if st[0] == "assign":
                    for l, r in zip(st[2], st[3]):
                        if not l.startswith("$M."):
                            continue
                        if r[0] == "app" and r[1].startswith("$store."):
                            root, off = b.of_expr(r[2][1])
                            w = _store_width(r[1])
                            add(l, root, None if off is None else (off, off + w))
                        else:
                            add(l, None, None)
                elif st[0] == "havoc":
                    for v in st[2]:
                        if v.startswith("$M."):
                            add(v, None, None)
                elif st[0] == "call":
                    c = st[3]
                    if dropped_call(c):
                        continue
                    if c in MEM_MODELS:
                        a0, a1 = deinterleave(st[4])
                        dst = a0[2] if c == "$memcpy.i8" else a0[1]
                        ln = a0[4] if c == "$memcpy.i8" else a0[3]
                        nconst = const_val(ln, prod.consts)
                        root, off = b.of_expr(dst)
                        rng = None if (nconst is None or off is None) else (off, off + nconst)
                        for l in st[2]:
                            add(l, root, rng)
                        continue
                    if c not in prod.P.procs:
                        continue
                    self._infer(c, stack)
                    am = argmap_of(prod, b, c, st)
                    for cell in self.cells[c]:
                        reg, root, rng = subst_cell(cell, am)
                        add(reg, root, rng)
        stack.discard(n)
        self.cells[n] = out
        self.unknown[n] = unk

    def writes_in(self, n, reg):
        return [c for c in self.cells.get(n, ()) if c[0] == reg]


def _store_width(f):
    """bytes written by $store.iN / $store.ref."""
    t = f.split(".")[1]
    if t == "ref":
        return 8
    m = re.match(r"i(\d+)$", t)
    return max(1, int(m.group(1)) // 8) if m else 8


# --------------------------------------------------------------------------
# the multi-criterion slice
# --------------------------------------------------------------------------

class DemandSlice(Slice):
    """ddquery's slice with several criteria: the procedure's own sites, the
    cells demanded at its exit (in its own terms) and its demanded return
    values.  `table(sl, st)` answers for every call as in ddquery."""

    def __init__(self, proc, consts, criteria, table, exit_cells=(), ret_demand=(), bases=None,
                 pre_demand=(), pre_cells=None):
        self.p, self.consts, self.table = proc, consts, table
        # cells (in this procedure's terms) that the restated preconditions of
        # a contract callee read, per call.  A weak demand: carried back to the
        # entry (so this procedure's own contract restates them) but never
        # makes a write relevant; an overwritten cell only fails the requires
        self.pre_cells = dict(pre_cells or {})
        self.criteria = list(criteria)
        self.exit_cells = list(exit_cells)
        self.ret_demand = set(ret_demand)
        # variables demanded by the restated preconditions of contract callees
        # (the arguments at those calls); demanded from the start like returns
        self.pre_demand = set(pre_demand)
        self.crit_reads = []
        self.stop_after = False
        self.modsets = {}
        self.bases = bases if bases is not None else TwinBases(proc, consts)
        self.cfg = CFG(proc)
        self.cut_edges = []
        self.cb, self.ci = self.criteria[0] if self.criteria else (None, None)
        self._cut_multi()
        self._fact_consts()
        self.rel = set()
        self.fact_sites = {}
        self.rel_branch = set()
        self.why = {}
        self.demanded = set(self.ret_demand) | self.pre_demand
        self.dem_after = {}
        self.weak_in = {}
        self._run_multi()

    def _cut_multi(self):
        cfg = self.cfg
        targets = {b for b, _ in self.criteria} | {b for b, _ in self.pre_cells}
        if self.pre_demand:
            # the calls whose arguments the restated preconditions of contract
            # callees mention: kept even when nothing else in this procedure is
            for b in cfg.order:
                for st in cfg.blocks[b]:
                    if st[0] == "call" and any(evars(a, set()) & self.pre_demand for a in st[4]):
                        targets.add(b)
        want_exit = bool(self.exit_cells or self.ret_demand)
        rets = [b for b in cfg.order if cfg.blocks[b] and cfg.blocks[b][-1][0] == "return"]
        if want_exit:
            targets |= set(rets)
        live = reach_to(cfg, list(targets)) & reach_from(cfg, cfg.entry) if targets else set()
        self.lost = set()
        for b in list(cfg.order):
            if b not in live:
                del cfg.blocks[b]
                continue
            st = cfg.blocks[b][-1]
            if st[0] == "goto":
                keep = [t for t in st[2] if t in live]
                if len(keep) != len(st[2]):
                    self.cut_edges.append((b, [t for t in st[2] if t not in live]))
                    self.lost.add(b)
                if keep:
                    cfg.blocks[b][-1] = ("goto", st[1], keep)
                else:
                    cfg.blocks[b][-1:] = [("assume", st[1], ("bool", False), []),
                                          ("return", st[1])]
            elif st[0] == "return" and not want_exit and b not in targets:
                cfg.blocks[b][-1:] = [("assume", st[1], ("bool", False), []),
                                      ("return", st[1])]
        cfg.order = [b for b in cfg.order if b in cfg.blocks]

    def _run_multi(self):
        cfg = self.cfg
        if not cfg.order:
            self.dem_in = {}
            return
        for c in self.criteria:
            if c[0] in cfg.blocks:
                self.rel.add(c)
                self.why[c] = "site"
        exits = [b for b in cfg.order if not cfg.succs(b)]
        self.cd = fast_control_deps(cfg, exits)
        while True:
            before = (len(self.rel), len(self.rel_branch), len(self.demanded))
            self._close_vars()
            self._close_mem()
            self._close_ctrl()
            if (len(self.rel), len(self.rel_branch), len(self.demanded)) == before:
                break

    def _close_mem(self):
        cfg = self.cfg
        pr = cfg.preds()
        dem_in = {b: set() for b in cfg.order}
        work = list(cfg.order)
        exit_cells = set(self.exit_cells)
        while work:
            b = work.pop()
            out = set()
            for s in cfg.succs(b):
                out |= dem_in[s]
            cur = set(out)
            for i in range(len(cfg.blocks[b]) - 1, -1, -1):
                st = cfg.blocks[b][i]
                key = (b, i)
                if st[0] == "return":
                    cur |= exit_cells
                self.dem_after[key] = set(cur)
                if key not in self.rel:
                    ws = self.mem_writes(st)
                    if ws and any(cells_alias(w, c) for w in ws for c in cur):
                        self._mark(key, "may write a demanded cell")
                        if key in self.fact_sites and st[0] == "call":
                            del self.fact_sites[key]
                if key in self.rel and key not in self.fact_sites:
                    cur |= set(self.mem_reads(st))
            if cur != dem_in[b]:
                dem_in[b] = cur
                for p in pr[b]:
                    if p not in work:
                        work.append(p)
        self.dem_in = dem_in
        self.weak_in = self._weak_cells() if self.pre_cells else {}

    def _weak_cells(self):
        """the pre_cells demanded at each block entry (no statement kills them)"""
        cfg = self.cfg
        pr = cfg.preds()
        weak = {b: set() for b in cfg.order}
        work = list(cfg.order)
        while work:
            b = work.pop()
            cur = set()
            for s in cfg.succs(b):
                cur |= weak[s]
            for i in range(len(cfg.blocks[b])):
                cur |= set(self.pre_cells.get((b, i), ()))
            if cur != weak[b]:
                weak[b] = cur
                for p in pr[b]:
                    if p not in work:
                        work.append(p)
        return weak

    # product-program memcpy/memset take both copies' maps and arguments
    def mem_reads(self, st):
        if st[0] == "call" and st[3] in MEM_MODELS:
            b = self.bases
            out = []
            a0, _ = deinterleave(st[4])
            if st[3] == "$memcpy.i8":
                ln = const_val(a0[4], self.consts)
                root, off = b.of_expr(a0[3])
                rng = None if (ln is None or off is None) else (off, off + ln)
                for reg in st[4][2][1], st[4][3][1]:
                    out.append((reg, root, rng))
            for a in a0:
                for reg, ad in loads(a, []):
                    out.append(cell_of(b, reg, ad))
            return out
        return Slice.mem_reads(self, st)

    def mem_writes(self, st):
        if st[0] == "call" and st[3] in MEM_MODELS:
            b = self.bases
            a0, _ = deinterleave(st[4])
            dst = a0[2] if st[3] == "$memcpy.i8" else a0[1]
            ln = a0[4] if st[3] == "$memcpy.i8" else a0[3]
            n = const_val(ln, self.consts)
            root, off = b.of_expr(dst)
            rng = None if (n is None or off is None) else (off, off + n)
            return [(l, root, rng) for l in st[2]]
        return Slice.mem_writes(self, st)

    def entry_demand(self):
        params = {a for a, _ in self.p.params} & self.demanded
        def keep(cs):
            return [c for c in cs if c[1] is not UNKNOWN and c[1][0] in ("arg", "deref")]
        cells = keep(self.dem_in.get(self.cfg.entry, ()))
        weak = [c for c in keep(self.weak_in.get(self.cfg.entry, ())) if c not in cells]
        return params, cells, weak


# --------------------------------------------------------------------------
# the interprocedural fixpoint
# --------------------------------------------------------------------------

class Table:
    """What the slicer may assume about a call: its reads (the callee's entry
    demand so far, mapped to the caller) and its writes (the footprint)."""

    def __init__(self, prod, fps, entry_demand):
        self.prod, self.fps, self.entry_demand = prod, fps, entry_demand

    def __call__(self, sl, st):
        c = st[3]
        prod = self.prod
        if c not in prod.P.procs:
            return {"mode": "keep", "reads_cells": [], "writes_cells": []}
        am = argmap_of(prod, sl.bases, c, st)
        writes = [subst_cell(cell, am) for cell in self.fps.cells.get(c, ())]
        reads = []
        ed = self.entry_demand.get(c)
        if ed:
            reads = [subst_cell(cell, am) for cell in ed[1]]
        return {"mode": "keep", "reads_cells": reads, "writes_cells": writes}


class Analysis:
    """The inline set I and the demand it induces, to a fixpoint.

    Sites in a procedure of I get their context: every call to it is a
    criterion of the caller's slice, so the caller must keep (inline or frame)
    whatever produces what those sites read.  Sites in a contract procedure are
    checked once, inside its implementation, with the restated preconditions;
    they create demand inside that procedure only.  I grows by the callees whose
    calls are relevant (they may write a demanded cell, or their result is
    demanded under ret_policy 'inline') until nothing changes.
    """

    def __init__(self, prod, fps, seed=(), ret_policy="inline", force_inline=(),
                 force_contract=(), max_iter=8, log=print, entry_sites=True, local_demand=True,
                 requires_demand=True, cell_requires=True):
        self.prod, self.fps, self.log = prod, fps, log
        self.ret_policy = ret_policy
        # whether the sites of a contract procedure create demand inside its body
        # (pulling the callees that write what they read into the inline set)
        self.local_demand = local_demand
        # a contract callee's restated preconditions are checked at its calls, so
        # the arguments they mention are demanded in the caller (the caller's own
        # contract then restates what discharges them, up to the entry)
        self.requires_demand = requires_demand
        # whether contracts restate memory cells too (restated_cells)
        self.cell_requires = cell_requires
        # whether the entry's own sites create demand (they are always checked;
        # without demand their inputs may be havocked by contracts)
        self.entry_sites = entry_sites
        self.force_inline = set(force_inline)
        self.force_contract = set(force_contract)
        self.inline = {prod.entry} | set(seed) | self.force_inline
        self.inline |= {n for n, p in prod.P.procs.items() if p.has_body and n.startswith("$")}
        self.inline -= self.force_contract - {prod.entry}
        self.max_iter = max_iter
        self.why = {}
        self._reset()

    def _reset(self):
        self.exit_cells = defaultdict(set)      # callee -> cells (callee terms)
        self.ret_demand = defaultdict(set)      # callee -> ret var names
        self.entry_demand = {}                  # proc -> (params, cells, weak cells)
        self.slices = {}
        self.relevant_calls = defaultdict(set)  # callee -> {(caller, line)}
        self.relevant_why = defaultdict(set)    # callee -> {"ret", "write", "ctx"}

    def ctx_targets(self):
        """inlined procedures that contain a site, themselves or in an inlined callee."""
        out = {}
        for n in self.prod.rev_topo:
            if n not in self.inline:
                out[n] = False
                continue
            own = bool(self.prod.sites.get(n)) and (n != self.prod.entry or self.entry_sites)
            out[n] = own or any(out.get(c, False) for c in self.prod.calls.get(n, ()))
        return out

    def run(self):
        for outer in range(20):
            self._reset()
            self._demand_passes()
            grow = set()
            for c, kinds in self.relevant_why.items():
                if c in self.inline or c in self.force_contract:
                    continue
                if "write" in kinds or ("ret" in kinds and self.ret_policy == "inline"):
                    grow.add(c)
                    callers = sorted({x for x, _ in self.relevant_calls[c]})
                    self.why[c] = ("may write a demanded cell" if "write" in kinds
                                   else "result demanded") + " (called from %s)" % ", ".join(callers[:4])
            if not grow:
                break
            self.inline |= grow
            self.log("inline set: +%d (%s%s)" % (len(grow), ", ".join(sorted(grow)[:6]),
                                                 ", ..." if len(grow) > 6 else ""))
        return self

    def _demand_passes(self):
        prod, fps = self.prod, self.fps
        # callers read a callee's entry demand only when the callee is inlined
        ed_view = _InlineView(self.entry_demand, self.inline)
        table = Table(prod, fps, ed_view)
        ctx_t = self.ctx_targets()
        last_sig = {}
        for it in range(self.max_iter):
            changed = False
            for n in prod.rev_topo:
                p = prod.P.procs[n]
                if not p.has_body or n not in prod.live:
                    continue
                callee_keys = tuple(sorted((c, repr(self.entry_demand.get(c)) if c in self.inline
                                            else repr((sorted(self.entry_demand[c][0]),
                                                       restated_cells(prod, self.entry_demand[c][1]
                                                                      + self.entry_demand[c][2])))
                                            if self.requires_demand
                                            else repr(sorted(self.entry_demand[c][0])))
                                           for c in prod.calls.get(n, ())
                                           if c in self.entry_demand))
                sig = (frozenset(self.exit_cells.get(n, ())), frozenset(self.ret_demand.get(n, ())),
                       callee_keys)
                if last_sig.get(n) == sig:
                    continue
                last_sig[n] = sig
                # a contract procedure's own sites are always sliced (the slice
                # gives the parameters its restated preconditions mention); with
                # local_demand off that slice does not grow the inline set
                propagate = (n == prod.entry) or (n in self.inline) or self.local_demand
                if n == prod.entry:
                    crit = list(prod.sites[n]) if self.entry_sites else []
                else:
                    crit = list(prod.sites[n])
                ctx_calls = set()
                for b in p.order:
                    for i, st in enumerate(p.blocks[b]):
                        if st[0] == "call" and st[3] in prod.P.procs and not dropped_call(st[3]) \
                                and st[3] not in MEM_MODELS and ctx_t.get(st[3]):
                            ctx_calls.add((b, i))
                crit += sorted(ctx_calls)
                ex = self.exit_cells.get(n, set())
                rd = self.ret_demand.get(n, set())
                pre = self._requires_demand(p) if self.requires_demand else set()
                pcells = (self._requires_cells(p, fps.bases.get(n))
                          if self.requires_demand and self.cell_requires else {})
                if not crit and not ex and not rd and not pre and not pcells:
                    continue
                sl = DemandSlice(p, prod.consts, crit, table, exit_cells=ex, ret_demand=rd,
                                 bases=fps.bases.get(n), pre_demand=pre, pre_cells=pcells)
                self.slices[n] = sl
                ed = sl.entry_demand()
                key = (frozenset(ed[0]), frozenset(ed[1]), frozenset(ed[2]))
                old = self.entry_demand.get(n)
                if old is None or (frozenset(old[0]), frozenset(old[1]), frozenset(old[2])) != key:
                    self.entry_demand[n] = ed
                    changed = True
                for (b, i), why in sl.why.items():
                    if not propagate:
                        break
                    st = sl.cfg.blocks[b][i] if b in sl.cfg.blocks else None
                    if st is None or st[0] != "call":
                        continue
                    c = st[3]
                    if c not in prod.P.procs or dropped_call(c) or c in MEM_MODELS:
                        continue
                    self.relevant_calls[c].add((n, st[1]))
                    after = sl.dem_after.get((b, i), set())
                    if (b, i) in ctx_calls:
                        self.relevant_why[c].add("ctx")
                        ws = sl.mem_writes(st)
                        if ws and any(cells_alias(w, d) for w in ws for d in after):
                            self.relevant_why[c].add("write")
                    else:
                        self.relevant_why[c].add("write" if why.startswith("may write") else "ret")
                    rets = prod.ret_names[c]
                    for k, l in enumerate(st[2]):
                        if l in sl.demanded and k < len(rets) and rets[k] not in self.ret_demand[c]:
                            self.ret_demand[c].add(rets[k])
                            changed = True
                    am = argmap_of(prod, sl.bases, c, st)
                    for cell in fps.cells.get(c, ()):
                        mapped = subst_cell(cell, am)
                        if any(cells_alias(mapped, d) for d in after):
                            if cell not in self.exit_cells[c]:
                                self.exit_cells[c].add(cell)
                                changed = True
            if not changed:
                break
        self.log("demand: %d passes, %d procedures sliced, %d inlined"
                 % (it + 1, len(self.slices), len(self.inline)))

    def _requires_cells(self, p, bases):
        """{call key: cells in p's terms} that the restated memory preconditions
        of the contract callees of `p` read (see restated_cells), mapped
        through the call arguments."""
        prod = self.prod
        out = {}
        if bases is None:
            return out
        for b in p.order:
            for i, st in enumerate(p.blocks[b]):
                if st[0] != "call":
                    continue
                c = st[3]
                if c not in prod.P.procs or c in self.inline or dropped_call(c) or c in MEM_MODELS:
                    continue
                ed = self.entry_demand.get(c)
                if not ed:
                    continue
                cells = restated_cells(prod, ed[1] + ed[2])
                if not cells:
                    continue
                am = argmap_of(prod, bases, c, st)
                mapped = [m for m in (subst_cell(cell, am) for cell in cells) if m[1] is not None]
                if mapped:
                    out[(b, i)] = mapped
        return out

    def _requires_demand(self, p):
        """Variables of the arguments that the restated preconditions of the
        contract callees of `p` mention: for a demanded callee parameter twin
        `$pK.dup` the K-th argument (step 2); for a demanded `$pK` or
        `$pK.shadow` both copies' arguments (step 3), as selinline restates them."""
        prod = self.prod
        out = set()
        for b in p.order:
            for st in p.blocks[b]:
                if st[0] != "call":
                    continue
                c = st[3]
                if c not in prod.P.procs or c in self.inline or dropped_call(c) or c in MEM_MODELS:
                    continue
                ed = self.entry_demand.get(c)
                if not ed or not ed[0]:
                    continue
                params = [a for a, _ in prod.P.procs[c].params]
                want = set()
                for pn in ed[0]:
                    if prod.stage == "bool":
                        if pn.endswith(".dup"):
                            want.add(pn)
                    else:
                        base = pn[:-len(".shadow")] if pn.endswith(".shadow") else pn
                        want.add(base)
                        want.add(base + ".shadow")
                for k, pn in enumerate(params):
                    if pn in want and k < len(st[4]):
                        evars(st[4][k], out)
        return {v for v in out if not v.startswith(slicer.NONVARS)}

    def decision(self):
        prod = self.prod
        out, why = {}, {}
        for n, p in prod.P.procs.items():
            if not p.has_body or n == prod.entry or n not in prod.live:
                continue
            if n in self.inline:
                out[n] = "inline"
                why[n] = ("memory model" if n.startswith("$") else
                          "forced" if n in self.force_inline else
                          self.why.get(n, "seed"))
            else:
                kinds = self.relevant_why.get(n, set())
                out[n] = "contract"
                why[n] = ("forced" if n in self.force_contract else
                          "result demanded, public-return postcondition" if "ret" in kinds else
                          "no relevant call")
        return out, why


def restated_cells(prod, cells):
    """The entry-demand cells a contract restates as a precondition: a single
    cell at a known offset from a parameter (or from a pointer loaded through
    one), in a taint map `$M.x.dup` (step 2) or in either run's map (step 3)."""
    out = []
    for reg, root, rng in cells:
        if root is UNKNOWN or root is None or rng is None or rng[1] - rng[0] != 1:
            continue
        if prod.stage == "bool" and not reg.endswith(".dup"):
            continue
        if root_text(root) is None:
            continue
        out.append((reg, root, rng))
        if prod.stage == "shadow":
            # the clause equates both runs' cells: both are read
            tw = (twin(reg), twin_root(root), rng)
            out.append(tw)
    return sorted(set(out), key=repr)


def root_args(root):
    """the parameters a root's address is computed from"""
    if root[0] == "arg":
        return {root[1]}
    if root[0] == "deref":
        return root_args(root[2])
    return set()


def root_text(root):
    """the address a root stands for, as Boogie text; None if not expressible"""
    if root[0] == "arg":
        return root[1]
    if root[0] == "deref" and root[3] is not None:
        inner = root_text(root[2])
        return None if inner is None else "%s[$add.ref(%s, %d)]" % (root[1], inner, root[3])
    return None


def cell_text(cell):
    reg, root, rng = cell
    return "%s[$add.ref(%s, %d)]" % (reg, root_text(root), rng[0])


def twin_root(root):
    """the other run's copy of a root in a shadow product"""
    if root[0] == "arg":
        return ("arg", twin(root[1]))
    if root[0] == "deref":
        return ("deref", twin(root[1]), twin_root(root[2]), root[3])
    return root


class _InlineView:
    """entry_demand restricted to inlined procedures (dict-like)."""

    def __init__(self, ed, inline):
        self.ed, self.inline = ed, inline

    def get(self, c, default=None):
        return self.ed.get(c, default) if c in self.inline else default


def frame_count(prod, inline):
    """Inlined frames Boogie will build: the entry's expansion where every
    inlined callee is copied per call site, plus one expansion per contract
    procedure (verified once).  Mirrors bpltool's FrameSize."""
    memo = {}

    def size(n, stack):
        if n in memo:
            return memo[n]
        if n in stack:
            return 1
        stack.add(n)
        p = prod.P.procs.get(n)
        total = 1
        if p is not None and p.has_body:
            for b in p.order:
                for st in p.blocks[b]:
                    if st[0] == "call" and st[3] in prod.P.procs and prod.P.procs[st[3]].has_body \
                            and st[3] in inline and not dropped_call(st[3]):
                        total += size(st[3], stack)
        stack.discard(n)
        memo[n] = total
        return total
    total = size(prod.entry, set())
    for n in prod.live:
        if n not in inline and n != prod.entry and prod.P.procs[n].has_body:
            total += size(n, set())
    return total


def ancestors(prod, q):
    rev = defaultdict(set)
    for n, cs in prod.calls.items():
        for c in cs:
            rev[c].add(n)
    seen, work = set(), [q]
    while work:
        x = work.pop()
        for p in rev.get(x, ()):
            if p not in seen:
                seen.add(p)
                work.append(p)
    return seen
