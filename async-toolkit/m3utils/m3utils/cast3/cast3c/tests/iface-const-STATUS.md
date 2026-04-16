# Interface-Declared Constants — End-to-End Test Results

Date: April 16, 2026.
Agent: A.

## Summary

| Test | Pattern | Parse | Elaborate | cast3c |
|------|---------|-------|-----------|--------|
| 1 | qualified `Width.W` in non-generic interface | PASS | PASS | **FAIL** |
| 2 | qualified `SP.TOTAL` from generic alias | PASS | PASS | **FAIL** |
| 3 | computed `SizeChain.WORD = HALF * 2` | PASS | PASS | **FAIL** |
| 4 | qualified `Bus.W` in type expressions | PASS | PASS | **FAIL** |
| 5 | qualified `FPC.BIAS` in chp expressions | PASS | PASS | **FAIL** |
| 6 | bare `W` via `from Width import W` | PASS | PASS | **PASS** (1 M3) |

## Where the Pipeline Breaks

**Confirmed gap:** the elaborator does NOT substitute interface
constants when they are referenced via the qualified `Interface.const`
form (`field-access` AST node).  It DOES substitute them when they
are imported by `from Interface import const` and referenced bare.

### Evidence

For test 1 (`Width.W` in port type), the elaborator output preserves
the qualified reference unchanged:

```scheme
(port "L" - (bits-type (field-access (ident "Width") "W")))
```

For test 6 (bare `W` after `from Width import W`), the elaborator
substitutes the constant value:

```scheme
(port "L" - (bits-type 8))
(send (ident "R") (add (ident "x") (int-lit 8)))
```

cast3c then errors uniformly on the `field-access` form:

```
ERROR: visit-expr : unknown keyword field-access :
  (field-access (ident "Width") "W")
```

## Root Cause

`elaborate.scm:1083-1084` — `resolve-expr` for `field-access`:

```scheme
((field-access)
 `(field-access ,(resolve-expr (cadr expr) env) ,(caddr expr)))
```

This recurses into the base but never looks up `(env-lookup env
<base>.<field>)` to substitute interface-qualified constants.  The
const definitions ARE recorded in the env (lines 410, 419, 886, 900,
1768, 3039, 3043, 3086, 3168) — the data is there, just never used to
fold qualified references.

## Computed Constants Within an Interface (Test 3)

Test 3 has `const HALF = BYTE * 2; const WORD = HALF * 2;`.  Inside
the same interface, the constant references are bare names — those
should be resolvable like any local const.  The test still fails
because the IMPORTING module references `SizeChain.WORD` qualified.

If we ever fix the qualified-reference gap, the within-interface
chain (`HALF` referencing `BYTE`) needs separate verification — it is
not exercised by these tests except indirectly.

## Generic-Interface Constants (Test 2)

For test 2 (`FPParams(E, M)` aliased to `SP = FPParams(8, 23)`), the
expectation is that the elaborator computes `SP.TOTAL = 1+8+23 = 32`
and substitutes it.  Since the elaborator can't even fold non-generic
qualified consts (test 1), this case is also blocked.  The earlier
April 16 test of interface-as-parameter generics (cast3/cast3c/tests/
iface-param/STATUS.md) confirmed that interior constant arithmetic
sometimes DOES fold (e.g., `bits[1+E+M]` becomes `(bits-type 32)` in
the FPAdd subcell instance), but the qualifier itself remains
unresolved at use sites in `chp` bodies.

## Workaround

`from Interface import const` (test 6) works end-to-end and is the
only reliable way to use interface constants in CHP-3 today.  This
matches the manual's documented `from HalfFP import BIAS as HALF_BIAS`
pattern (manual §13 "Selective Import").

## Per-Stage Failures (Detailed)

### Test 1 (basic, non-generic)
- Parse: OK
- Elaborate: OK (returns flat-design with 1 process)
- cast3c: `visit-expr : unknown keyword field-access`
  on `(field-access (ident "Width") "W")` in port type

### Test 2 (generic FPParams aliased to SP)
- Parse: OK
- Elaborate: OK (1 process)
- cast3c: same `field-access` error on `SP.TOTAL` reference

### Test 3 (computed within interface, qualified at use)
- Parse: OK
- Elaborate: OK (1 process)
- cast3c: same error on `SizeChain.WORD`

### Test 4 (qualified consts in three type positions)
- Parse: OK
- Elaborate: OK (1 process)
- cast3c: same error on `Bus.W`

### Test 5 (qualified consts in chp expressions)
- Parse: OK
- Elaborate: OK (1 process; raw chp arithmetic preserves field-access)
- cast3c: `not a struct` — different surface error because
  `add (raw, FPC.BIAS)` triggers the binary-op typing path which then
  finds `field-access` on a non-struct integer expression

### Test 6 (`from Width import W`, bare reference)
- Parse: OK
- Elaborate: OK — `W` substituted with `8` everywhere
- cast3c: PASS, generates `m3__UseW.m3` with `UInt8Chan`

## Files

- `iface-const-1-basic.cast3`
- `iface-const-2-generic.cast3`
- `iface-const-3-computed.cast3`
- `iface-const-4-types.cast3`
- `iface-const-5-exprs.cast3`
- `iface-const-6-fromimport.cast3` (the one that works)
- `iface-const-run.sh` — pipeline runner
- This `iface-const-STATUS.md`
