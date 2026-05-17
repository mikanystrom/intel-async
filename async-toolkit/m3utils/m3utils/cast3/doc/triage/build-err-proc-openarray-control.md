# Triage: Procedure Open-Array and Control-Flow Build Errors

Date: 2026-05-16

## Summary

5 tests investigated (4 others did not exist). Two distinct root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Elaborator: `peel-array` fails on open-array type | 2 | Open-array not implemented |
| Compiler: `get-stmt-kw` receives `#f` | 2 | Missing lowering |
| Compiler: no compilable process found | 1 | Set type in codegen |

## Individual Test Results

### proc-open-array-val

**Source:** Procedure `sum(-a : array of nat[8]) : nat[16]` iterates and sums a
4-element fixed array passed as an open array.

**Error:**
```
ERROR: cast3c -c: ("peel-array : not an array type " (integer #f #f () ()))
```

**Root cause:** The elaborator's `peel-array` function receives the element type
(after resolution) instead of the array type. Open-array-typed formals are not
properly resolved when the body does `a[i]` — the type of `a` is
`(open-array-type ...)` which `peel-array` does not handle.

---

### proc-open-array-sizes

**Source:** Procedure `head(-a : array of nat[8]) : nat[8]` returns `a[0]`. Called
with arrays of size 2 and 8 to test size polymorphism.

**Error:**
```
ERROR: cast3c -c: ("peel-array : not an array type " (integer #f #f () ()))
```

**Root cause:** Same as proc-open-array-val.

---

### proc-open-array-intrinsics

**Source:** Procedure `info(-a : array of nat[8])` calls `number(a)` (array length
intrinsic) and prints it.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Void-return procedure call as statement. Same `get-stmt-kw` issue.

---

### proc-named-type-formal

**Source:** Type alias `word = bits[32]`, procedure `show(-x : word)` prints `x`.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — procedure call as statement not recognized.

---

### proc-set-val

**Source:** Procedure with set-typed value parameter.

**Error:**
```
ERROR: cast3c -c: ("cast3c-compile-design!: no compilable process found")
```

**Root cause:** Set-typed parameters prevent process compilation.

---

## Root Cause Classification

### 1. Open-array type not handled by peel-array (2 tests)

The `peel-array` helper only handles fixed-size array types `(array-type lo hi elem)`.
When an open-array-typed formal `(open-array-type elem)` is subscripted, the elaborator
calls `peel-array` which doesn't recognize it. Fix: add an `open-array-type` case to
`peel-array`.

### 2. Procedure call as statement (2 tests)

Same root cause as other proc-* tests — `(apply ...)` not recognized as statement.

### 3. Set type in procedure formal (1 test)

The topology/compilation pass cannot find a compilable process when set types are
involved in procedure parameters.
