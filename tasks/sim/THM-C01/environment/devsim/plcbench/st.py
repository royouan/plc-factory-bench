"""A compact IEC 61131-3 Structured Text interpreter for closed-loop plant simulation.

Supported:
  PROGRAM ... END_PROGRAM (optional), VAR / VAR_GLOBAL / VAR_INPUT / VAR_OUTPUT / VAR_TEMP /
  VAR_EXTERNAL blocks (CONSTANT / RETAIN accepted), scalar types (BOOL, SINT, INT, DINT, LINT,
  USINT, UINT, UDINT, BYTE, WORD, DWORD, REAL, LREAL, TIME), ARRAY[a..b(, c..d)] OF <type>,
  standard function blocks TON, TOF, TP, R_TRIG, F_TRIG, CTU, CTD, CTUD, SR, RS.
  Statements: :=, FB calls, IF/ELSIF/ELSE, CASE (lists and ranges), FOR, WHILE, REPEAT, EXIT, RETURN.
  Expressions: OR XOR AND & = <> < > <= >= + - * / MOD ** NOT unary-, literals (TRUE, FALSE, 12,
  16#FF, 2#1010, 1.5, 1.0E3, T#1s500ms, TIME#..., INT#5), functions ABS SQRT EXP LN LOG MIN MAX LIMIT SEL MUX
  TRUNC SHL SHR and <type>_TO_<type> conversions.
  Device variables (no declaration needed): X<n> inputs, Y<n> outputs, M<n> internal bits (BOOL),
  D<n> data registers (DINT range).

The program is compiled to Python closures once; `scan(dt_ms)` runs one PLC scan.
"""
from __future__ import annotations

import math
import re
from dataclasses import dataclass

__all__ = ["STError", "Program", "compile_program"]


class STError(Exception):
    def __init__(self, msg, line=None):
        super().__init__(f"line {line}: {msg}" if line else msg)
        self.line = line


# ------------------------------------------------------------------ lexer
KEYWORDS = {
    "PROGRAM", "END_PROGRAM", "VAR", "VAR_GLOBAL", "VAR_INPUT", "VAR_OUTPUT", "VAR_IN_OUT", "VAR_TEMP",
    "VAR_EXTERNAL", "END_VAR", "CONSTANT", "RETAIN", "PERSISTENT", "NON_RETAIN", "IF", "THEN", "ELSIF",
    "ELSE", "END_IF", "CASE", "OF", "END_CASE", "FOR", "TO", "BY", "DO", "END_FOR", "WHILE", "END_WHILE",
    "REPEAT", "UNTIL", "END_REPEAT", "EXIT", "RETURN", "AND", "OR", "XOR", "NOT", "MOD", "TRUE", "FALSE",
    "ARRAY", "AT",
}

TOKEN_RE = re.compile(r"""
  (?P<ws>[ \t\r\n]+)
| (?P<comment>\(\*.*?\*\)|//[^\n]*|/\*.*?\*/)
| (?P<time>(?:T|TIME|LT|LTIME)\#[-+]?[0-9A-Za-z_.]+)
| (?P<typed>(?:BOOL|SINT|INT|DINT|LINT|USINT|UINT|UDINT|ULINT|BYTE|WORD|DWORD|LWORD|REAL|LREAL)\#[-+]?[0-9A-Fa-f_.#Ee+-]+(?:TRUE|FALSE)?)
| (?P<based>(?:2|8|16)\#[0-9A-Fa-f_]+)
| (?P<real>\d[\d_]*\.\d[\d_]*(?:[Ee][-+]?\d+)?|\d[\d_]*[Ee][-+]?\d+)
| (?P<int>\d[\d_]*)
| (?P<string>'(?:[^'$]|\$.)*')
| (?P<ident>[A-Za-z_][A-Za-z0-9_]*)
| (?P<op>:=|=>|<>|<=|>=|\*\*|\.\.|[-+*/=<>()\[\],;:.&%])
""", re.VERBOSE | re.DOTALL | re.IGNORECASE)


@dataclass
class Tok:
    kind: str
    val: object
    line: int
    text: str


def parse_time(text: str) -> int:
    body = text.split("#", 1)[1].replace("_", "").lower()
    neg = body.startswith("-")
    body = body.lstrip("+-")
    units = {"d": 86400000, "h": 3600000, "m": 60000, "s": 1000, "ms": 1, "us": 0.001, "ns": 1e-6}
    total = 0.0
    pos = 0
    for m in re.finditer(r"(\d+(?:\.\d+)?)(ms|us|ns|d|h|m|s)", body):
        if m.start() != pos:
            raise ValueError(text)
        total += float(m.group(1)) * units[m.group(2)]
        pos = m.end()
    if pos != len(body) or pos == 0:
        raise ValueError(text)
    v = int(round(total))
    return -v if neg else v


def lex(src: str):
    toks = []
    pos = 0
    line = 1
    while pos < len(src):
        m = TOKEN_RE.match(src, pos)
        if not m:
            raise STError(f"unexpected character {src[pos]!r}", line)
        kind = m.lastgroup
        text = m.group(kind)
        if kind in ("ws", "comment"):
            pass
        elif kind == "time":
            try:
                toks.append(Tok("num", parse_time(text), line, text))
            except ValueError:
                raise STError(f"bad TIME literal {text}", line)
        elif kind == "typed":
            ty, v = text.split("#", 1)
            ty = ty.upper()
            vv = v.upper()
            if vv in ("TRUE", "FALSE"):
                val = vv == "TRUE"
            elif "#" in v:
                b, d = v.split("#", 1)
                val = int(d.replace("_", ""), int(b))
            elif ty in ("REAL", "LREAL") or "." in v or "E" in vv:
                val = float(v.replace("_", ""))
            else:
                val = int(v.replace("_", ""))
            if ty in ("REAL", "LREAL"):
                val = float(val)
            toks.append(Tok("num", val, line, text))
        elif kind == "based":
            b, d = text.split("#", 1)
            toks.append(Tok("num", int(d.replace("_", ""), int(b)), line, text))
        elif kind == "real":
            toks.append(Tok("num", float(text.replace("_", "")), line, text))
        elif kind == "int":
            toks.append(Tok("num", int(text.replace("_", "")), line, text))
        elif kind == "string":
            toks.append(Tok("str", text[1:-1], line, text))
        elif kind == "ident":
            up = text.upper()
            if up in KEYWORDS:
                if up == "TRUE":
                    toks.append(Tok("num", True, line, text))
                elif up == "FALSE":
                    toks.append(Tok("num", False, line, text))
                else:
                    toks.append(Tok("kw", up, line, text))
            else:
                toks.append(Tok("id", up, line, text))
        else:
            toks.append(Tok("op", text, line, text))
        line += text.count("\n")
        pos = m.end()
    toks.append(Tok("eof", None, line, ""))
    return toks


# ------------------------------------------------------------------ types
INT_RANGES = {
    "SINT": (-128, 127), "INT": (-32768, 32767), "DINT": (-2**31, 2**31 - 1), "LINT": (-2**63, 2**63 - 1),
    "USINT": (0, 255), "UINT": (0, 65535), "UDINT": (0, 2**32 - 1), "ULINT": (0, 2**64 - 1),
    "BYTE": (0, 255), "WORD": (0, 65535), "DWORD": (0, 2**32 - 1), "LWORD": (0, 2**64 - 1),
    "TIME": (-2**31, 2**31 - 1),
}
REAL_TYPES = {"REAL", "LREAL"}
SCALARS = set(INT_RANGES) | REAL_TYPES | {"BOOL", "STRING"}


def wrap_int(v, ty):
    lo, hi = INT_RANGES[ty]
    span = hi - lo + 1
    v = int(v)
    if lo <= v <= hi:
        return v
    return (v - lo) % span + lo


def coerce(v, ty):
    if ty == "BOOL":
        return bool(v)
    if ty in REAL_TYPES:
        return float(v)
    if ty in INT_RANGES:
        if isinstance(v, float):
            if math.isnan(v) or math.isinf(v):
                raise STError(f"cannot store {v} in {ty}")
            v = int(v)  # truncation on implicit store; explicit conversions round
        return wrap_int(v, ty)
    return v


def default(ty):
    if ty == "BOOL":
        return False
    if ty in REAL_TYPES:
        return 0.0
    if ty == "STRING":
        return ""
    return 0


# ------------------------------------------------------------------ function blocks
class FB:
    INPUTS: tuple = ()
    OUTPUTS: tuple = ()

    def __init__(self):
        for n in self.INPUTS:
            setattr(self, n, 0 if n in ("PT", "PV") else False)
        for n in self.OUTPUTS:
            setattr(self, n, 0 if n in ("ET", "CV") else False)

    def get(self, name):
        if name in self.INPUTS or name in self.OUTPUTS:
            return getattr(self, name)
        raise STError(f"{type(self).__name__} has no member {name}")

    def set(self, name, v):
        if name not in self.INPUTS and name not in self.OUTPUTS:
            raise STError(f"{type(self).__name__} has no input {name}")
        setattr(self, name, v)

    def run(self, dt):
        raise NotImplementedError


class TON(FB):
    INPUTS = ("IN", "PT")
    OUTPUTS = ("Q", "ET")

    def run(self, dt):
        if self.IN:
            self.ET = min(int(self.PT), self.ET + dt)
            self.Q = self.ET >= int(self.PT)
        else:
            self.ET, self.Q = 0, False


class TOF(FB):
    INPUTS = ("IN", "PT")
    OUTPUTS = ("Q", "ET")

    def run(self, dt):
        if self.IN:
            self.Q, self.ET = True, 0
        elif self.Q:
            self.ET = min(int(self.PT), self.ET + dt)
            if self.ET >= int(self.PT):
                self.Q = False


class TP(FB):
    INPUTS = ("IN", "PT")
    OUTPUTS = ("Q", "ET")

    def __init__(self):
        super().__init__()
        self._prev = False

    def run(self, dt):
        if self.Q:
            self.ET = min(int(self.PT), self.ET + dt)
            if self.ET >= int(self.PT):
                self.Q = False
        elif self.IN and not self._prev:
            self.Q, self.ET = True, 0
        elif not self.IN and self.ET >= int(self.PT):
            self.ET = 0
        self._prev = bool(self.IN)


class R_TRIG(FB):
    INPUTS = ("CLK",)
    OUTPUTS = ("Q",)

    def __init__(self):
        super().__init__()
        self._m = False

    def run(self, dt):
        self.Q = bool(self.CLK) and not self._m
        self._m = bool(self.CLK)


class F_TRIG(FB):
    INPUTS = ("CLK",)
    OUTPUTS = ("Q",)

    def __init__(self):
        super().__init__()
        self._m = False

    def run(self, dt):
        self.Q = (not self.CLK) and self._m
        self._m = bool(self.CLK)


class CTU(FB):
    INPUTS = ("CU", "R", "PV")
    OUTPUTS = ("Q", "CV")

    def __init__(self):
        super().__init__()
        self._m = False

    def run(self, dt):
        if self.R:
            self.CV = 0
        elif self.CU and not self._m:
            self.CV += 1
        self._m = bool(self.CU)
        self.Q = self.CV >= int(self.PV)


class CTD(FB):
    INPUTS = ("CD", "LD", "PV")
    OUTPUTS = ("Q", "CV")

    def __init__(self):
        super().__init__()
        self._m = False

    def run(self, dt):
        if self.LD:
            self.CV = int(self.PV)
        elif self.CD and not self._m:
            self.CV -= 1
        self._m = bool(self.CD)
        self.Q = self.CV <= 0


class CTUD(FB):
    INPUTS = ("CU", "CD", "R", "LD", "PV")
    OUTPUTS = ("QU", "QD", "CV")

    def __init__(self):
        super().__init__()
        self.PV = 0
        self.CV = 0
        self._mu = self._md = False

    def run(self, dt):
        if self.R:
            self.CV = 0
        elif self.LD:
            self.CV = int(self.PV)
        else:
            if self.CU and not self._mu:
                self.CV += 1
            if self.CD and not self._md:
                self.CV -= 1
        self._mu, self._md = bool(self.CU), bool(self.CD)
        self.QU = self.CV >= int(self.PV)
        self.QD = self.CV <= 0


class SR(FB):
    INPUTS = ("S1", "R")
    OUTPUTS = ("Q1",)

    def run(self, dt):
        self.Q1 = bool(self.S1) or (not self.R and self.Q1)


class RS(FB):
    INPUTS = ("S", "R1")
    OUTPUTS = ("Q1",)

    def run(self, dt):
        self.Q1 = (not self.R1) and (bool(self.S) or self.Q1)


FB_TYPES = {c.__name__: c for c in (TON, TOF, TP, R_TRIG, F_TRIG, CTU, CTD, CTUD, SR, RS)}

DEVICE_RE = re.compile(r"^([XYMD])(\d{1,4})$")


class Exit(Exception):
    pass


class Return(Exception):
    pass


# ------------------------------------------------------------------ program state
class Program:
    """A compiled program. Variables live in `self.vars` (upper-case names)."""

    def __init__(self, decls, body, src):
        self.decls = decls          # name -> (type, dims or None)
        self.vars = {}
        self.dev = {}               # device name -> value
        self.body = body
        self.src = src
        self.dt = 10
        self.budget = 0
        self.time_ms = 0
        for name, (ty, dims, init) in decls.items():
            self.vars[name] = self._alloc(ty, dims, init)

    def _alloc(self, ty, dims, init):
        if dims:
            (lo, hi), rest = dims[0], dims[1:]
            if hi < lo or hi - lo > 100000:
                raise STError(f"bad array bounds {lo}..{hi}")
            items = [self._alloc(ty, rest, None) for _ in range(hi - lo + 1)]
            if init is not None:
                for i, v in enumerate(init[: len(items)]):
                    items[i] = coerce(v, ty)
            return ArrayVal(lo, items, ty)
        if ty in FB_TYPES:
            return FB_TYPES[ty]()
        return coerce(init, ty) if init is not None else default(ty)

    # device access ------------------------------------------------------
    def read(self, name):
        return self.dev.get(name, 0 if name[0] == "D" else False)

    def write(self, name, v):
        self.dev[name] = bool(v) if name[0] in "XYM" else wrap_int(v if not isinstance(v, float) else int(v), "DINT")

    def scan(self, dt_ms=10, budget=200000):
        self.dt = dt_ms
        self.budget = budget
        try:
            for st in self.body:
                st()
        except Return:
            pass
        except Exit:
            pass
        self.time_ms += dt_ms

    def tick(self):
        self.budget -= 1
        if self.budget < 0:
            raise STError("scan watchdog: program did not finish its scan (endless loop?)")


class ArrayVal:
    __slots__ = ("lo", "items", "ty")

    def __init__(self, lo, items, ty):
        self.lo, self.items, self.ty = lo, items, ty

    def idx(self, i):
        j = int(i) - self.lo
        if not 0 <= j < len(self.items):
            raise STError(f"array index {i} out of bounds {self.lo}..{self.lo + len(self.items) - 1}")
        return j


# ------------------------------------------------------------------ parser + compiler
class Parser:
    def __init__(self, src):
        self.toks = lex(src)
        self.i = 0
        self.src = src
        self.decls = {}
        self.consts = set()
        self.P = None  # Program, set before compiling bodies

    # token helpers
    @property
    def t(self):
        return self.toks[self.i]

    def peek(self, k=1):
        return self.toks[min(self.i + k, len(self.toks) - 1)]

    def next(self):
        t = self.toks[self.i]
        self.i += 1
        return t

    def is_kw(self, *kws):
        return self.t.kind == "kw" and self.t.val in kws

    def is_op(self, *ops):
        return self.t.kind == "op" and self.t.val in ops

    def expect_kw(self, kw):
        if not self.is_kw(kw):
            raise STError(f"expected {kw}, found {self.t.text or 'end of file'!r}", self.t.line)
        return self.next()

    def expect_op(self, op):
        if not self.is_op(op):
            raise STError(f"expected '{op}', found {self.t.text or 'end of file'!r}", self.t.line)
        return self.next()

    def expect_id(self):
        if self.t.kind != "id":
            raise STError(f"expected a name, found {self.t.text or 'end of file'!r}", self.t.line)
        return self.next().val

    def opt_semi(self):
        while self.is_op(";"):
            self.next()

    # top level -------------------------------------------------------------
    def parse(self):
        stmts_src = []
        if self.is_kw("PROGRAM"):
            self.next()
            self.expect_id()
        while self.is_kw("VAR", "VAR_GLOBAL", "VAR_INPUT", "VAR_OUTPUT", "VAR_IN_OUT", "VAR_TEMP", "VAR_EXTERNAL"):
            self.parse_var_block()
        start = self.i
        # statements are parsed after Program exists so closures can bind to it
        self.P = Program(self.decls, [], self.src)
        body = self.parse_stmts(("END_PROGRAM",), allow_eof=True)
        if self.is_kw("END_PROGRAM"):
            self.next()
            self.opt_semi()
        if self.t.kind != "eof":
            raise STError(f"unexpected {self.t.text!r} after END_PROGRAM", self.t.line)
        self.P.body = body
        return self.P

    def parse_var_block(self):
        self.next()
        const = False
        while self.is_kw("CONSTANT", "RETAIN", "PERSISTENT", "NON_RETAIN"):
            const = const or self.t.val == "CONSTANT"
            self.next()
        while not self.is_kw("END_VAR"):
            if self.t.kind == "eof":
                raise STError("missing END_VAR", self.t.line)
            line = self.t.line
            names = [self.expect_id()]
            while self.is_op(","):
                self.next()
                names.append(self.expect_id())
            if self.is_kw("AT"):  # accept and ignore located variables (%IX0.0 etc.)
                self.next()
                while not self.is_op(":"):
                    self.next()
            self.expect_op(":")
            ty, dims = self.parse_type()
            init = None
            if self.is_op(":="):
                self.next()
                init = self.parse_init(dims)
            self.expect_op(";")
            for n in names:
                if n in self.decls:
                    raise STError(f"{n} declared twice", line)
                if DEVICE_RE.match(n):
                    raise STError(f"{n} is a device name (X/Y/M/D) and cannot be redeclared", line)
                self.decls[n] = (ty, dims, init)
                if const:
                    self.consts.add(n)
        self.next()
        self.opt_semi()

    def parse_type(self):
        if self.is_kw("ARRAY"):
            self.next()
            self.expect_op("[")
            dims = []
            while True:
                lo = self.const_int()
                self.expect_op("..")
                hi = self.const_int()
                dims.append((lo, hi))
                if self.is_op(","):
                    self.next()
                    continue
                break
            self.expect_op("]")
            self.expect_kw("OF")
            ty, more = self.parse_type()
            return ty, dims + (more or [])
        line = self.t.line
        ty = self.expect_id()
        if ty == "STRING" and self.is_op("[", "("):
            self.next()
            self.const_int()
            self.next()
        if ty not in SCALARS and ty not in FB_TYPES:
            raise STError(f"unknown type {ty}", line)
        return ty, None

    def const_int(self):
        neg = False
        if self.is_op("-"):
            self.next()
            neg = True
        t = self.next()
        if t.kind == "num" and isinstance(t.val, int):
            return -t.val if neg else t.val
        if t.kind == "id" and t.val in self.decls and self.decls[t.val][2] is not None:
            v = int(self.decls[t.val][2])
            return -v if neg else v
        raise STError("expected an integer constant", t.line)

    def parse_init(self, dims):
        if dims and self.is_op("["):
            self.next()
            vals = []
            while not self.is_op("]"):
                # n(v) repetition
                v = self.const_value()
                if self.is_op("("):
                    self.next()
                    rep = self.const_value()
                    self.expect_op(")")
                    vals.extend([rep] * int(v))
                else:
                    vals.append(v)
                if self.is_op(","):
                    self.next()
            self.next()
            return vals
        return self.const_value()

    def const_value(self):
        neg = False
        if self.is_op("-"):
            self.next()
            neg = True
        t = self.next()
        if t.kind != "num":
            if t.kind == "id" and t.val in self.decls and self.decls[t.val][2] is not None:
                v = self.decls[t.val][2]
            else:
                raise STError("initial values must be constants", t.line)
        else:
            v = t.val
        return -v if neg else v

    # statements --------------------------------------------------------------
    def parse_stmts(self, enders, allow_eof=False, case_mode=False):
        out = []
        while True:
            self.opt_semi()
            if self.t.kind == "eof":
                if allow_eof:
                    return out
                raise STError(f"unexpected end of file (missing {' / '.join(enders)}?)", self.t.line)
            if self.is_kw(*enders):
                return out
            if case_mode and self.looks_like_case_label():
                return out
            out.append(self.parse_stmt())

    def looks_like_case_label(self):
        j = self.i
        if self.toks[j].kind == "op" and self.toks[j].val == "-":
            j += 1
        if self.toks[j].kind not in ("num", "id"):
            return False
        nxt = self.toks[j + 1]
        return nxt.kind == "op" and nxt.val in (":", ",", "..")

    def parse_stmt(self):
        t = self.t
        line = t.line
        P = self.P
        if t.kind == "kw":
            k = t.val
            if k == "IF":
                return self.parse_if()
            if k == "CASE":
                return self.parse_case()
            if k == "FOR":
                return self.parse_for()
            if k == "WHILE":
                self.next()
                cond = self.parse_expr()
                self.expect_kw("DO")
                body = self.parse_stmts(("END_WHILE",))
                self.next()
                self.opt_semi()

                def f_while():
                    try:
                        while cond():
                            P.tick()
                            for s in body:
                                s()
                    except Exit:
                        pass
                return f_while
            if k == "REPEAT":
                self.next()
                body = self.parse_stmts(("UNTIL",))
                self.next()
                cond = self.parse_expr()
                self.expect_kw("END_REPEAT")
                self.opt_semi()

                def f_repeat():
                    try:
                        while True:
                            P.tick()
                            for s in body:
                                s()
                            if cond():
                                break
                    except Exit:
                        pass
                return f_repeat
            if k == "EXIT":
                self.next()
                self.opt_semi()

                def f_exit():
                    raise Exit()
                return f_exit
            if k == "RETURN":
                self.next()
                self.opt_semi()

                def f_ret():
                    raise Return()
                return f_ret
            raise STError(f"unexpected {t.text}", line)
        if t.kind != "id":
            raise STError(f"unexpected {t.text!r}", line)
        # assignment or FB call
        if self.peek().kind == "op" and self.peek().val == "(":
            name = self.next().val
            fn = self.parse_fb_call(name, line)
            self.expect_op(";")
            return fn
        target = self.parse_lvalue()
        self.expect_op(":=")
        rhs = self.parse_expr()
        self.expect_op(";")
        return self.make_assign(target, rhs, line)

    def parse_lvalue(self):
        line = self.t.line
        name = self.expect_id()
        idx = None
        member = None
        if self.is_op("["):
            self.next()
            idx = [self.parse_expr()]
            while self.is_op(","):
                self.next()
                idx.append(self.parse_expr())
            self.expect_op("]")
        if self.is_op("."):
            self.next()
            member = self.expect_id()
        if name in self.consts:
            raise STError(f"cannot assign to constant {name}", line)
        return (name, idx, member, line)

    def make_assign(self, target, rhs, line):
        name, idx, member, _ = target
        P = self.P
        if DEVICE_RE.match(name) and name not in self.decls:
            if idx or member:
                raise STError(f"device {name} has no index or member", line)
            if name[0] == "X":
                raise STError(f"{name} is an input; programs cannot write inputs", line)

            def f_dev():
                P.write(name, rhs())
            return f_dev
        if name not in self.decls:
            raise STError(f"undeclared variable {name}", line)
        ty, dims, _ = self.decls[name]
        if member:
            if ty not in FB_TYPES and not dims:
                raise STError(f"{name} has no members", line)
            if idx:
                def f_mem_idx():
                    arr = P.vars[name]
                    inst = _index(arr, [e() for e in idx])
                    inst.set(member, rhs())
                return f_mem_idx

            def f_mem():
                P.vars[name].set(member, rhs())
            return f_mem
        if idx:
            if not dims:
                raise STError(f"{name} is not an array", line)

            def f_idx():
                arr = P.vars[name]
                ii = [e() for e in idx]
                for k in ii[:-1]:
                    arr = arr.items[arr.idx(k)]
                arr.items[arr.idx(ii[-1])] = coerce(rhs(), ty)
            return f_idx
        if dims or ty in FB_TYPES:
            raise STError(f"cannot assign to {name} as a whole", line)

        def f_var():
            P.vars[name] = coerce(rhs(), ty)
        return f_var

    def parse_fb_call(self, name, line):
        P = self.P
        if name not in self.decls or self.decls[name][0] not in FB_TYPES:
            raise STError(f"{name} is not a function block instance", line)
        self.expect_op("(")
        ins, outs = [], []
        while not self.is_op(")"):
            pname = self.expect_id()
            if self.is_op(":="):
                self.next()
                ins.append((pname, self.parse_expr()))
            elif self.is_op("=>"):
                self.next()
                outs.append((pname, self.parse_lvalue()))
            else:
                raise STError("function block calls need named parameters (IN := ...)", line)
            if self.is_op(","):
                self.next()
        self.next()
        cls = FB_TYPES[self.decls[name][0]]
        for p, _ in ins:
            if p not in cls.INPUTS:
                raise STError(f"{cls.__name__} has no input {p}", line)
        out_assigns = []
        for p, lv in outs:
            if p not in cls.OUTPUTS:
                raise STError(f"{cls.__name__} has no output {p}", line)
            out_assigns.append(self.make_assign(lv, (lambda p=p: P.vars[name].get(p)), line))

        def f_call():
            inst = P.vars[name]
            for p, e in ins:
                inst.set(p, e())
            inst.run(P.dt)
            for a in out_assigns:
                a()
        return f_call

    def parse_if(self):
        self.next()
        branches = []
        cond = self.parse_expr()
        self.expect_kw("THEN")
        body = self.parse_stmts(("ELSIF", "ELSE", "END_IF"))
        branches.append((cond, body))
        els = []
        while True:
            if self.is_kw("ELSIF"):
                self.next()
                c = self.parse_expr()
                self.expect_kw("THEN")
                b = self.parse_stmts(("ELSIF", "ELSE", "END_IF"))
                branches.append((c, b))
            elif self.is_kw("ELSE"):
                self.next()
                els = self.parse_stmts(("END_IF",))
            else:
                break
        self.expect_kw("END_IF")
        self.opt_semi()

        def f_if():
            for c, b in branches:
                if c():
                    for s in b:
                        s()
                    return
            for s in els:
                s()
        return f_if

    def parse_case(self):
        self.next()
        sel = self.parse_expr()
        self.expect_kw("OF")
        arms = []
        els = []
        while True:
            self.opt_semi()
            if self.is_kw("END_CASE"):
                break
            if self.is_kw("ELSE"):
                self.next()
                els = self.parse_stmts(("END_CASE",))
                break
            labels = []
            while True:
                a = self.parse_add()
                if self.is_op(".."):
                    self.next()
                    b = self.parse_add()
                    labels.append((a, b))
                else:
                    labels.append((a, None))
                if self.is_op(","):
                    self.next()
                    continue
                break
            self.expect_op(":")
            body = self.parse_stmts(("END_CASE", "ELSE"), case_mode=True)
            arms.append((labels, body))
        self.expect_kw("END_CASE")
        self.opt_semi()

        def f_case():
            v = sel()
            for labels, body in arms:
                for a, b in labels:
                    if (b is None and v == a()) or (b is not None and a() <= v <= b()):
                        for s in body:
                            s()
                        return
            for s in els:
                s()
        return f_case

    def parse_for(self):
        P = self.P
        self.next()
        line = self.t.line
        var = self.expect_id()
        if var not in self.decls or self.decls[var][0] not in INT_RANGES:
            raise STError(f"FOR variable {var} must be a declared integer", line)
        ty = self.decls[var][0]
        self.expect_op(":=")
        start = self.parse_expr()
        self.expect_kw("TO")
        end = self.parse_expr()
        step = (lambda: 1)
        if self.is_kw("BY"):
            self.next()
            step = self.parse_expr()
        self.expect_kw("DO")
        body = self.parse_stmts(("END_FOR",))
        self.next()
        self.opt_semi()

        def f_for():
            P.vars[var] = coerce(start(), ty)
            e = end()
            st = step()
            if st == 0:
                raise STError("FOR step is 0", line)
            try:
                while (P.vars[var] <= e) if st > 0 else (P.vars[var] >= e):
                    P.tick()
                    for s in body:
                        s()
                    P.vars[var] = coerce(P.vars[var] + st, ty)
            except Exit:
                pass
        return f_for

    # expressions --------------------------------------------------------------
    def parse_expr(self):
        return self.parse_or()

    def _bin(self, nxt, ops, fn_map):
        left = nxt()
        while (self.t.kind == "kw" and self.t.val in ops) or (self.t.kind == "op" and self.t.val in ops):
            op = self.next().val
            right = nxt()
            left = fn_map(op, left, right)
        return left

    def parse_or(self):
        return self._bin(self.parse_xor, ("OR",), lambda op, a, b: _logic(a, b, "OR"))

    def parse_xor(self):
        return self._bin(self.parse_and, ("XOR",), lambda op, a, b: _logic(a, b, "XOR"))

    def parse_and(self):
        return self._bin(self.parse_eq, ("AND", "&"), lambda op, a, b: _logic(a, b, "AND"))

    def parse_eq(self):
        def mk(op, a, b):
            if op == "=":
                return lambda: a() == b()
            return lambda: a() != b()
        return self._bin(self.parse_rel, ("=", "<>"), mk)

    def parse_rel(self):
        def mk(op, a, b):
            return {"<": lambda: a() < b(), ">": lambda: a() > b(),
                    "<=": lambda: a() <= b(), ">=": lambda: a() >= b()}[op]
        return self._bin(self.parse_add, ("<", ">", "<=", ">="), mk)

    def parse_add(self):
        def mk(op, a, b):
            if op == "+":
                return lambda: a() + b()
            return lambda: a() - b()
        return self._bin(self.parse_mul, ("+", "-"), mk)

    def parse_mul(self):
        line = self.t.line

        def mk(op, a, b):
            if op == "*":
                return lambda: a() * b()
            if op == "/":
                def div():
                    x, y = a(), b()
                    if y == 0:
                        raise STError("division by zero", line)
                    if isinstance(x, (int, bool)) and isinstance(y, (int, bool)):
                        q = abs(int(x)) // abs(int(y))
                        return q if (x >= 0) == (y >= 0) else -q
                    return x / y
                return div

            def mod():
                x, y = int(a()), int(b())
                if y == 0:
                    raise STError("MOD by zero", line)
                r = abs(x) % abs(y)
                return r if x >= 0 else -r
            return mod
        return self._bin(self.parse_pow, ("*", "/", "MOD"), mk)

    def parse_pow(self):
        left = self.parse_unary()
        if self.is_op("**"):
            self.next()
            right = self.parse_pow()
            return lambda: float(left()) ** float(right())
        return left

    def parse_unary(self):
        if self.is_kw("NOT"):
            self.next()
            e = self.parse_unary()

            def f_not():
                v = e()
                return (not v) if isinstance(v, bool) else ~int(v)
            return f_not
        if self.is_op("-"):
            self.next()
            e = self.parse_unary()
            return lambda: -e()
        if self.is_op("+"):
            self.next()
            return self.parse_unary()
        return self.parse_primary()

    def parse_primary(self):
        t = self.t
        P = self.P
        line = t.line
        if t.kind == "num":
            self.next()
            v = t.val
            return lambda: v
        if t.kind == "str":
            self.next()
            v = t.val
            return lambda: v
        if self.is_op("("):
            self.next()
            e = self.parse_expr()
            self.expect_op(")")
            return e
        if t.kind != "id":
            raise STError(f"unexpected {t.text or 'end of file'!r} in expression", line)
        name = self.next().val
        if self.is_op("("):
            return self.parse_func(name, line)
        if DEVICE_RE.match(name) and name not in self.decls:
            if self.is_op("[", "."):
                raise STError(f"device {name} has no index or member", line)
            return lambda: P.read(name)
        if name not in self.decls:
            raise STError(f"undeclared variable {name}", line)
        ty, dims, _ = self.decls[name]
        getter = lambda: P.vars[name]
        if self.is_op("["):
            self.next()
            idx = [self.parse_expr()]
            while self.is_op(","):
                self.next()
                idx.append(self.parse_expr())
            self.expect_op("]")
            base = getter
            getter = lambda: _index(base(), [e() for e in idx])
        if self.is_op("."):
            self.next()
            member = self.expect_id()
            cls = FB_TYPES.get(ty)
            if cls is None:
                raise STError(f"{name} has no member {member}", line)
            if member not in cls.INPUTS and member not in cls.OUTPUTS:
                raise STError(f"{ty} has no member {member}", line)
            base2 = getter
            return lambda: base2().get(member)
        return getter

    def parse_func(self, name, line):
        self.expect_op("(")
        args = []
        while not self.is_op(")"):
            if self.t.kind == "id" and self.peek().kind == "op" and self.peek().val == ":=":
                self.next()
                self.next()
            args.append(self.parse_expr())
            if self.is_op(","):
                self.next()
        self.next()
        if name in self.decls and self.decls[name][0] in FB_TYPES:
            raise STError(f"{name} is a function block; call it as a statement", line)
        return _builtin(name, args, line)


def _index(arr, ii):
    for k in ii:
        if not isinstance(arr, ArrayVal):
            raise STError("too many indices")
        arr = arr.items[arr.idx(k)]
    return arr


def _logic(a, b, op):
    def f():
        x = a()
        if op == "AND":
            if isinstance(x, bool):
                return x and bool(b())
            return int(x) & int(b())
        if op == "OR":
            if isinstance(x, bool):
                return x or bool(b())
            return int(x) | int(b())
        y = b()
        if isinstance(x, bool) and isinstance(y, bool):
            return x != y
        return int(x) ^ int(y)
    return f


def _round_half_even(v):
    return int(round(v))


def _builtin(name, args, line):
    n = len(args)

    def need(k):
        if n != k:
            raise STError(f"{name} takes {k} arguments, got {n}", line)

    if name == "ABS":
        need(1)
        a = args[0]
        return lambda: abs(a())
    if name == "SQRT":
        need(1)
        a = args[0]
        return lambda: math.sqrt(a())
    if name in ("EXP", "LN", "LOG"):
        need(1)
        a = args[0]
        f = {"EXP": math.exp, "LN": math.log, "LOG": math.log10}[name]
        return lambda: f(a())
    if name in ("MIN", "MAX"):
        if n < 2:
            raise STError(f"{name} needs at least 2 arguments", line)
        f = min if name == "MIN" else max
        return lambda: f(x() for x in args)
    if name == "LIMIT":
        need(3)
        mn, v, mx = args
        return lambda: max(mn(), min(v(), mx()))
    if name == "SEL":
        need(3)
        g, a, b = args
        return lambda: b() if g() else a()
    if name == "MUX":
        k, rest = args[0], args[1:]

        def mux():
            i = int(k())
            if not 0 <= i < len(rest):
                raise STError("MUX selector out of range", line)
            return rest[i]()
        return mux
    if name == "TRUNC":
        need(1)
        a = args[0]
        return lambda: int(a())
    if name in ("SHL", "SHR"):
        need(2)
        a, b = args
        return (lambda: int(a()) << int(b())) if name == "SHL" else (lambda: int(a()) >> int(b()))
    m = re.match(r"^([A-Z]+)_TO_([A-Z]+)$", name)
    if m:
        need(1)
        src, dst = m.groups()
        a = args[0]
        if dst == "BOOL":
            return lambda: bool(a())
        if dst in REAL_TYPES:
            return lambda: float(a())
        if dst in INT_RANGES:
            if src in REAL_TYPES:
                return lambda: wrap_int(_round_half_even(a()), dst)
            return lambda: wrap_int(int(a()), dst)
        raise STError(f"unsupported conversion {name}", line)
    raise STError(f"unknown function {name}", line)


def compile_program(src: str) -> Program:
    return Parser(src).parse()
