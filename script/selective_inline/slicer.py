"""Backward demand selection over one SMACK procedure.

Four rules, applied to a fixpoint:

  assignment   x := e        relevant if x is demanded; demands the variables of e
  memory load  $load(M, p)   demands the cell (M, base(p)); every store or call
                             that may write that cell earlier on a path becomes relevant
  call         x := f(...)   relevant if x is demanded or f may write a demanded
                             cell; then either kept (its reads become demanded) or,
                             if only x is demanded and a proven fact gives x,
                             replaced by that value
  control      goto          a branch is relevant if a relevant statement is
                             control dependent on it; its edge conditions (the
                             `assume` at the head of each successor) are kept

Before that, every edge into a block that cannot reach the criterion is cut,
and the condition on the remaining edge is kept: that is Reach.

Memory cells are (region, root, range).  Roots: ("fresh", line) for an
$alloc in this procedure, ("arg", name) for a parameter, ("deref", cell) for a
pointer loaded from memory, None for unknown.  Two roots may alias if they
are equal or one is unknown; a fresh object aliases nothing else; two deref
roots alias only if their pointer cells may alias (distinct mpi objects own
disjoint limb buffers: the wrapper's input buffers are disjoint by assumption,
every other buffer comes from calloc).
"""
from collections import defaultdict

from bpl import Proc

# --------------------------------------------------------------------------
# helpers on expressions
# --------------------------------------------------------------------------


def evars(e, out):
    k = e[0]
    if k == "var":
        out.add(e[1])
    elif k == "app":
        for a in e[2]:
            evars(a, out)
    elif k == "bin":
        evars(e[2], out)
        evars(e[3], out)
    elif k in ("not", "neg"):
        evars(e[1], out)
    elif k == "ite":
        for a in e[1:]:
            evars(a, out)
    return out


def loads(e, out):
    """[(region, address expr)] for every $load in e."""
    k = e[0]
    if k == "app":
        if e[1].startswith("$load."):
            out.append((e[2][0][1], e[2][1]))
        for a in e[2]:
            loads(a, out)
    elif k == "bin":
        loads(e[2], out)
        loads(e[3], out)
    elif k in ("not", "neg"):
        loads(e[1], out)
    elif k == "ite":
        for a in e[1:]:
            loads(a, out)
    return out


def const_val(e, consts=None):
    k = e[0]
    if k == "int":
        return e[1]
    if k == "var" and consts and e[1] in consts:
        return const_val(consts[e[1]], consts)
    if k == "app" and len(e[2]) == 2:
        a, b = const_val(e[2][0], consts), const_val(e[2][1], consts)
        if a is None or b is None:
            return None
        op = e[1].split(".")[0]
        if op == "$add":
            return a + b
        if op == "$sub":
            return a - b
        if op == "$mul":
            return a * b
    return None


def is_trivial_assume(st):
    return st[0] == "assume" and st[2] == ("bool", True)


DROP_CALLS = ("llvm.dbg.", "boogie_si_record", "__SMACK_value", "public_in",
              "corral_atomic", "__VERIFIER_atomic", "__SMACK_values",
              "$initialize")      # sets $CurrAddr; main sets up the allocator instead
NONVARS = ("$M.", "$exn", "$CurrAddr")


def dropped_call(name):
    return any(name.startswith(p) for p in DROP_CALLS)


# --------------------------------------------------------------------------
# CFG
# --------------------------------------------------------------------------


class CFG:
    def __init__(self, proc):
        self.p = proc
        self.blocks = {b: list(proc.blocks[b]) for b in proc.order}
        self.order = list(proc.order)
        self.entry = self.order[0]

    def succs(self, b):
        st = self.blocks[b][-1] if self.blocks[b] else None
        if st and st[0] == "goto":
            return list(st[2])
        return []

    def preds(self):
        pr = defaultdict(list)
        for b in self.order:
            for s in self.succs(b):
                pr[s].append(b)
        return pr


def reach_to(cfg, targets):
    pr = cfg.preds()
    seen, work = set(targets), list(targets)
    while work:
        b = work.pop()
        for p in pr[b]:
            if p not in seen:
                seen.add(p)
                work.append(p)
    return seen


def reach_from(cfg, src):
    seen, work = {src}, [src]
    while work:
        b = work.pop()
        for s in cfg.succs(b):
            if s not in seen:
                seen.add(s)
                work.append(s)
    return seen


def postdominators(cfg, exits):
    """ipdom map over the blocks of cfg (all must reach some exit)."""
    nodes = list(cfg.order)
    EXIT = "$EXIT"
    succ = {b: list(cfg.succs(b)) for b in nodes}
    for x in exits:
        succ[x] = succ[x] + [EXIT]
    pd = {b: set(nodes) | {EXIT} for b in nodes}
    pd[EXIT] = {EXIT}
    changed = True
    while changed:
        changed = False
        for b in nodes:
            ss = succ[b]
            if not ss:
                new = {b}
            else:
                new = set.intersection(*[pd[s] for s in ss]) | {b}
            if new != pd[b]:
                pd[b] = new
                changed = True
    ipdom = {}
    for b in nodes:
        strict = pd[b] - {b}
        # immediate: the strict postdominator that is postdominated by all others
        for c in strict:
            if all(c == d or d in pd[c] for d in strict):
                ipdom[b] = c
                break
    return ipdom, succ


def control_deps(cfg, exits):
    """block -> set of branch blocks it is control dependent on."""
    ipdom, succ = postdominators(cfg, exits)
    cd = defaultdict(set)
    for x in cfg.order:
        ss = [s for s in succ[x]]
        if len(ss) < 2:
            continue
        for s in ss:
            y = s
            while y != ipdom.get(x) and y != "$EXIT" and y is not None:
                cd[y].add(x)
                y = ipdom.get(y)
    return cd


# --------------------------------------------------------------------------
# base-object analysis
# --------------------------------------------------------------------------

UNKNOWN = None


class Bases:
    """root and offset of every pointer-valued local of a procedure."""

    def __init__(self, proc, consts):
        self.p, self.consts = proc, consts
        self.defs = defaultdict(list)
        for b in proc.order:
            for st in proc.blocks[b]:
                if st[0] == "assign":
                    for l, r in zip(st[2], st[3]):
                        self.defs[l].append(("e", r))
                elif st[0] == "call":
                    for l in st[2]:
                        self.defs[l].append(("call", st))
        self.memo = {}

    def of_var(self, v, depth=0):
        if v in self.memo:
            return self.memo[v]
        if depth > 60:
            return (UNKNOWN, None)
        self.memo[v] = (UNKNOWN, None)          # cycle guard
        if any(v == a for a, _ in self.p.params):
            r = (("arg", v), 0)
        elif not self.defs[v]:
            r = (UNKNOWN, None)
        else:
            rs = []
            for kind, d in self.defs[v]:
                if kind == "call":
                    if d[3] in ("$alloc", "$malloc"):
                        rs.append((("fresh", d[1]), 0))
                    else:
                        rs.append((UNKNOWN, None))
                else:
                    rs.append(self.of_expr(d, depth + 1))
            r = rs[0]
            for x in rs[1:]:
                if x[0] != r[0]:
                    r = (UNKNOWN, None)
                    break
                if x[1] != r[1]:
                    r = (r[0], None)
        self.memo[v] = r
        return r

    def of_expr(self, e, depth=0):
        k = e[0]
        if k == "var":
            if e[1] in self.consts:
                return (("const", e[1]), 0)
            return self.of_var(e[1], depth)
        if k == "app":
            f = e[1]
            if f in ("$bitcast.ref.ref", "$p2i.ref.i64", "$i2p.i64.ref"):
                return self.of_expr(e[2][0], depth)
            if f in ("$add.ref", "$add.i64"):
                a, b = e[2]
                cb = const_val(b, self.consts)
                ra = self.of_expr(a, depth)
                if ra[0] is UNKNOWN:
                    ca = const_val(a, self.consts)
                    if ca is not None:
                        return self.of_expr(b, depth)
                    return ra
                return (ra[0], ra[1] + cb if (cb is not None and ra[1] is not None) else None)
            if f == "$load.ref":
                cell = self.of_expr(e[2][1], depth)
                return (("deref", e[2][0][1], cell[0], cell[1]), 0)
        if k == "int":
            return (("null",), e[1])
        return (UNKNOWN, None)


def cell_of(bases, region, addr, size=1):
    root, off = bases.of_expr(addr)
    rng = None if off is None else (off, off + size)
    return (region, root, rng)


def roots_alias(r1, r2):
    if r1 is UNKNOWN or r2 is UNKNOWN:
        return True
    if r1 == r2:
        return True
    if r1[0] == "fresh" or r2[0] == "fresh":
        return False
    if r1[0] == "deref" and r2[0] == "deref":
        # same pointer cell -> may be the same buffer; distinct mpis own
        # distinct buffers
        return r1[1] == r2[1] and roots_alias(r1[2], r2[2]) and \
            (r1[3] is None or r2[3] is None or r1[3] == r2[3])
    if r1[0] == "arg" and r2[0] == "arg":
        return False                        # call-site separation fact
    if r1[0] == "deref" or r2[0] == "deref":
        # a limb buffer never overlaps a struct or a fresh local
        return False
    return True


def cells_alias(c1, c2):
    if c1[0] != c2[0] and c1[0] != "*" and c2[0] != "*":
        return False
    if not roots_alias(c1[1], c2[1]):
        return False
    if c1[2] is None or c2[2] is None:
        return True
    return c1[2][0] < c2[2][1] and c2[2][0] < c1[2][1]


# --------------------------------------------------------------------------
# summaries in callee terms -> caller cells
# --------------------------------------------------------------------------
# A summary item is one of
#   ("struct", k, size)      the `size` bytes at argument k
#   ("buf", k, off)          the buffer whose pointer is at argument k + off
#   ("cell", k)              the word at argument k
# and applies to every region the callee touches.


def map_summary(items, args, bases, regions):
    out = []
    for it in items:
        kind, k = it[0], it[1]
        root, off = bases.of_expr(args[k])
        for reg in regions:
            if kind == "struct":
                o = off if len(it) < 4 or off is None else off + it[3]
                out.append((reg, root, None if o is None else (o, o + it[2])))
            elif kind == "cell":
                out.append((reg, root, None if off is None else (off, off + 1)))
            elif kind == "buf":
                po = None if off is None else off + it[2]
                for preg in ALL_REGIONS:
                    out.append((reg, ("deref", preg, root, po), None))
    return out


ALL_REGIONS = ["$M.%d" % k for k in range(7)]


# --------------------------------------------------------------------------
# the slice
# --------------------------------------------------------------------------


class Slice:
    def __init__(self, proc, consts, criterion, table, crit_reads=(), stop_after=False,
                 modsets=None):
        """criterion: (block, index) of the statement to explain.
        crit_reads: cells (callee terms already mapped) the criterion reads.
        stop_after: the procedure returns right after the criterion.
        table(st) -> dict with keys mode ('keep'|'fact'), reads, writes,
        retfact (value, fact id) or None, for every call statement."""
        self.p, self.consts, self.table = proc, consts, table
        self.cb, self.ci = criterion
        self.crit_reads = list(crit_reads)
        self.stop_after = stop_after
        self.modsets = modsets or {}
        self.bases = Bases(proc, consts)
        self.cfg = CFG(proc)
        self.cut_edges = []
        self._cut()
        self._fact_consts()
        self.rel = set()            # (block, index)
        self.fact_sites = {}        # (block, index) -> (value, fact id)
        self.rel_branch = set()
        self.why = {}               # (block, index) -> reason
        self._run()

    # -- reachability cut ---------------------------------------------------
    def _cut(self):
        cfg = self.cfg
        if self.stop_after:
            blk = cfg.blocks[self.cb]
            cfg.blocks[self.cb] = blk[:self.ci + 1] + [("return", blk[-1][1])]
        live = reach_to(cfg, [self.cb]) & reach_from(cfg, cfg.entry)
        self.lost = set()           # blocks whose branch lost a target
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
            elif st[0] == "return" and b != self.cb:
                # a return that is not the criterion cannot reach it
                cfg.blocks[b][-1:] = [("assume", st[1], ("bool", False), []),
                                      ("return", st[1])]
        cfg.order = [b for b in cfg.order if b in cfg.blocks]

    # -- constants that follow from the return-value facts --------------------
    def _fact_consts(self):
        """var -> value for every variable that is constant once the facts
        give the return values of the summarised calls."""
        defs = defaultdict(list)
        for b in self.cfg.order:
            for i, st in enumerate(self.cfg.blocks[b]):
                if st[0] in ("assign", "call", "havoc"):
                    for k, l in enumerate(st[2]):
                        defs[l].append((st, k))
        self.kval = {}
        for v, ds in defs.items():
            if len(ds) != 1:
                continue
            st, k = ds[0]
            if st[0] == "call" and not dropped_call(st[3]):
                info = self.table(self, st)
                if info.get("retfact") is not None:
                    self.kval[v] = info["retfact"][0]
        changed = True
        while changed:
            changed = False
            for v, ds in defs.items():
                if v in self.kval or len(ds) != 1 or ds[0][0][0] != "assign":
                    continue
                val = self.ceval(ds[0][0][3][ds[0][1]])
                if val is not None:
                    self.kval[v] = val
                    changed = True

    def ceval(self, e):
        k = e[0]
        if k == "int":
            return e[1]
        if k == "bool":
            return e[1]
        if k == "var":
            return self.kval.get(e[1])
        if k == "not":
            a = self.ceval(e[1])
            return None if a is None else (not a)
        if k == "bin" and e[1] in ("==", "!="):
            a, b = self.ceval(e[2]), self.ceval(e[3])
            if a is None or b is None:
                return None
            return (a == b) if e[1] == "==" else (a != b)
        if k == "app" and len(e[2]) == 2:
            op = e[1].split(".")[0][1:]
            a, b = self.ceval(e[2][0]), self.ceval(e[2][1])
            if a is None or b is None:
                return None
            w = 64 if e[1].split(".")[1] == "ref" else int(e[1].split(".")[1][1:])
            a %= 1 << w
            b %= 1 << w
            sa = a - (1 << w) if a >> (w - 1) else a
            sb = b - (1 << w) if b >> (w - 1) else b
            r = {"eq": a == b, "ne": a != b, "ult": a < b, "ule": a <= b, "ugt": a > b,
                 "uge": a >= b, "slt": sa < sb, "sle": sa <= sb, "sgt": sa > sb,
                 "sge": sa >= sb}.get(op)
            if r is None:
                return None
            return int(r)
        return None

    def taut(self, st):
        """an edge condition that the facts make always true"""
        return self.ceval(st[2]) is True

    # -- per-statement def/use ---------------------------------------------
    def uses(self, st):
        s = set()
        k = st[0]
        if k == "assign":
            for r in st[3]:
                evars(r, s)
        elif k == "call":
            for a in st[4]:
                evars(a, s)
        elif k in ("assume", "assert"):
            evars(st[2], s)
        return {v for v in s if not v.startswith(NONVARS)}

    def defs(self, st):
        if st[0] in ("assign", "call", "havoc"):
            return {v for v in st[2] if not v.startswith(NONVARS)}
        return set()

    def mem_reads(self, st):
        b = self.bases
        out = []
        if st[0] == "assign":
            for r in st[3]:
                for reg, a in loads(r, []):
                    out.append(cell_of(b, reg, a))
        elif st[0] == "call":
            name = st[3]
            if name in ("$memcpy.i8",):
                ln = const_val(st[4][4], self.consts)
                out.append(cell_of(b, st[4][1][1], st[4][3], ln if ln else 1)
                           if ln else (st[4][1][1], b.of_expr(st[4][3])[0], None))
            elif not dropped_call(name) and name != "$memset.i8":
                info = self.table(self, st)
                out.extend(info.get("reads_cells", []))
            for a in st[4]:
                for reg, ad in loads(a, []):
                    out.append(cell_of(b, reg, ad))
        elif st[0] in ("assume", "assert"):
            for reg, a in loads(st[2], []):
                out.append(cell_of(b, reg, a))
        return out

    def mem_writes(self, st):
        b = self.bases
        out = []
        if st[0] == "assign":
            for l, r in zip(st[2], st[3]):
                if l.startswith("$M.") and r[0] == "app" and r[1].startswith("$store."):
                    out.append(cell_of(b, l, r[2][1]))
                elif l.startswith("$M."):
                    out.append((l, UNKNOWN, None))
        elif st[0] == "call":
            name = st[3]
            if name in ("$memcpy.i8", "$memset.i8"):
                reg = st[2][0]
                dst = st[4][2] if name == "$memcpy.i8" else st[4][1]
                ln = st[4][4] if name == "$memcpy.i8" else st[4][3]
                n = const_val(ln, self.consts)
                root, off = b.of_expr(dst)
                rng = None if (n is None or off is None) else (off, off + n)
                out.append((reg, root, rng))
            elif not dropped_call(name):
                out.extend(self.table(self, st).get("writes_cells", []))
        return out

    # -- fixpoint ----------------------------------------------------------
    def _run(self):
        cfg = self.cfg
        crit = (self.cb, self.ci)
        self.rel.add(crit)
        self.why[crit] = "criterion"
        exits = [self.cb]
        self.cd = control_deps(cfg, exits)
        while True:
            before = (len(self.rel), len(self.rel_branch))
            self._close_vars()
            self._close_mem()
            self._close_ctrl()
            if (len(self.rel), len(self.rel_branch)) == before:
                break

    def stmts(self):
        for b in self.cfg.order:
            for i, st in enumerate(self.cfg.blocks[b]):
                yield b, i, st

    def _mark(self, key, why):
        if key not in self.rel:
            self.rel.add(key)
            self.why[key] = why

    def _close_vars(self):
        changed = True
        while changed:
            changed = False
            demanded = set(getattr(self, "demanded", ()))
            grow = True
            while grow:
                n0 = len(demanded)
                for b, i, st in self.stmts():
                    if (b, i) in self.rel and (b, i) not in self.fact_sites:
                        if st[0] == "assign" and len(st[2]) > 1:
                            # a parallel assignment (SMACK's phi): only the
                            # pairs whose left side is demanded
                            for l, r in zip(st[2], st[3]):
                                if l in demanded:
                                    demanded |= {v for v in evars(r, set())
                                                 if not v.startswith(NONVARS)}
                        else:
                            demanded |= self.uses(st)
                grow = len(demanded) != n0
            for b, i, st in self.stmts():
                if (b, i) in self.rel:
                    continue
                d = self.defs(st) & demanded
                if d:
                    self._mark((b, i), "defines " + ",".join(sorted(d)))
                    self._maybe_fact(b, i, st, d)
                    changed = True
        self.demanded = demanded

    def _maybe_fact(self, b, i, st, d):
        if st[0] != "call" or dropped_call(st[3]):
            return
        info = self.table(self, st)
        if info["mode"] == "fact" and info.get("retfact") is not None:
            self.fact_sites[(b, i)] = info["retfact"]

    def _close_mem(self):
        """backward dataflow of demanded cells; marks writers."""
        cfg = self.cfg
        pr = cfg.preds()
        dem_in = {b: set() for b in cfg.order}
        work = list(cfg.order)
        crit_cells = set(self.crit_reads)
        while work:
            b = work.pop()
            out = set()
            for s in cfg.succs(b):
                out |= dem_in[s]
            if b == self.cb and not self.stop_after:
                pass
            cur = set(out)
            for i in range(len(cfg.blocks[b]) - 1, -1, -1):
                st = cfg.blocks[b][i]
                key = (b, i)
                if key == (self.cb, self.ci):
                    cur |= crit_cells
                if key not in self.rel:
                    ws = self.mem_writes(st)
                    if ws and any(cells_alias(w, c) for w in ws for c in cur):
                        self._mark(key, "may write a demanded cell")
                        if key in self.fact_sites and st[0] == "call":
                            # the call writes demanded memory: keep the computation
                            del self.fact_sites[key]
                if key in self.rel and key not in self.fact_sites:
                    cur |= set(self.mem_reads(st))
            if cur != dem_in[b]:
                dem_in[b] = cur
                for p in pr[b]:
                    if p not in work:
                        work.append(p)
        self.dem_in = dem_in
        # a call kept for its return value but that writes demanded memory
        for key in list(self.fact_sites):
            pass

    def _close_ctrl(self):
        cfg = self.cfg
        relblocks = {b for b, i in self.rel}
        # blocks containing relevant statements -> controlling branches
        work = list(relblocks)
        seen = set()
        while work:
            b = work.pop()
            if b in seen:
                continue
            seen.add(b)
            for x in self.cd.get(b, ()):
                if x not in self.rel_branch:
                    self.rel_branch.add(x)
                work.append(x)
        # keep edge conditions of relevant branches and of cut edges
        for x in list(self.rel_branch) + list(self.lost):
            for s in cfg.succs(x):
                for i, st in enumerate(cfg.blocks[s]):
                    if st[0] == "assume" and not is_trivial_assume(st) and not st[3]:
                        if not self.taut(st):
                            self._mark((s, i), "edge condition of %s" % x)
                        break
                    if st[0] not in ("assume", "loc"):
                        break
        for b, i, st in self.stmts():
            if st[0] == "assume" and st[2] == ("bool", False):
                self._mark((b, i), "cut")
        # a block made only of an `assume false` from the cut
        if self.lost:
            pass

    # -- results ------------------------------------------------------------
    def entry_demand(self):
        """(params demanded, cells demanded at entry in arg terms)."""
        params = {a for a, _ in self.p.params} & self.demanded
        cells = [c for c in self.dem_in[self.cfg.entry]
                 if c[1] is not UNKNOWN and c[1][0] in ("arg", "deref")]
        return params, cells

    def kept_blocks(self):
        """label -> list of statements (relevant ones, gotos, returns, locs)."""
        out = {}
        for b in self.cfg.order:
            lst = []
            for i, st in enumerate(self.cfg.blocks[b]):
                if st[0] in ("goto", "return"):
                    lst.append(st)
                elif st[0] == "loc":
                    lst.append(st)
                elif (b, i) in self.fact_sites:
                    v, fid = self.fact_sites[(b, i)]
                    lst.append(("factassign", st[1], st[2], v, fid, st[3]))
                elif (b, i) in self.rel:
                    if st[0] == "assign" and len(st[2]) > 1:
                        pairs = [(l, r) for l, r in zip(st[2], st[3]) if l in self.demanded
                                 or l.startswith("$M.")]
                        if pairs:
                            lst.append(("assign", st[1], [l for l, _ in pairs],
                                        [r for _, r in pairs]))
                    else:
                        lst.append(st)
            out[b] = lst
        return out
