# Investigation: Generic Instantiation Paths — April 19, 2026

## Answer: THREE independent paths exist

There are **three** independent generic instantiation implementations,
each with its own substitution engine, memoization, and entry points.
They do NOT share code and CAN produce different results.

---

## Path 1: `generics.scm` (the reference implementation)

**File**: `cast3/elaborate/src/generics.scm` (343 lines)

**Entry points**:
- `instantiate-generic` — core: takes generic sexp + actuals + env
- `instantiate-interface-inst` — from an `(interface-inst ...)` form
- `instantiate-all-generics` — batch: process entire `(cast3-file ...)`

**Substitution engine**: `sexp-substitute` (line 178)
- Handles: `qualified`, `qualified-type`, `named-type`, `ident`
- Uses `env-substitute` to create a substitution environment
- Has `prepare-actuals` to normalize raw actuals (resolves string
  interface names, evaluates int-lit/bool-lit, etc.)

**Memoization**: `*generic-memo*` alist, keyed by `(gen-name . prepared-actuals)`

**Caller**: NONE in the current codebase. The header says "Depends on:
types.scm, env.scm" but `elaborate.scm` never calls it, and `cast3c`
never calls it either. This code is **dead**.

---

## Path 2: `elaborate.scm` (the multi-file elaborator)

**File**: `cast3/elaborate/src/elaborate.scm`, function
`process-interface-inst!` (line 343) and `resolve-generic-body` (line 3648)

**Entry point**: `process-interface-inst!` — called from
`elaborate-imported-file!` (line 295) during the multi-file import pass

**Substitution engine**: `resolve-generic-body` (line 3648)
- Handles: `const-def` (evaluates and re-binds), `type-def` (resolves
  type), `type-opaque`, `reveal-partial`, `proc-def`/`proc-forward`/
  `proc-external` (binds name)
- Does NOT walk arbitrary sexp trees — only processes top-level
  declarations
- Uses `resolve-type` for type expressions (separate function)
- Value-param substitution: direct `env-bind!` into `subst-env`

**Features unique to this path**:
- **Currying**: supports partial application (fewer actuals than
  formals → produces a new parameterized entity with remaining formals).
  Lines 363–380.
- **Named actuals**: `resolve-named-actuals` reorders named actuals
  to match formal positions (line 314–341).
- **Interface import resolution**: for `param-interface` actuals,
  resolves against `global-env` and calls `env-import!` to bind
  qualified names.

**Memoization**: None.

**Caller**: `elaborate-imported-file!` (line 249–296) during the
multi-file elaboration pipeline.

---

## Path 3: `cast3c-generics.scm` (the cast3c compiler path)

**File**: `cast3/cast3c/src/cast3c-generics.scm` (445 lines)

**Entry points**:
- `cast3c-instantiate-generic-interface` (line 252) — for interfaces
- `cast3c-instantiate-generic-module` (line 264) — for modules
- `cast3c-expand-generics` (line 345) — batch: process a `(cast3-file ...)`

**Substitution engine**: `cast3c-subst-sexp` (line 179)
- Handles: `ident`, `named-type`, `qualified-type`, `qualified`
- Walks full sexp tree recursively
- Two-part substitution: `value-subst` (alist name→sexp) for value
  params, `iface-subst` (alist name→interface-sexp) for interface params
- Has constant folding: `cast3c-fold-constants` reduces arithmetic in
  type expressions after substitution (line 135)

**Memoization**: `*cast3c-generic-memo*` alist, keyed by
`(gen-name . evaluated-actual-values)`

**Caller**: `cast3c-compile-file!` (line 1381 of `cast3c-driver.scm`)
when `cast3c-sexp-has-generics?` is true, and `cast3c-compile-multifile!`
(line 2240).

---

## Comparison: CAN they produce different results?

### Value-parameter substitution

| Feature | generics.scm | elaborate.scm | cast3c-generics.scm |
|---------|-------------|---------------|---------------------|
| `(ident "W")` → `(int-lit N)` | Yes | Implicit via env-bind! | Yes |
| `(named-type "W")` → value | Yes (via env-lookup-local-formal) | No (only resolve-type) | Yes |
| `(qualified "I" "c")` → const | Yes (via env-lookup-qualified) | Via resolve-generic-body const-def | Yes |
| `(qualified-type "I" "t")` → type | Yes | Via resolve-type chain | Yes |
| Constant folding | No | Via eval-const | Yes (cast3c-fold-constants) |

**Divergence risk**: generics.scm does NOT fold constants. If a generic
body contains `bits[W + 1]` and W=7, generics.scm produces
`(bits-type (add (int-lit 7) (int-lit 1)))` while cast3c-generics.scm
produces `(bits-type (int-lit 8))`. The elaborator may or may not fold
depending on `eval-const`.

### Interface-parameter substitution

| Feature | generics.scm | elaborate.scm | cast3c-generics.scm |
|---------|-------------|---------------|---------------------|
| Qualified type lookup | env-lookup-qualified | env-import! + resolve-type | cast3c-iface-type-body |
| Qualified const lookup | env-lookup-qualified | env-bind! const-def | cast3c-iface-const-value |
| Nested generics | Via memo + recursive call | Via recursive process-interface-inst! | Via recursive cast3c-expand-generics |

**Divergence risk**: The lookup mechanisms are different. generics.scm
uses the env module's qualified lookup. cast3c-generics.scm does its
own alist-based lookup on the interface sexp directly. If the interface
has non-trivial structure (nested imports, re-exported types), the
results could differ.

### Currying

Only elaborate.scm supports currying (partial application). If a
generic has 3 formals and only 2 actuals are supplied, generics.scm
and cast3c-generics.scm will error; elaborate.scm produces a new
parameterized entity.

### Module handling

- generics.scm: does NOT handle `generic-module` — only produces
  concrete interfaces from `generic-interface`. Modules are not
  instantiated.
- elaborate.scm: instantiates both (generic keyed as
  `generic-interface:Name` in env).
- cast3c-generics.scm: instantiates both with `cast3c-instantiate-
  generic-module` (rewrites exports clause to concrete name).

---

## Which path is active?

| Pipeline | Path used | Notes |
|----------|-----------|-------|
| Single-file parse test | None | No generic expansion at parse level |
| `elaborate.scm` multi-file | Path 2 | `process-interface-inst!` |
| `cast3c-compile-file!` single-file | Path 3 | `cast3c-expand-generics` |
| `cast3c-compile-multifile!` | Path 3 | `cast3c-expand-generics` |
| reference `generics.scm` | **Dead code** | Never called |

---

## Issues

### I1. Dead code: generics.scm is never called
`generics.scm` is loaded (line 17 of elaborate.scm: `(load "generics.scm")`
in a comment) but its functions are never invoked. The header says
"Depends on: types.scm, env.scm" and elaborate.scm says it depends on
generics.scm, but elaborate.scm has its own implementation.

### I2. No shared substitution logic
Three independent substitution walkers that handle the same node types
(`qualified`, `qualified-type`, `named-type`, `ident`) with slightly
different semantics. Any bug fix or new node type must be applied to
all three (or whichever ones are active).

### I3. Constant folding inconsistency
cast3c-generics.scm folds arithmetic in type expressions after
substitution. generics.scm does not. elaborate.scm does it via
eval-const in some paths but not all. This means the same generic
instantiation can produce different S-expressions depending on
which path expands it.

### I4. Module instantiation missing from generics.scm
generics.scm only handles `generic-interface`; `generic-module`
instantiation would need to be added if this path were ever used.

---

## Recommendations

1. **Delete generics.scm** — it's dead code. Remove the load comment
   from elaborate.scm. Reduces maintenance burden.

2. **Keep two paths**: elaborate.scm (for multi-file elaboration with
   currying) and cast3c-generics.scm (for direct compilation). These
   serve different use cases and can't easily be merged.

3. **Add constant folding** to elaborate.scm's `resolve-generic-body`
   for type expressions, to match cast3c-generics.scm behavior.

4. **Add a test** that verifies both active paths produce the same
   output for a shared test case (e.g., `Buf(8)` instantiation).
