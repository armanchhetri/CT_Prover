"""Parser for the SMACK-generated Boogie that CT-Prover's step 2 consumes.

Only the subset SMACK emits is supported.  Every statement keeps its line
number in the .bpl so that the generated query and its trace can point back
to the exact Boogie command that defined each value.

Statement kinds (tuples, first field is the kind):
  ("assign", line, [lhs...], [expr...])      x := e   /  x, y := e1, e2
  ("call",   line, [lhs...], proc, [expr...], attrs)
  ("assume", line, expr, attrs)
  ("assert", line, expr, attrs)
  ("goto",   line, [label...])
  ("return", line)
  ("havoc",  line, [var...])
  ("asm",    line, info)                    an inline-asm call SMACK dropped
  ("loc",    line, file, srcline)           from {:sourceloc ...} attributes
"""
import re

# --------------------------------------------------------------------------
# expressions
# --------------------------------------------------------------------------

TOK = re.compile(r"\s*(==>|<==>|==|!=|<=|>=|&&|\|\||[()\[\],!<>+\-*]|[\w.$]+)")


def tokenize(s):
    out, i = [], 0
    while i < len(s):
        m = TOK.match(s, i)
        if not m:
            if s[i].isspace():
                i += 1
                continue
            raise ValueError("lex error at %r in %r" % (s[i:i + 20], s))
        out.append(m.group(1))
        i = m.end()
    return out


class _P:
    def __init__(self, toks):
        self.t, self.i = toks, 0

    def peek(self):
        return self.t[self.i] if self.i < len(self.t) else None

    def take(self, x=None):
        v = self.t[self.i]
        if x is not None and v != x:
            raise ValueError("expected %r got %r" % (x, v))
        self.i += 1
        return v

    def expr(self, prec=0):
        lhs = self.unary()
        while True:
            op = self.peek()
            p = {"<==>": 1, "==>": 2, "||": 3, "&&": 4,
                 "==": 5, "!=": 5, "<": 5, ">": 5, "<=": 5, ">=": 5,
                 "+": 6, "-": 6, "*": 7}.get(op)
            if p is None or p < prec:
                return lhs
            self.take()
            rhs = self.expr(p + (0 if op == "==>" else 1))
            lhs = ("bin", op, lhs, rhs)

    def unary(self):
        tk = self.peek()
        if tk == "!":
            self.take()
            return ("not", self.unary())
        if tk == "-":
            self.take()
            return ("neg", self.unary())
        return self.atom()

    def atom(self):
        tk = self.take()
        if tk == "if":                      # (if c then a else b)
            c = self.expr()
            self.take("then")
            a = self.expr()
            self.take("else")
            b = self.expr()
            return ("ite", c, a, b)
        if tk == "(":
            e = self.expr()
            self.take(")")
            return e
        if re.match(r"^\d+$", tk):
            return ("int", int(tk))
        if tk in ("true", "false"):
            return ("bool", tk == "true")
        if self.peek() == "(":
            self.take("(")
            args = []
            if self.peek() != ")":
                args.append(self.expr())
                while self.peek() == ",":
                    self.take()
                    args.append(self.expr())
            self.take(")")
            return ("app", tk, args)
        if self.peek() == "[":
            self.take("[")
            idx = self.expr()
            self.take("]")
            return ("app", "$mapsel", [("var", tk), idx])
        return ("var", tk)


def parse_expr(s):
    p = _P(tokenize(s))
    e = p.expr()
    if p.i != len(p.t):
        raise ValueError("trailing %r in %r" % (p.t[p.i:], s))
    return e


def split_top(s, sep=","):
    """Split on `sep` at parenthesis depth 0."""
    out, d, cur = [], 0, []
    for ch in s:
        if ch in "([{":
            d += 1
        elif ch in ")]}":
            d -= 1
        if ch == sep and d == 0:
            out.append("".join(cur).strip())
            cur = []
        else:
            cur.append(ch)
    if "".join(cur).strip():
        out.append("".join(cur).strip())
    return out


def strip_attrs(s):
    """Remove leading {: ... } groups; return (list of attr bodies, rest)."""
    attrs = []
    s = s.lstrip()
    while s.startswith("{"):
        d, i, instr = 0, 0, False
        while i < len(s):
            c = s[i]
            if c == '"':
                instr = not instr
            elif not instr and c == "{":
                d += 1
            elif not instr and c == "}":
                d -= 1
                if d == 0:
                    break
            i += 1
        attrs.append(s[2:i].strip())       # drop "{:" and "}"
        s = s[i + 1:].lstrip()
    return attrs, s


# --------------------------------------------------------------------------
# procedures
# --------------------------------------------------------------------------

class Proc:
    def __init__(self, name, line):
        self.name, self.line = name, line
        self.params = []          # [(name, type)]
        self.rets = []            # [(name, type)]
        self.locals = {}          # name -> type (params and rets included)
        self.blocks = {}          # label -> [stmt]
        self.block_line = {}      # label -> line
        self.order = []           # labels in text order
        self.has_body = False
        self.phi_comments = {}    # label -> [llvm phi name]
        self.llvm_map = {}        # llvm %name -> boogie var

    def succs(self, b):
        for st in reversed(self.blocks[b]):
            if st[0] == "goto":
                return st[2]
            if st[0] == "return":
                return []
        return []


def _params(s):
    out = []
    for p in split_top(s):
        if not p:
            continue
        n, t = p.split(":", 1)
        out.append((n.strip(), t.strip()))
    return out


HEAD = re.compile(r"^procedure\s+((?:\{[^}]*\}\s*)*)([\w.$]+)\((.*)$")
LABEL = re.compile(r"^(\$?[\w.$]+):\s*$")
LLVM_DEF = re.compile(r"^/\*\s*(%[\w.]+)\s*=\s*(.*)\*/$")


class Program:
    def __init__(self, path):
        self.path = path
        self.procs = {}
        self.consts = {}          # name -> expr (from axioms)
        self.gvars = {}           # global var -> type
        self._read(path)

    def _read(self, path):
        src = open(path, errors="ignore").read().splitlines()
        n = len(src)
        i = 0
        while i < n:
            l = src[i]
            m = re.match(r"^axiom \((\$?[\w.$]+) == (.*)\);$", l)
            if m:
                try:
                    self.consts[m.group(1)] = parse_expr(m.group(2))
                except ValueError:
                    pass
                i += 1
                continue
            m = re.match(r"^var\s+([\w.$]+)\s*:\s*(.+);$", l)
            if m:
                self.gvars[m.group(1)] = m.group(2).strip()
                i += 1
                continue
            m = HEAD.match(l)
            if not m:
                i += 1
                continue
            name = m.group(2)
            p = Proc(name, i + 1)
            # header may span lines until the parameter list closes
            hdr = m.group(3)
            j = i
            while hdr.count("(") + 1 > hdr.count(")"):
                j += 1
                hdr += " " + src[j].strip()
            depth, k = 1, 0
            while depth:
                if hdr[k] == "(":
                    depth += 1
                elif hdr[k] == ")":
                    depth -= 1
                k += 1
            p.params = _params(hdr[:k - 1])
            rest = hdr[k:]
            j += 1
            # returns (...) may be on the following line(s); also requires etc.
            while j < n and not src[j].startswith("{") and not src[j].startswith("procedure") \
                    and not src[j].startswith("const") and not src[j].startswith("function") \
                    and not src[j].startswith("axiom") and not src[j].startswith("var ") \
                    and not src[j].startswith("implementation"):
                rest += " " + src[j].strip()
                j += 1
            mr = re.search(r"returns\s*\((.*?)\)", rest)
            if mr:
                p.rets = _params(mr.group(1))
            for a, t in p.params + p.rets:
                p.locals[a] = t
            self.procs[name] = p
            if j < n and src[j].startswith("{"):
                p.has_body = True
                j = self._body(src, j + 1, p)
            i = j + 1 if j > i else i + 1

    def _body(self, src, j, p):
        cur = None
        pending_phis = []
        while src[j] != "}":
            raw = src[j]
            t = raw.strip()
            ln = j + 1
            j += 1
            if not t:
                continue
            if t.startswith("/*"):
                m = LLVM_DEF.match(t)
                if m and cur is not None:
                    lhs, rhs = m.group(1), m.group(2).strip()
                    if rhs.startswith("phi "):
                        p.phi_comments.setdefault(cur, []).append(lhs)
                    elif " asm \"" in rhs:
                        p.blocks[cur].append(("asm", ln, _asm_info(lhs, rhs)))
                continue
            m = re.match(r"^var\s+([\w.$]+)\s*:\s*(.+);$", t)
            if m and cur is None:
                p.locals[m.group(1)] = m.group(2).strip()
                continue
            m = LABEL.match(t)
            if m:
                cur = m.group(1)
                p.blocks[cur] = []
                p.block_line[cur] = ln
                p.order.append(cur)
                continue
            if cur is None:
                # statements before the first label (e.g. $initialize's body)
                cur = "$entry"
                p.blocks[cur] = []
                p.block_line[cur] = ln
                p.order.append(cur)
            try:
                p.blocks[cur].append(_stmt(t, ln))
            except (ValueError, AssertionError, AttributeError) as e:
                p.blocks[cur].append(("unparsed", ln, t, str(e)))
        return j


def _asm_info(lhs, rhs):
    m = re.search(r'asm "(.*)", "(.*?)"\((.*)\)', rhs)
    code = m.group(1).replace("\\0A", "\n").replace("$$", "$")
    ops = []
    for a in split_top(m.group(3)):
        ops.append(a.split()[-1])           # "[16 x i64]* %16" -> "%16"
    return {"result": lhs, "code": code, "constraints": m.group(2), "operands": ops}


def _stmt(t, ln):
    assert t.endswith(";") or t.endswith("{") or t == "}", (ln, t)
    body = t[:-1].strip() if t.endswith(";") else t
    if body.startswith("assume") or body.startswith("assert"):
        kind = body[:6]
        attrs, rest = strip_attrs(body[6:])
        for a in attrs:
            m = re.match(r'^sourceloc "(.*?)", (\d+), (\d+)$', a)
            if m:
                return ("loc", ln, m.group(1), int(m.group(2)))
        return (kind, ln, parse_expr(rest), attrs)
    if body.startswith("goto"):
        return ("goto", ln, [x.strip() for x in body[4:].split(",")])
    if body == "return":
        return ("return", ln)
    if body.startswith("havoc"):
        return ("havoc", ln, [x.strip() for x in body[5:].split(",")])
    if body.startswith("call"):
        attrs, rest = strip_attrs(body[4:])
        lhs = []
        m = re.match(r"^([\w.$, ]+?)\s*:=\s*(.*)$", rest)
        if m and "(" not in m.group(1):
            lhs = [x.strip() for x in m.group(1).split(",")]
            rest = m.group(2)
        m = re.match(r"^([\w.$]+)\((.*)\)$", rest)
        args = [parse_expr(a) for a in split_top(m.group(2))] if m.group(2).strip() else []
        return ("call", ln, lhs, m.group(1), args, attrs)
    if ":=" in body:
        l, r = body.split(":=", 1)
        lhs = [x.strip() for x in l.split(",")]
        rhs = [parse_expr(x) for x in split_top(r)]
        assert len(lhs) == len(rhs), (ln, t)
        return ("assign", ln, lhs, rhs)
    return ("other", ln, t)


def llvm_map(p):
    """Map LLVM value names (from SMACK's comments) to Boogie variables.

    SMACK keeps LLVM's numbering ( %16 -> $p16 / $i16 ), turns function
    parameters into $p0/$i1/..., and lowers phis to parallel assignments in
    the predecessors whose left-hand sides follow the order of the phi
    comments at the head of the successor block."""
    if p.llvm_map:
        return p.llvm_map
    m = {}
    for k, (a, _) in enumerate(p.params):
        m["%%%d" % k] = a
    for v in p.locals:
        mm = re.match(r"^\$[a-z]+(\d+)$", v)
        if mm:
            m.setdefault("%" + mm.group(1), v)
    for b, phis in p.phi_comments.items():
        for pb in p.order:
            if b in p.succs(pb):
                pa = [s for s in p.blocks[pb] if s[0] == "assign" and len(s[2]) > 1 or
                      (s[0] == "assign" and len(s[2]) == len(phis))]
                if pa:
                    lhs = pa[-1][2]
                    if len(lhs) == len(phis):
                        for ph, v in zip(phis, lhs):
                            m[ph] = v
                        break
    p.llvm_map = m
    return m


WIDTH = {"i1": 1, "i5": 5, "i6": 6, "i8": 8, "i16": 16, "i24": 24, "i32": 32,
         "i33": 33, "i40": 40, "i48": 48, "i56": 56, "i64": 64, "i80": 80,
         "i88": 88, "i96": 96, "i128": 128, "i160": 160, "i256": 256,
         "ref": 64, "bool": 0, "int": 64}


def width(t):
    return WIDTH.get(t.strip())
