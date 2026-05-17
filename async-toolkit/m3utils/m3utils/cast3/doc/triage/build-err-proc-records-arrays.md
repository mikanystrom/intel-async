# Triage: Procedure Record/Array Parameter Build Errors

Date: 2026-05-16

## Summary

8 tests investigated. Two distinct root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Compiler: record type name as string vs Atom.T | 5 | String/symbol mismatch |
| Compiler: array-typed parameter lowering produces `#f` | 3 | Missing lowering |

## Individual Test Results

### proc-record-var

**Source:** Record `point` (x, y : nat[8]), procedure `zero(+-p : point)` zeroes fields.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "point"
```

**Root cause:** Record type name `"point"` reaches `cast3c-register-structs-with-cspc!`
as a string. `atom-hash` calls `Atom.Hash` which rejects strings.

---

### proc-record-nested

**Source:** Records `point` and `rect` (two `point` fields). Procedure `area(-r : rect) : nat[16]`
computes `r::size::x * r::size::y`. Tests nested field access.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "point"
```

**Root cause:** Same — `point` registered first (as component of `rect`), fails at struct table.

---

### proc-record-structural-equiv

**Source:** Two structurally identical records `point_a`, `point_b`. Procedure takes `point_a`,
caller passes `point_b`. Tests structural type equivalence.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "point_a"
```

**Root cause:** Same string/symbol mismatch at struct registration.

---

### proc-record-array-field

**Source:** Record `packet` with `tag : nat[8]` and `data : array [0..3] of nat[8]`.
Procedure `sum_data(-p : packet) : nat[16]` iterates over `p::data[i]`.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "packet"
```

**Root cause:** Same — record type name as string.

---

### proc-array-2d

**Source:** Procedure `corner(-m : array [0..1] of array [0..1] of nat[8]) : nat[8]`
returns `m[0][0]`. Tests 2D array (array of arrays) value parameter.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Array-typed value parameter lowering produces `#f` in the CHP statement
sequence. No record types involved, so passes struct registration but fails at
statement dispatch.

---

### proc-array-fixed-same

**Source:** Procedure `show(-a : array [0..3] of nat[8])` prints `a[0]` and `a[1]`.
Simplest array value parameter test.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — array parameter lowering produces `#f`. Minimal reproducer:
even 1D fixed-size array triggers the crash.

---

### proc-array-of-enums

**Source:** Enum `color`, procedure `count_red(-a : array [0..2] of color) : nat[8]`
counts elements equal to `color.red` in a loop.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — array parameter lowering. Element type (enum) doesn't matter.

---

### proc-array-of-records

**Source:** Record `point`, procedure `show_first(-a : array [0..1] of point)`
prints `a[0]::x` and `a[0]::y`. Tests array-of-records parameter.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "point"
```

**Root cause:** Fails at struct registration (record `point`) before reaching array
lowering stage.

---

## Root Cause Classification

### 1. String type names in atom-hash (5 tests)

All tests with named record types fail at `cast3c-register-structs-with-cspc!`.
The `symtab-all-record-types` function returns names as strings (via `keep->string`),
which then get passed to `*the-struct-tbl* 'add-entry!` → `atom-hash` → `Atom.Hash`.
`Atom.Hash` only accepts symbols.

**Fix:** Convert type names to symbols before passing to cspc hash tables:
- In `cast3c-register-structs-with-cspc!`: `(if (string? name) (string->symbol name) name)`
- Or in `atom-hash`: add string handling

### 2. Array parameter lowering (3 tests)

When a procedure has an `array [lo..hi] of T` typed value parameter, the
elaborator/lowering produces `#f` in the CHP statement sequence. The pass
framework calls `get-stmt-kw` on `#f`, which crashes.

**Fix:** The lowering of array-typed procedure parameters needs implementation
in `cast3c-lower.scm`. Currently the parameter lowering path likely has a
`(case ... (else #f))` that silently drops array types.
