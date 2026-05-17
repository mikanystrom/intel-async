# Triage: Type-Bound Expression Evaluation

Date: 2026-05-16

## What Works

All literal and constant-expression type bounds are correctly evaluated:

| Pattern | Example | Status |
|---------|---------|--------|
| Literal | `nat[8]`, `bits[32]` | Works |
| Named constant | `bits[W]` where `const W = 16` | Works |
| Arithmetic | `bits[4*2]`, `nat[0..2**W-1]` | Works |
| Qualified constant | `bits[Defs.W]` | Works |

The elaborator calls `eval-const` on width/range expressions, which
handles literals, identifier lookup, binary arithmetic, and qualified
names via the environment.

## The Actual Failure

The type-bound tests all fail with a **test authoring error**, not a
compiler limitation. The test topology files use `new(Module.T)` where
`T` is the data type, instead of `new(Module.P)` where `P` is the
process type. This causes: `cannot extract process name from: (integer ...)`

When fixed to use the correct process type reference, the tests compile
and run correctly.

## What Genuinely Doesn't Work

**Elaboration-time function calls:**
```
procedure factorial(-n : nat) : nat = ...
const F5 = factorial(5);
type T = nat[0..F5];
```

The function call remains as a symbolic `(apply ...)` node — not
evaluated. `eval-const` (elab-const.scm:93-114) validates arity but
does not execute the function body.

## Implementation Gap

`eval-const` delegates arithmetic to `eval-expr` (interp.scm) but
does NOT invoke it for procedure calls. The interpreter's `eval-expr`
fully handles `apply` (lookup, bind, execute). The gap: `eval-const`
needs to bridge to this execution path for pure functions.

## Key Files

- `cast3/elaborate/src/elab-const.scm` — eval-const, apply case (lines 93-114)
- `cast3/elaborate/src/elab-resolve.scm` — resolve-type (lines 76-105)
- `cast3/elaborate/src/interp.scm` — eval-expr apply handling (line 1557)
- `cast3/cast3c/src/cast3c-topology.scm` — error site for non-process new()
