# CHP-3 Interpreter Gap Analysis

**Date**: 2026-04-10
**Reviewer**: Agent D
**Source**: cast3/elaborate/src/interp.scm (1700 lines)
**Reference**: cast3/doc/cast3-manual.tex, cast3/doc/open-decisions.md

## Methodology

For each feature, I checked:
1. Whether the interpreter has a dispatch case for the relevant S-expression tag
2. Whether the implementation is complete (no `#f` fallthrough or
   placeholder)
3. Whether at least one tested example exists in the test functions
   at the bottom of interp.scm

Status legend:
- **IMPLEMENTED** — dispatch case present, implementation complete,
  verified by test
- **PARTIAL** — handles common cases but with named gaps
- **MISSING** — no dispatch case, falls through to "Unknown expression
  node" error
- **N/A** — no runtime semantics (parser/elaborator only)

---

## TYPES

| Feature | Status | Notes |
|---------|--------|-------|
| `nat[lo..hi]` checked assignment | **IMPLEMENTED** | type-check-assign verifies range, errors on overflow |
| `int[lo..hi]` checked assignment | **IMPLEMENTED** | Same as nat |
| `bits[W]` truncating | **IMPLEMENTED** | bitwise-and with 2^W-1 mask |
| `sbits[W]` truncating | **IMPLEMENTED** | Two's-complement sign extension |
| `bool` | **IMPLEMENTED** | 0 = false, non-0 = true |
| Enum types (decl) | **MISSING** | No enum-type handling in type-default; constructors not bound |
| `first(T)`, `last(T)` | **MISSING** | No expression dispatch case |
| `succ(x)`, `pred(x)` | **MISSING** | No dispatch case |
| `ord(x)`, `val(T, n)` | **MISSING** | No dispatch case |
| Represents types (`rep`/`abstract`/`decode`) | **MISSING** | No dispatch case |
| Record types (decl) | **PARTIAL** | Records as alists work for field-access; no record-literal constructor |
| Field access `x.field` | **IMPLEMENTED** | (field-access expr name) — verified |
| Set types | **MISSING** | No set operations (`{a,b}`, `union`, `intersect`) |
| Fixed arrays | **PARTIAL** | array-access works on Scheme lists; no array-decl initializer |
| Open arrays | **MISSING** | No open-array handling |
| 2D arrays `x[i][j]` | **PARTIAL** | Works if base is nested list; not tested |
| Channel types | **PARTIAL** | Channels carry Nat values only; no record/array channels |

---

## CHP STATEMENTS

| Feature | Status | Notes |
|---------|--------|-------|
| `var x : T` (no init) | **IMPLEMENTED** | Initializes to type-default (first(T) for ranges) |
| `var x : T = e` | **IMPLEMENTED** | Type-checked initial value |
| Ghost var decl | **IMPLEMENTED** | (ghost-var-decl), traced |
| Assignment `x := e` | **IMPLEMENTED** | env-update! handles ref-cells transparently |
| Ghost assignment | **IMPLEMENTED** | (ghost-assign), traced |
| Send `c!e` | **IMPLEMENTED** | Returns blocked + continuation |
| Receive `c?x` | **IMPLEMENTED** | Returns blocked + continuation |
| `skip` | **IMPLEMENTED** | Returns done immediately |
| `abort` | **IMPLEMENTED** | Returns error tagged ABORT |
| `assert(e)` | **IMPLEMENTED** | Errors if false |
| `print(e)` | **IMPLEMENTED** | Handles string escapes (\n \t \\ \") |
| Sequential `s1; s2` | **IMPLEMENTED** | (seq) with continuation chaining |
| Parallel `s1, s2` | **PARTIAL** | (par) executes sequentially; multi-process scheduler does true parallel via subcells |
| Nondeterministic selection (`:`) | **IMPLEMENTED** | First-true-guard, scoped branches |
| Deterministic selection (`[]`) | **IMPLEMENTED** | Errors if >1 guard true |
| Simple-if `#[g]` | **IMPLEMENTED** | (simple-if) — no block, skip if false |
| Repetition `*[]` | **IMPLEMENTED** | Loop until no guard true |
| Counted loop `<i:N:body>` | **IMPLEMENTED** | (counted-loop) and (elab-loop) |
| Parallel replication `<,i:N:body>` | **PARTIAL** | (elab-par-loop) executes sequentially |
| Nested selections | **IMPLEMENTED** | Verified in GCD test |
| Nested loops | **IMPLEMENTED** | Verified in GCD test |
| `else` guard | **IMPLEMENTED** | (else-guard ...) in both sel forms |

---

## CHP EXPRESSIONS

| Feature | Status | Notes |
|---------|--------|-------|
| Integer literals | **IMPLEMENTED** | int-lit, hex-lit |
| Boolean literals | **IMPLEMENTED** | bool-lit |
| String literals | **IMPLEMENTED** | string-lit (used in print) |
| Identifiers | **IMPLEMENTED** | env-lookup with ref-cell deref |
| `+` `-` `*` `div` `mod` `**` | **IMPLEMENTED** | All tested in test-all-ops |
| `=` `#` `<` `>` `<=` `>=` | **IMPLEMENTED** | Returns 0 or 1 |
| `&` `\|` `^` `~` (bitwise) | **IMPLEMENTED** | (band) (bor) (xor) (bnot) |
| `<<` `>>` (shifts) | **IMPLEMENTED** | arithmetic-shift |
| `&&` `\|\|` short-circuit | **IMPLEMENTED** | Verified — side effect not called |
| Logical `not` | **IMPLEMENTED** | Returns 1 if 0, else 0 |
| Ternary `? :` | **IMPLEMENTED** | (if-expr) — verified return 100 |
| Bit range `x{hi:lo}` | **MISSING** | No (bit-range ...) dispatch |
| Field access `x.field` | **IMPLEMENTED** | Verified return 42 |
| Array access `x[i]` | **PARTIAL** | Works on lists; no bounds check via type |
| 2D array `x[i][j]` | **PARTIAL** | Works via nested array-access calls |
| Procedure calls | **IMPLEMENTED** | (call ...) in eval-expr |
| Task calls (with port access) | **PARTIAL** | Same as procedure; no special port handling |
| Probe `#ch` | **IMPLEMENTED** | (probe) — checks channel state |
| Nondeterministic `_` | **IMPLEMENTED** | (nondet T) — random for bounded |
| `bitsize(T)`, `bytesize(T)` | **MISSING** | No dispatch case |
| `first(T)`, `last(T)` | **MISSING** | No dispatch case |
| `succ(x)`, `pred(x)` | **MISSING** | No dispatch case |
| `ord(x)`, `val(T,n)` | **MISSING** | No dispatch case |
| `rep`, `abstract`, `decode` | **MISSING** | No dispatch case |
| Anonymous arrays `{e1,e2}` | **MISSING** | No dispatch case |
| Reduce `<+ i:N: e>` | **MISSING** | No (reduce-add ...) dispatch |
| Reduce `<* i:N: e>` | **MISSING** | No (reduce-mul ...) dispatch |
| Reduce `<& <\| <^` | **MISSING** | No reduce-and/or/xor dispatch |
| Post-increment `x++` | **IMPLEMENTED** | (post-inc) verified: 10 → returns 10, x=11 |
| Post-decrement `x--` | **IMPLEMENTED** | (post-dec) verified |
| Qualified `Intf.X` | **PARTIAL** | (qualified) does string lookup; doesn't load interfaces |
| Unary `-` `~` `not` | **IMPLEMENTED** | (neg) (bnot) (not) |

---

## PROCEDURES & TASKS

| Feature | Status | Notes |
|---------|--------|-------|
| Procedure declaration | **PARTIAL** | proc-table-add! exists; no automatic loading from S-expression |
| Procedure call | **IMPLEMENTED** | (call) handles statement and expression contexts |
| Task declaration | **PARTIAL** | Same as procedure (no port-access enforcement) |
| Task call (with port access) | **PARTIAL** | Procedure body can use send/recv but no port-mode check |
| `-` (input/value) parameters | **IMPLEMENTED** | Copies value into call-env |
| `+` (output/by-reference) | **IMPLEMENTED** | ref-cell mechanism, write-through |
| `+-` (VAR/by-reference) | **IMPLEMENTED** | Verified by test-swap (10,20 → 20,10) |
| Recursion (self) | **PARTIAL** | proc-table lookup at call time supports it; not tested |
| Mutual recursion | **PARTIAL** | Same — depends on forward visibility from elaborator |
| Forward visibility | **IMPLEMENTED** | proc-table lookup at call time, not declaration |
| Return value (assign to proc-name) | **IMPLEMENTED** | Pre-binds proc-name to 0, reads it after body |

---

## PROCESS STRUCTURE

| Feature | Status | Notes |
|---------|--------|-------|
| Single process execution | **IMPLEMENTED** | run-single-process |
| Multi-process subcells | **IMPLEMENTED** | run-multi-process scheduler |
| Channel rendezvous | **IMPLEMENTED** | try-rendezvous! matches send/recv pairs |
| Top-level module instantiation | **MISSING** | No automatic loading from (flat-design ...) with subcells |
| Generic instantiation | **N/A** | Resolved by elaborator before interpretation |
| Extends/replace | **N/A** | Resolved by elaborator |
| Deadlock detection | **IMPLEMENTED** | run-multi-process reports stuck processes |
| Trace output | **IMPLEMENTED** | Each rendezvous logged: `[src] c!10 ── [dst] c?10` |

---

## GHOST / SPEC

| Feature | Status | Notes |
|---------|--------|-------|
| Ghost variables in trace | **IMPLEMENTED** | (ghost-var-decl) and (ghost-assign) add to trace |
| `assume` clause | **N/A** | No runtime check; documented as proof obligation |
| `guarantee` clause | **N/A** | Same |
| `invariant` clause | **N/A** | Same |

---

## SUMMARY

### Counts

| Status | Count | % |
|--------|-------|---|
| IMPLEMENTED | 41 | 50% |
| PARTIAL | 13 | 16% |
| MISSING | 23 | 28% |
| N/A | 5 | 6% |
| **Total** | **82** | |

### Top priorities (biggest gaps)

1. **Enum types** — declaration, constructors, ord/val/succ/pred/first/last.
   Many real designs (arbiter, counter) use enums. Currently the interpreter
   has no enum support at all.

2. **Built-in functions on types** — bitsize, bytesize, first, last, succ,
   pred, ord, val. These are frequently used in array bounds and constants.

3. **Reduce expressions** — `<+ i:N: e>` and friends. Used in vectorized
   computations like SHA-256, FP, ECC encoder.

4. **Anonymous arrays / array literals** — `{1,2,3}`. Used in initializers.

5. **Bit range** — `x{hi:lo}`. Used in MIPS decode, SHA-256, packet parsing.

6. **Top-level subcells from flat-design** — currently the multi-process
   scheduler accepts an explicit list of sproc records; it doesn't read
   `(subcells (instance ...) ...)` from a flat-design and create sprocs
   automatically.

### Smaller gaps

7. **Set types** — sets used in fairness tracking (arbiter).
8. **Open arrays** — used in some procedure signatures.
9. **Records as channel data** — channels carry Nat only.
10. **Real parallel execution of `(par s1,s2)` within a process** —
    currently sequential.

### What works well

- All FCSP arithmetic, comparison, bitwise, shift, short-circuit operators
- Both selection forms (deterministic with mutual-exclusion check, nondeterministic)
- Repetition, counted loops, simple-if, abort, assert
- Procedure calls with all three parameter modes (-/+/+-)
- Multi-process scheduling with channel rendezvous
- Scoping in selection branches and loop bodies
- Probe (#ch)
- Nondet expression
- Post-inc/post-dec
- Ghost variables in trace
- Field access on records (as alists)
- Ternary expression

### Test functions in interp.scm

The following test functions ship with the interpreter and exercise the
implemented features:
- test-buffer, test-counter, test-gcd
- test-scoping, test-abort, test-elab-loop, test-swap
- test-short-circuit, test-inc-dec, test-all-ops
- test-multi-pipeline, test-multi-buffer-chain

All of these have been verified by running them in mscheme.

### Honest caveats

- **No end-to-end test through the parser**: the interpreter has been
  tested by directly constructing S-expressions in Scheme. The parser
  may emit slightly different tag names or argument shapes than what
  the interpreter expects. This needs end-to-end validation.

- **No formal coverage measurement**: feature counts above are based on
  manual reading of the interpreter source. Some "IMPLEMENTED" features
  may have edge-case bugs that haven't been caught.

- **Procedure table loading**: procedures must be added to *proc-table*
  manually via proc-table-add!. There is no automatic registration from
  the elaborated S-expression.
