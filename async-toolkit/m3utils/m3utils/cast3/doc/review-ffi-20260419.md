# Critical Review: FFI/FPI Demo Quality

Date: April 19, 2026.
Agent: B.

Review of `cast3/cast3c/tests/interop/` — 5 demos, 16 files.

---

## 1. Parse Status

| Demo | File | Parses? |
|------|------|---------|
| 1 | ffi_m3_hamming.cast3 | **OK** |
| 2 | ffi_scheme_hamming.cast3 | **OK** |
| 3 | ffi_elab_time.cast3 | **OK** |
| 4 | fpi_host_model.cast3 | **OK** |
| 5 | fpi_testbench.cast3 | **OK** |

All 5 parse through cast3fe. However, none include the binding
clause (`= m3 "..."` / `= scheme "..."`) because the parser has
a conflict on `ext_proc_bind` and `reveal_ext_proc`. The demos
work around this by declaring external procedures without
bindings and providing hand-written `.expected.sexp` files
showing the intended output WITH bindings.

**Finding #1 (HIGH)**: The demos do not actually demonstrate
the binding syntax because the parser can't parse it. The
external procedures are declared but never bound to an
implementation. This means the demos cannot be compiled through
cast3c end-to-end — they are structural sketches, not runnable
tests.

---

## 2. M3 Implementations — SRC-RR-113 Style

SRC-RR-113 (Modula-3 coding style) requires:
- 2-space indentation
- PascalCase for procedures, types
- Procedures bracketed with `BEGIN ... END Name`
- Comments with `(* ... *)`
- Module body has `BEGIN END Name.`
- No excessive abbreviation

### HammingM3.m3

| Criterion | Status |
|-----------|--------|
| 2-space indent | OK |
| PascalCase | `Weight` — OK |
| `BEGIN ... END Weight` | OK |
| Module body | `BEGIN END HammingM3.` — OK |
| Comments | Adequate |
| IMPORT order | `Word` — OK (single import) |

**Minor**: `VAR v := n; count : CARDINAL := 0;` on one line —
SRC style prefers each VAR on its own line. Acceptable in a
short procedure.

**Correct.**

### HostModelM3.m3

| Criterion | Status |
|-----------|--------|
| 2-space indent | OK |
| PascalCase | `Run` — OK |
| Module body | `BEGIN END HostModelM3.` — OK |
| IMPORT grouping | Cast* imports, then Atom, IO, Fmt, Word — OK |

**Finding #2 (MEDIUM)**: Module-level VAR for `CmdAtom` and
`RespAtom` makes these allocations happen at program start.
SRC style prefers local constants via `CONST` inside the
procedure, or at least `READONLY` if they must be module-level.
However, `Atom.FromText` returns a reference so it can't be
`CONST` in M3. The module-level VAR pattern is the standard
M3 idiom for atoms. **Acceptable.**

**Finding #3 (MEDIUM)**: Line 37 has a redundant NARROW:
```
val := CastM3.ToCardinal(NARROW(cmd, CastObject.T));
```
`cmd` is already declared as `CastObject.T`, so the NARROW
is a no-op. It should be just:
```
val := CastM3.ToCardinal(cmd);
```
Wait — `CastM3.ToCardinal` takes `CastOrdinal.T`, not
`CastObject.T`. The NARROW should be to `CastOrdinal.T`:
```
val := CastM3.ToCardinal(NARROW(cmd, CastOrdinal.T));
```
**The current code NARROWs to the wrong type.** The NARROW to
`CastObject.T` is indeed a no-op (already that type). The
procedure call then passes a `CastObject.T` where
`CastOrdinal.T` is expected. In M3, this is a compile-time
type error unless `CastOrdinal.T` is a subtype of the
parameter type. Since `CastM3.ToCardinal` expects
`CastOrdinal.T` and the actual is `CastObject.T`, this would
**fail to compile** in strict M3.

**Finding #3 (HIGH)**: `NARROW(cmd, CastObject.T)` should be
`NARROW(cmd, CastOrdinal.T)`. Same bug in AdderTbM3.m3 line 64.

### AdderTbM3.m3

| Criterion | Status |
|-----------|--------|
| 2-space indent | OK |
| PascalCase | `Run`, `Rand` — OK |
| Module body | OK |
| IMPORT grouping | OK |
| CONST section | `NumTests`, `Mask`, `SumMask` — OK, named constants |

**Finding #4 (LOW)**: Module-level mutable `seed` for the PRNG
is not thread-safe. Since foreign processes run on their own
thread, a shared `seed` would be racy if two testbenches ran
concurrently. For a single-testbench demo this is fine.

**Finding #5 (HIGH)**: Same NARROW bug as HostModelM3.m3:
```
got := CastM3.ToCardinal(NARROW(result, CastObject.T));
```
Should be:
```
got := CastM3.ToCardinal(NARROW(result, CastOrdinal.T));
```

---

## 3. CastPort / CastProcess API Usage

### CastPort API (from CastPort.i3)

```
PROCEDURE Send (p : T; val : CastObject.T);
PROCEDURE Recv (p : T) : CastObject.T;
```

### Usage in demos

| Demo | API call | Correct? |
|------|----------|----------|
| 4 (HostModel) | `CastPort.Recv(cmdPort)` | **OK** — returns CastObject.T |
| 4 (HostModel) | `CastPort.Send(respPort, CastM3.FromCardinal(resp))` | **OK** — FromCardinal returns CastNumeric.T which is a subtype of CastObject.T |
| 5 (AdderTb) | `CastPort.Send(aPort, CastM3.FromCardinal(a))` | **OK** |
| 5 (AdderTb) | `CastPort.Recv(sPort)` | **OK** |

### CastProcess API (from CastProcess.i3)

```
TYPE Entry = PROCEDURE (ports : AtomCastPortTbl.T);
```

### Usage in demos

| Demo | Entry signature | Matches? |
|------|----------------|----------|
| 4 | `PROCEDURE Run (ports : AtomCastPortTbl.T)` | **OK** |
| 5 | `PROCEDURE Run (ports : AtomCastPortTbl.T)` | **OK** |

### Port lookup via AtomCastPortTbl

```
ports.get(atom, VAR port) : BOOLEAN
```

Usage: `found := ports.get(CmdAtom, cmdPort)` — **OK**, standard
Table.get pattern.

**Finding #6 (MEDIUM)**: The demos use `<*ASSERT found*>` for
port lookup failure. DESIGN.md says "all errors abort
(Process.Crash), no exceptions." `<*ASSERT*>` is a different
mechanism — it's a checked runtime error that produces a
traceback but is not `Process.Crash`. For consistency with the
Cast* library's error convention, these should use:
```
IF NOT ports.get(CmdAtom, cmdPort) THEN
  Process.Crash("HostModelM3: port 'Cmd' not found");
END;
```

---

## 4. Scheme Integration — Realistic?

### hamming-weight.scm

The Scheme implementation uses `bitwise-and` which is a standard
R7RS procedure but **not available in mscheme**. mscheme is a
minimal Scheme interpreter from the CM3 tree (`m3-scheme/`). It
does not implement `bitwise-and`.

**Finding #7 (HIGH)**: `bitwise-and` is not an mscheme built-in.
mscheme provides limited bitwise operations. The correct mscheme
approach would be to use the mscheme-specific `mpz` bindings or
to implement bitwise-and via arithmetic:
```scheme
(define (bitwise-and a b)
  ;; mscheme workaround: use mpz operations
  (mpz-and a b))
```
or use the DynamicInt Scheme interface that cspc already provides.

**Finding #8 (MEDIUM)**: The demo's CHP-3 side declares the
external procedure but there is no mechanism shown for loading
the `.scm` file. mscheme loads files via `(load "path")`.
The demo should explain how the Scheme file gets loaded into
the mscheme environment that the cast3c runtime uses.

**Finding #9 (LOW)**: The comment says "mscheme runtime
converts between CHP-3 types and Scheme values at the call
boundary" but no such conversion layer exists yet. The cspc
Scheme integration (`SchemeStubs`/`Smodule`) uses a different
mechanism (DynamicInt, not Cast* types). The demo implies a
Cast*-based Scheme FFI that doesn't exist.

---

## 5. Coverage Assessment

### What's covered

| Use case | Demo | Quality |
|----------|------|---------|
| FFI: M3 pure function | Demo 1 (hamming) | Good |
| FFI: Scheme pure function | Demo 2 (scheme hamming) | Sketch only |
| FFI: elaboration-time const | Demo 3 (ECC) | Sketch (hardcoded result) |
| FPI: M3 foreign process (server) | Demo 4 (host model) | Good pattern |
| FPI: M3 testbench driving DUT | Demo 5 (adder tb) | Good pattern |

### What's missing

| # | Missing demo | Priority |
|---|-------------|----------|
| 1 | **FFI with record types** — passing a CHP-3 record to M3. How does the Cast* boundary handle `CastRecord.T`? The demos only pass integers. | HIGH |
| 2 | **FFI with enum types** — passing a CHP-3 enum value. How does `CastEnum.T` cross the boundary? | HIGH |
| 3 | **FFI error handling** — what happens when an external procedure crashes? Does Process.Crash propagate correctly? | MEDIUM |
| 4 | **FFI type mismatch** — what happens if CHP sends a string where M3 expects an integer? Does the NARROW fail gracefully? | MEDIUM |
| 5 | **FPI with probe/peek** — Demo 4/5 only use Send/Recv. No demo uses `CastPort.Probe` or `CastPort.Peek` for nondeterministic selection. | MEDIUM |
| 6 | **FPI termination** — Demo 4 loops forever. How does the foreign process terminate gracefully when the simulation ends? | MEDIUM |
| 7 | **FPI multi-process** — Demo with two foreign processes communicating via CHP channels (M3 ↔ CHP ↔ M3). | LOW |
| 8 | **FFI with C binding** — the manual mentions `= c "function"` but no demo exists. | LOW |
| 9 | **FFI bidirectional** — a procedure with both input and output formal parameters (`+-` direction). | LOW |
| 10 | **Subcells wiring of external process** — Demo 4/5 .cast3 files don't include the top-level subcells block because the external process reveal doesn't parse. The `.expected.sexp` files also don't include subcells wiring for the external process. | HIGH |

---

## 6. Expected S-expression Quality

### ffi_m3_hamming.expected.sexp

| Check | Status |
|-------|--------|
| Well-formed S-expression | OK |
| Binding clause present | Yes: `(binding "m3" "HammingM3.Weight")` — OK |
| Matches sexp-schema.md | `(func-external ... (binding ...))` — matches schema |
| Import handling | `(import "HammingTypes")` and `(import "HammingLib")` — correct |
| Qualified call | `(call-qualified "HammingLib" "hamming_weight" ...)` — correct |

**Finding #10 (LOW)**: The expected sexp shows `(binding "m3"
"HammingM3.Weight")` — this matches the grammar's
`T_IDENT T_STRING_LIT` pattern where "m3" is the language
identifier. But "m3" is also a valid M3 identifier, not a
reserved word. The parser would need to accept arbitrary
identifiers as language tags, which it does.

### fpi_host_model.expected.sexp

| Check | Status |
|-------|--------|
| External process reveal | `(reveal "T" (external-process (binding "m3" "HostModelM3.Run")))` — OK |
| Module has HostModel | Yes, with `(exports "HostModel")` but no import — OK for an external process |

**Finding #11 (MEDIUM)**: The HostModel module in the expected
sexp has no import of HostTypes, but the interface does. In the
actual .cast3 file, the HostModel module doesn't exist (only
the interface and the Requester module are parseable). The
expected sexp should include `(import "HostTypes")` in the
HostModel module for consistency with the interface's import.

### fpi_testbench.expected.sexp

The AdderTestbench module in expected sexp:
```
(module "AdderTestbench" (exports "AdderTestbench")
  (reveal "T" (external-process (binding "m3" "AdderTbM3.Run"))))
```

**Finding #12 (MEDIUM)**: This module has no imports, but the
interface imports AdderTypes. The module should probably import
AdderTypes for type consistency. Also: there is no top-level
wiring — no subcells block connecting Adder to AdderTestbench.
The demo is incomplete as a runnable system.

---

## Summary

| # | Finding | Severity |
|---|---------|----------|
| 1 | Demos don't demonstrate binding syntax (parser conflict) | HIGH |
| 3 | `NARROW(cmd, CastObject.T)` should be `NARROW(cmd, CastOrdinal.T)` in HostModelM3.m3:37 | HIGH |
| 5 | Same NARROW bug in AdderTbM3.m3:64 | HIGH |
| 7 | `bitwise-and` not available in mscheme | HIGH |
| 10-sub | No demo for record/enum types crossing FFI boundary | HIGH |
| 10-sub | No demo with subcells wiring of external process | HIGH |
| 2 | Module-level VAR for atoms (acceptable M3 idiom) | MEDIUM |
| 6 | `<*ASSERT*>` instead of `Process.Crash` for port lookup | MEDIUM |
| 8 | No mechanism shown for loading .scm into mscheme | MEDIUM |
| 9 | Demo implies Cast*-based Scheme FFI that doesn't exist | MEDIUM |
| 11 | Expected sexp: HostModel module missing HostTypes import | MEDIUM |
| 12 | Expected sexp: no top-level wiring; incomplete as system | MEDIUM |
| 4 | Module-level mutable PRNG seed (not thread-safe) | LOW |
| 10-note | Language tag "m3" works because parser accepts any ident | LOW |

### By severity

| Severity | Count |
|----------|-------|
| HIGH | 6 |
| MEDIUM | 6 |
| LOW | 2 |
| **Total** | **14** |

### Overall Assessment

The demos provide a **reasonable structural sketch** of the five
FFI/FPI use cases. The CHP-3 source is well-written and follows
the CHP style guide. The M3 implementations follow SRC-RR-113
conventions. The CastPort/CastProcess API is used correctly in
pattern (Send/Recv/port lookup).

However, the demos are **not runnable** due to:
1. Parser can't parse binding clause
2. No external-process-reveal syntax works
3. NARROW bug would prevent M3 compilation
4. Scheme demo uses unavailable primitives
5. No subcells wiring connecting foreign processes to CHP

The demos would be significantly more valuable if even one of
them could run end-to-end. The adder testbench (Demo 5) is the
closest to being complete — it needs the parser fix, the NARROW
fix, and a top-level subcells wiring block.
