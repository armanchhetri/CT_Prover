"""Contract text for de-inlined procedures, and the frame instrumentation.

For a procedure P that becomes a contract:

  * frame, per region R that P may modify and whose write roots are all known
    and have an extent:
        ensures (forall a: ref :: FRESH(a) && OUT_1(a) && ... ==> R[a] == old(R)[a]);
    FRESH(a) = a < old($CurrAddr) when P allocates (memory P allocates is new
    to the caller and carries no promise); OUT_i(a) = a lies outside the i-th
    written buffer [base, base + len).
  * restated preconditions for the twin of every parameter P's slice demands:
    `requires ($pK.dup == 0)` (step 2) or `requires ($pK == $pK.shadow)`
    (step 3).  Boogie checks them at every call site and assumes them inside.
  * optionally, public return values: `ensures ($r.dup == 0)` / `($r == $r.shadow)`.

Frames do not verify on their own: Boogie havocs every modified map at a loop
head, so the same frame is also asserted as a leading assert of every loop
header (a loop invariant for Boogie), stated against snapshot locals taken at
entry instead of `old`, which survives inlining.  The instrumentation adds
lines; the file it produces is the program every later step reads.
"""
import re
from collections import defaultdict

from slicer import UNKNOWN
import footprints as fpr


def snap_name(g):
    return "sel." + g.lstrip("$").replace(".", "_")


class FrameBuilder:
    def __init__(self, prod, fps):
        self.prod, self.fps = prod, fps
        self.lib = fpr.library_of(prod.path)
        self.cache = {}

    # -- one written root -> (base, len) templates ----------------------------
    def _extent(self, proc, root, rngs):
        """base and length as Boogie text with O(...) markers, or None."""
        prod = self.prod
        if root is UNKNOWN or root is None:
            return None
        if root[0] == "arg":
            pname = root[1]
            k, twin = prod.cindex(pname)
            if k is None:
                return None
            if all(r is not None for r in rngs):
                hi = max(r[1] for r in rngs)
                lo = min(r[0] for r in rngs)
                if lo < 0:
                    return None
                return (pname, str(hi))
            tmpl = fpr.ARG_LEN.get((fpr.strip_dup(proc), k))
            if tmpl is None:
                return None
            return (pname, self._fill(proc, tmpl, twin))
        if root[0] == "deref" and root[2] is not None and root[2][0] == "arg" and root[3] is not None:
            preg, pname, off = root[1], root[2][1], root[3]
            k, twin = prod.cindex(pname)
            if k is None:
                return None
            base = "$load.ref(O(%s), $add.ref(%s, %d))" % (preg, pname, off)
            tmpl = fpr.DEREF_LEN.get((self.lib, off))
            if tmpl is None:
                return None
            ln = self._fill(proc, tmpl.replace("{pK}", pname).replace("{R}", preg), twin)
            return (base, ln)
        return None

    def _fill(self, proc, tmpl, twin):
        def sub(m):
            k = int(m.group(1))
            name = self.prod.param_by_c(proc, k, twin)
            if name is None:
                raise KeyError("no parameter %d in %s" % (k, proc))
            return name
        return re.sub(r"\{p(\d+)\}", sub, tmpl)

    def frames(self, proc):
        """region -> list of (base, len) or None when the region has no frame."""
        if proc in self.cache:
            return self.cache[proc]
        prod, fps = self.prod, self.fps
        out = {}
        regs = sorted(r for r in prod.mods.get(proc, ()) if r.startswith("$M."))
        for R in regs:
            cells = fps.writes_in(proc, R)
            byroot = defaultdict(list)
            bad = False
            for reg, root, rng in cells:
                if root is UNKNOWN or root is None:
                    bad = True
                    break
                byroot[root].append(rng)
            if bad:
                out[R] = None
                continue
            items = []
            for root, rngs in byroot.items():
                try:
                    ext = self._extent(proc, root, rngs)
                except KeyError:
                    ext = None
                if ext is None:
                    items = None
                    break
                if ext not in items:
                    items.append(ext)
            out[R] = items
        self.cache[proc] = out
        return out

    # -- text --------------------------------------------------------------------
    def allocates(self, proc):
        return "$CurrAddr" in self.prod.mods.get(proc, ())

    def guard(self, proc, items, old, R=""):
        parts = []
        if self.allocates(proc):
            ca = "$CurrAddr.shadow" if (R.endswith(".shadow") and
                                        "$CurrAddr.shadow" in self.prod.P.gvars) else "$CurrAddr"
            parts.append("$slt.ref.bool(a, %s)" % old(ca))
        for base, ln in items:
            b = _mark(base, old)
            l = _mark(ln, old)
            parts.append("($slt.ref.bool(a, %s) || $sge.ref.bool(a, $add.ref(%s, %s)))" % (b, b, l))
        return " && ".join(parts) if parts else "true"

    def ensures_text(self, proc):
        """list of (region, clause) postconditions."""
        out = []
        for R, items in self.frames(proc).items():
            if items is None:
                continue
            g = self.guard(proc, items, lambda x: "old(%s)" % x, R)
            out.append((R, "(forall a: ref :: (%s) ==> %s[a] == old(%s)[a])" % (g, R, R)))
        return out

    def invariant_text(self, proc):
        """list of (region, assert line) loop invariants over snapshot locals,
        and the globals that need a snapshot."""
        out, snaps = [], set()
        for R, items in self.frames(proc).items():
            if items is None:
                continue
            used = set()

            def old(x):
                used.add(x)
                return snap_name(x)
            g = self.guard(proc, items, old, R)
            used.add(R)
            snaps |= used
            out.append((R, "assert {:frame_inv} (forall a: ref :: (%s) ==> %s[a] == %s[a]);"
                        % (g, R, snap_name(R))))
        return out, snaps


def _mark(text, old):
    """replace O(X) markers by old(X) or the snapshot name."""
    return re.sub(r"O\(([^()]+)\)", lambda m: old(m.group(1)), text)


# --------------------------------------------------------------------------
# instrumentation: snapshot locals and frame invariants, as inserted lines
# --------------------------------------------------------------------------

def instrument(prod, builder, procs, src_lines):
    """Return (new_lines, inserted) where `inserted` lists (orig_line, text)."""
    inserts = defaultdict(list)
    snaps_needed = {}
    for n in procs:
        p = prod.P.procs[n]
        if not p.has_body or not prod.loop_headers.get(n):
            continue
        invs, snaps = builder.invariant_text(n)
        if not invs:
            continue
        # where the body starts: the `{` line after the header
        brace = None
        for ln in range(p.line, min(p.line + 600, len(src_lines)) + 1):
            if src_lines[ln - 1].strip() == "{":
                brace = ln
                break
        if brace is None:
            continue
        entry = p.order[0]
        label_line = p.block_line[entry]
        decls = ["  var %s: %s;" % (snap_name(g), prod.P.gvars[g]) for g in sorted(snaps)]
        inserts[brace].extend(decls)                       # after `{`, before the locals
        # the snapshots are taken before the entry label, so they precede every
        # statement, including the invariants of an entry block that is a loop header
        inserts[max(brace, label_line - 1)].extend("  %s := %s;" % (snap_name(g), g)
                                                   for g in sorted(snaps))
        for h in sorted(prod.loop_headers[n]):
            hl = p.block_line[h]
            inserts[hl].extend("  " + t for _, t in invs)
        snaps_needed[n] = sorted(snaps)
    out, log = [], []
    for i, line in enumerate(src_lines, 1):
        out.append(line)
        for t in inserts.get(i, ()):
            out.append(t + ("\n" if line.endswith("\n") else ""))
            log.append((i, t))
    return out, log, snaps_needed
