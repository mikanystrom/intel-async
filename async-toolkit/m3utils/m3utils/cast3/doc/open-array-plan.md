# Open Array Implementation Plan

Date: 2026-06-08

## Status

- **proc-open-array-sizes**: PASS (element access `a[0]` works)
- **proc-open-array-intrinsics**: FAIL (`print(number(a))` crashes)
- **proc-open-array-val**: FAIL (`i < number(a)` in loop guard crashes)

The element-access path works end-to-end.  The remaining failures
are all caused by `number(a)` on an open-array variable.

## LRM Specification (cast3-manual.tex lines 1307-1350)

Open arrays (`array of T`) have no fixed bounds; size is determined
at runtime.  Operations on open-array variables:

| Operation     | Semantics                              |
|---------------|----------------------------------------|
| `a[i]`        | Element access (already working)       |
| `number(a)`   | Number of elements                     |
| `first(a)`    | First index (always 0)                 |
| `last(a)`     | Last index (`number(a) - 1`)           |
| `a[lo..hi]`   | Range slice (produces open-array view) |

Open array formals are always indexed from 0 to `number(a)-1`,
regardless of the actual's index type.  Enum-indexed actuals are
reindexed to integers (M3 semantics, SRC-RR-52 S2 p.5).

Open array types are permitted ONLY as formal parameter types.

## M3 Target Constructs

M3 has native open-array support.  The generated M3 code needs:

| CHP-3                | M3                          |
|----------------------|-----------------------------|
| `array of T` formal  | `ARRAY OF T` formal         |
| `a[i]`               | `m3__a[i]`                  |
| `number(a)`          | `NUMBER(m3__a)`             |
| `first(a)`           | `FIRST(m3__a)` (always 0)   |
| `last(a)`            | `LAST(m3__a)`               |

M3 passes open arrays by descriptor (pointer + bounds).  Fixed
arrays are assignment-compatible with open-array formals.  No
special call-site conversion is needed --- M3 handles it.

## Architecture: The Hidden-Length Approach

The core problem: the cspc pipeline (compile1-compile9) processes
integer expressions.  `NUMBER(m3__a)` is a runtime operation on an
array descriptor --- cspc has no concept of this.  Two approaches:

### Approach A: Thread `call-intrinsic number-of` through the pipeline

Make the lowerer emit `(call-intrinsic number-of (id a))` and teach
every pipeline stage to preserve it.

**Rejected.**  Previous investigation showed this fails:
- `handle-assign-rhs` in compile2 extracts non-simple operands into
  temps via `derive-type`, which doesn't understand `call-intrinsic`
  (returns `*default-int-type*` but creates orphan intrinsic nodes)
- The inline pass (`inline-evals`) wraps the outer `apply print` as
  `(call-intrinsic print ...)`, stripping the inner intrinsic
- Even with `derive-type` fixed, the `(call-intrinsic number-of ...)`
  doesn't survive the full pipeline to reach the codegen

### Approach B: Hidden length parameter (RECOMMENDED)

Pass the array length as an extra hidden integer parameter.
The caller knows `NUMBER(arr)` at compile time (for fixed arrays)
or at runtime (for open-to-open forwarding).

```
CHP-3:  procedure sum(-a : array of nat[8]) : nat[16] = ...
M3:     PROCEDURE m3__sum(frame; bindings; m3__a : ARRAY OF UInt8.T;
                          m3__a__len : INTEGER) : UInt16.T
```

At the call site: `sum(arr)` emits `m3__sum(frame, bindings, frame.m3__arr, NUMBER(frame.m3__arr))`.

Inside the procedure: `number(a)` compiles to `m3__a__len`.

**Advantages:**
- No pipeline changes.  `a__len` is a regular integer variable
  that flows through compile1-9 without special handling.
- M3 type system is happy: `a__len` is `INTEGER`, works in
  comparisons, arithmetic, loop bounds.
- The actual `ARRAY OF T` formal (`m3__a`) is used only for
  element access (`m3__a[i]`), which already works.

**Disadvantages:**
- Forwardable: when a procedure passes its open-array arg to another
  procedure that also takes an open-array, the length must also be
  forwarded.  This requires matching the hidden param at every level.
- The compiler must ensure the hidden param name matches conventions
  consistently across compilation units.

## Component Changes

### 1. Lowerer (`cast3c-lower.scm`) — LOW complexity

**Current:** `(number (id a))` falls through to `(id a)` (identity).

**Change:** When `(number (id a))` and `a` is an open-array formal
(look up formal types from proc-tbl), emit `(id a__len)` instead.

```scheme
((eq? (car expr) 'number)
 (let ((tn (lower-resolve-type-name (cadr expr))))
   (if tn ...   ;; existing enum count path
       (let ((arg (lower (cadr expr))))
         (if (and (pair? arg) (eq? (car arg) 'id)
                  (cast3c-is-open-array-formal? (cadr arg)))
             (list 'id (open-array-len-sym (cadr arg)))
             arg)))))
```

Also handle `first(a)` → `0` (always) and `last(a)` → `(- (id a__len) 1)`.

**Need:** A lookup function that checks whether a name is an
open-array formal.  Store this info when registering procedures
in `cast3c-register-procs!`.

### 2. Procedure body builder (`cast3c-driver.scm`) — LOW complexity

**Current:** `cast3c-build-param-var1s` creates var1 nodes for
each formal parameter.

**Change:** For each open-array formal `a`, also emit a var1 for
`a__len` with type `(integer #f #f 32 (range 0 4294967295))`.
Add `a__len` to `*the-initvars*` so it's treated as externally
initialized (not patched to zero by compile4).

### 3. M3 procedure signature (`codegen-m3.scm`) — LOW complexity

**Current:** `do-m3-procedure!` emits formals from the formals node.

**Change:** After each open-array formal, emit an extra
`m3__a__len : INTEGER` parameter.  This is the hidden length.

Already partially implemented in the formal type loop (lines
4860-4970).  Add a post-formal emission:

```
(if (and (chp3-mode?) cspc-type (pair? cspc-type)
         (eq? (car cspc-type) 'open-array))
    (w "; " m3id "__len : INTEGER"))
```

### 4. Call-site codegen (`codegen-m3.scm`) — MEDIUM complexity

**Current:** `m3-compile-eval` and the assignment RHS proc-call
handler format args as `(m3-format-designator pc a)`.

**Change:** For each actual that is array-typed (check via
`declared-type`), append `NUMBER(m3__arr)` as an extra argument.

Two call-site paths need updating:
- Statement-level proc-call (`m3-compile-eval`, line 3127)
- Assignment RHS proc-call (line 2851)

The check: if the corresponding FORMAL in the proc-tbl is
open-array-typed, emit `NUMBER(actual)` after the actual.

**Complication:** The codegen doesn't currently look up the
callee's formal types during call emission.  Need to look up
the proc-tbl entry to determine which args are open-arrays.

### 5. VAR exclusion in `do-m3-procedure!` — LOW complexity

**Current:** Param ids are excluded from VAR declarations (line
5040-5047).

**Change:** Also exclude `a__len` ids.  Already partially handled
by the `*the-initvars*` mechanism.

### 6. `.i3` interface — LOW complexity

**Current:** Procedure signatures are extracted from the proc-code
text and emitted in the .i3 file.

**Change:** No separate work needed --- the signature extraction
(`cast3c-extract-proc-signatures`) captures the full PROCEDURE
declaration including the hidden `__len` parameter.

### 7. `.imports` file — LOW complexity

The `.imports` file declares which `UInt`/`SInt` modules the
generated M3 code needs.  The hidden length parameter is `INTEGER`
(built-in), so no import is needed.

## Dependency Order

```
1. Register open-array formal info    (cast3c-driver.scm)
   |
   v
2. Lowerer: number/first/last         (cast3c-lower.scm)
   |
   v
3. Procedure body builder: __len var  (cast3c-driver.scm)
   |
   v
4. M3 signature: __len formal         (codegen-m3.scm)
   |
   v
5. Call-site codegen: NUMBER() arg     (codegen-m3.scm)
```

Steps 1-3 are runtime-loaded (`.scm` files loaded by `setup.scm`).
Steps 4-5 modify compiled cspclib code (`codegen-m3.scm`).

## Compiled Code Constraint

Modifying `csp/src/codegen-m3.scm` requires rebuilding `cspclib`
(the compiled Scheme library).  Previous investigation revealed:

- Adding new `cond` clauses to existing functions (like adding an
  `open-array` case to `m3-type`) works reliably.
- Restructuring existing functions (like changing `peel-array` from
  `if` to `cond`) can trigger mscheme compiler segfaults.

**Rule:** Only ADD code to compiled functions.  Never restructure
existing control flow.  The `peel-array` override must remain in the
runtime-loaded `cast3c-lower.scm`.

## Test Plan

### Passing test (regression guard)
- `proc-open-array-sizes`: `head(small)=11`, `head(large)=33`

### Tests to fix
- `proc-open-array-intrinsics`: `print(number(a))` → `4`
- `proc-open-array-val`: `sum(arr)` → `100`

### Additional tests to write
- `proc-open-array-first-last`: verify `first(a)=0`, `last(a)=3`
- `proc-open-array-forward`: procedure that forwards its open-array
  to another open-array procedure (tests `__len` forwarding)
- `proc-open-array-empty`: pass a 0-element array, `number(a)=0`
- `proc-open-array-multi-dim`: `array of array [0..3] of nat[8]`
  (open in outer dimension, fixed in inner)

### Verification
- `verify-minimips.sh` = 42
- `sbits8-wrap` = -128/127
- `enum-repr-onehot` = 0/2

## Edge Cases

### Empty arrays
`number(a) = 0`.  The loop `*[ i < number(a) -> ... ]` should
execute zero iterations.  The hidden `__len` parameter carries 0.

### Multi-dimensional open arrays
`array of array [0..3] of nat[8]`: the outer dimension is open,
the inner is fixed.  In M3: `ARRAY OF ARRAY [0..3] OF UInt8.T`.
`number(a)` returns the outer dimension count.  `a[i]` returns a
fixed-size sub-array.

In the hidden-length approach, only one `__len` is needed per
open dimension.  For `array of array of T`, two lengths would be
needed.  Defer multi-dimensional open arrays to a future task.

### Open-to-open forwarding
```
procedure inner(-a : array of nat[8]) = ...
procedure outer(-b : array of nat[8]) = begin inner(b) end;
```
At the call `inner(b)`, the codegen must pass `b__len` as the
hidden length for `inner`'s formal.  This requires recognizing
that `b` is itself an open-array formal and forwarding its length.

### Struct element types
`array of point` where `point` is a record: the element type
handling already works (previous fix for struct type collection
in procedure formals).

## Estimated Effort

| Component                     | Lines | Risk   |
|-------------------------------|-------|--------|
| 1. Register open-array info   |  ~15  | Low    |
| 2. Lowerer: number/first/last |  ~20  | Low    |
| 3. Body builder: __len var    |  ~15  | Low    |
| 4. M3 signature: __len formal |  ~5   | Low    |
| 5. Call-site: NUMBER() arg    |  ~30  | Medium |
| 6. Tests                      |  ~40  | Low    |
| **Total**                     | ~125  |        |

The medium-risk item is the call-site codegen: it requires
looking up the callee's formal types during argument emission,
which is a new lookup pattern in the codegen.  The rest is
straightforward plumbing.
