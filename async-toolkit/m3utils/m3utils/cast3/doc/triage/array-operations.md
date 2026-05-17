# Triage: Array Operations Status

Date: 2026-05-16

## Feature Matrix

| Feature | Status | Evidence |
|---------|--------|----------|
| Fixed-size array declaration | WORKS | init-default-array passes |
| Array element read/write | WORKS | init-array-element passes |
| Default initialization (zeros) | WORKS | init-default-array passes |
| Whole-array assignment | WORKS | covar-array-nat-bits passes |
| Array of records | WORKS | rec-array-basic, rec-array-nested pass |
| Array in loop body | WORKS | rec-array-loop passes |
| Array as procedure val param | BROKEN | proc-array-fixed-same |
| Array as procedure var/out param | BROKEN | (same class) |
| 2D array as procedure param | BROKEN | proc-array-2d |
| Open array parameter | BROKEN | proc-open-array-val |
| Open array intrinsics | BROKEN | proc-open-array-intrinsics |
| Enum-indexed array | BROKEN | enum-array-index |

## Root Causes

### 1. Arrays as procedure parameters (7 tests)

```
get-stmt-kw : not a statement : #f
```

When a procedure has an array-typed parameter, the proc-call
argument save/restore mechanism produces `#f` where a valid
statement is expected. After compile1 transforms the procedure
body, array formal parameter type information is lost or malformed.

Tests: proc-array-fixed-same, proc-array-2d, proc-array-of-enums,
proc-array-of-records, proc-record-array-field, proc-open-array-sizes,
proc-open-array-intrinsics

### 2. Open arrays (placeholder type)

```
peel-array : not an array type (integer #f #f () ())
```

`cast3-to-csp.scm` line 614: open arrays mapped to a generic
unbounded integer placeholder `(integer #f #f () ())`. Open arrays
have no fixed size and cannot be represented in cspc's type model.

Tests: proc-open-array-val

### 3. Enum-indexed arrays

```
Attempt to car of a non-Pair:()
```

`array-type-bounds` in `cast3c-lower.scm` only handles:
- `(array-type (subrange-type lo hi) elem)` — subrange index
- `(array-type lo hi elem)` — direct bounds

Parser emits `(array-type (id dir) elem)` for enum-indexed arrays —
a 3-element list with named type as index. The function calls
`(cadddr ty)` on a 3-element list, crashing.

Tests: enum-array-index

## Key Files

- `cast3/cast3c/src/cast3c-lower.scm` — array-type-bounds (line 65)
- `cast3/elaborate/src/cast3-to-csp.scm` — open-array placeholder (line 614)
- `cast3/cast3c/src/cast3c-driver.scm` — cast3c-save-proc-call-args
- `csp/src/cspc.scm` — get-stmt-kw (line 1053)

## Priority

1. **Enum-indexed arrays** — trivial fix in `array-type-bounds`
2. **Arrays as procedure params** — moderate (proc-call lowering)
3. **Open arrays** — large (requires variable-size type support in cspc)
