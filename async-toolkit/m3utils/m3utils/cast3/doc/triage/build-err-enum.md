# Triage: Enum Build Errors

Date: 2026-05-16

## Summary

5 tests investigated. Four root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Elaborator crash: `car` of `()` on enum-indexed array | 1 | Missing case |
| Codegen: wrong type at `rep()` call site | 1 | M3 type mismatch |
| Codegen: assignment type mismatch for `abstract()` | 1 | M3 type mismatch |
| Elaborator: set ops typed as `int` | 1 | Type inference bug |
| **PASS** | 1 | Working correctly |

## Individual Test Results

### enum-array-index — FAIL

**Source:** Enum `dir = {north, south, east, west}`, array indexed by enum type,
assigns and prints elements.

**Error:**
```
ERROR: cast3c -c: Attempt to car of a non-Pair:()
```

**Root cause:** Elaborator crashes when processing an array type indexed by an enum.
Missing case in type handling — returns empty list where a pair is expected.

---

### enum-comparison — PASS

**Source:** Enum equality (`=`) and inequality (`#`) in guarded selections.

Works correctly.

---

### enum-repr-gray — FAIL

**Source:** `represents level as gray` encoding, uses `rep()`/`abstract()`/`ord()`.

**Error (M3 compile):**
```
"../ARM64_DARWIN/m3__EnumReprGray.m3", line 169: actual not assignable to VALUE formal (2.3.2)  (f1)
```

**Root cause:** Generated M3 code passes wrong type to `rep()` procedure formal.
The gray-encoded representation value has incorrect type at call sites.

---

### enum-repr-ord — FAIL

**Source:** `represents state as ord` encoding, uses `rep()`/`abstract()`/`ord()`.

**Error (M3 compile):**
```
"../ARM64_DARWIN/m3__EnumReprOrd.m3", line 168: Types are not assignable in assignment (2.3.1).
```

**Root cause:** Generated M3 assignment where `abstract()` result type doesn't match
the target variable type (`bits[8]`). Ordinal decoding produces wrong M3 type.

---

### enum-set-ops — FAIL

**Source:** Enum `flag`, `set of flag`, tests union/intersection/difference/membership.

**Error:**
```
ERROR: Type error: cannot assign int to set of {a, b, c, d} in module EnumSetOps.
```

**Root cause:** Same as other set tests — binary set operators (`+`, `*`, `-`) return
`int` instead of the set type.

---

## Root Cause Classification

### 1. Enum-indexed array (1 test)

The elaborator has no case for arrays indexed by enum types. When it encounters
`array dir of bits[8]`, the type resolution returns `()` (empty list) and then
code calls `car` on it.

### 2. Represents codegen type mismatch (2 tests)

The `rep()` and `abstract()` operations are lowered to M3 procedure calls, but the
generated M3 code has type mismatches at the call sites (wrong argument type for
`rep`, wrong return type for `abstract`). These are bugs in the represents-aware
code generation, not in the elaborator.

### 3. Set operator typing (1 test)

Same root cause as all other set tests — binary operators on sets return `int`.
