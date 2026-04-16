# Interface-as-Parameter Generics — Test Results

Date: April 16, 2026.
Agent: A.

## Summary

| Stage | Pass | Total |
|-------|------|-------|
| Parse | **7** | 7 |
| Elaborate | **7** (returns flat-design) | 7 |
| Materialize generic-process body | **0** | 7 |
| cast3c compile | **0** | 7 |
| cm3 build | — | 7 |
| Run | — | 7 |

## Per-Test Results

| # | Test | Parse | Elaborate (procs) | cast3c |
|---|------|-------|-------------------|--------|
| 01 | `01_simple` (List(Int)) | PASS | 3 procs (Top + Producer + Consumer) | FAIL |
| 02 | `02_const` (Buf(Width)) | PASS | 1 proc (Top only) | FAIL |
| 03 | `03_both` (Counter(Types)) | PASS | 1 proc (Top only) | FAIL |
| 04 | `04_pair` (Pair(Half, Full)) | PASS | 1 proc (Top only) | FAIL |
| 05 | `05_fp` (FPAdd(SP)) | PASS | 1 proc (Top only) | FAIL |
| 06 | `06_nested` (List(FiniteInt(8))) | PASS | 1 proc (Top only) | FAIL |
| 07 | `07_triple` (List(Pair(Int8, Int8))) | PASS | 1 proc (Top only) | FAIL |

## Where the Pipeline Breaks

The elaborator processes interface-as-parameter generics SYNTACTICALLY
(records the instantiation chain via `interface X = Generic(Args) end X.`)
but does NOT materialize the underlying generic module body as a concrete
process in the flat-design.

Concretely, for each test the `subcells` block contains an instance like:
```scheme
(instance "b"
  (process-type (port "L" - ...) (port "R" + ...))   ; anonymous process-type
  (actuals)
  (bindings ...)
  (source-intf "Buf32"))                              ; alias name only
```

The instance carries the *alias name* in `source-intf` but the parent
flat-design has no materialized process for `Buf32` (or any of the
intermediate generic bodies).  Expected behavior: the elaborator should
emit a `(process "Buf32" ...)` entry with the body of `Buf` instantiated
with `Cfg → Width`.

Downstream effect: `cast3c-topology` rejects the instance because the
type field is `process-type` (an anonymous process signature) instead of
`(named-type "<materialized-process-name>")`:

```
ERROR: cast3c-topology: cannot extract process name from:
  (process-type (port "L" - ...) (port "R" + ...))
```

## Substitution Gaps

Beyond the materialization gap, two additional substitution issues
appear in the elaborator output:

### 1. Interface field access on the generic parameter is not resolved

For test 02_const, the instance retains `(field-access (ident "Cfg") "W")`
literally instead of being substituted with `Width.W = 32`:

```
(port "L" - (bits-type (field-access (ident "Cfg") "W")))
```

The same pattern appears in 03_both, 04_pair, 06_nested, 07_triple.

### 2. Some constant arithmetic IS resolved

Test 05_fp (`FPAdd(SP)` with `SP = FPTypes(8, 23)`) shows that const
arithmetic involving the parameter values DOES get folded in some paths
— the port types end up as `(bits-type 32)` (= `1 + 8 + 23`), the
correct value.  But the materialization step still misses, so the body
of `FPAdd` is not emitted.

This inconsistency suggests partial implementation: constant folding
through generic params works, but type-name resolution and process-body
substitution does not.

## Detailed Failure Mode

```
parse → S-expression with (generic-interface ...) and (generic-module ...)
elaborate → flat-design containing only:
  - top processes that don't go through interface-aliased generics
  - instance entries pointing to the alias name (source-intf) but
    with anonymous process-type instead of named-type
materialize → MISSING: no concrete process module is emitted for the
  generic body with parameters substituted
cast3c → cannot extract process name from anonymous process-type
```

## Pure-Value Generics Work

For comparison, in test 01_simple the auxiliary `Producer(W : nat)` and
`Consumer(W : nat)` generics — instantiated as `Producer.T(8)(c)` —
ARE materialized correctly: they appear in the flat-design as
`process "src"` and `process "sink"` with the W=8 substitution baked
in.  This shows that pure value-parameterized generics work end-to-end
through elaborate; the gap is specific to **interface-typed parameters**
and **interface-alias instantiations** (`interface X = Generic(...) end X.`).

## What Needs To Change

To make the FP/nested/triple patterns compile, the elaborator must:

1. Track each interface-alias declaration (`interface X = G(args) end X.`).
2. When a `subcells` instance references `X.T` (or `new X.T(...)`),
   resolve the alias chain to the underlying generic module body.
3. Substitute the actual interface arguments throughout the body —
   replace `Cfg.W` with `Width.W` and recursively elaborate the value
   `32` for the latter; replace `Cfg.T` with `Width.T` (a named-type).
4. Emit a fresh top-level process module with the substituted body
   (e.g., `process "Buf32_T" ...`).
5. Rewrite the instance's type from `process-type` to
   `(named-type "Buf32_T")`.

Steps 4–5 are the materialization step that's currently missing.

## Files

- `01_simple.cast3` … `07_triple.cast3` — 7 test sources
- `run.sh` — pipeline runner (parse / elaborate / cast3c)
- `*.sexp`, `*.flat.sexp` — pre-computed parser/elaborator output
- This `STATUS.md`
