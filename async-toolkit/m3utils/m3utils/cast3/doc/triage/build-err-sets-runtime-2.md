# Triage: Set Runtime Operation Build Errors (Batch 2)

Date: 2026-05-16

## Summary

9 tests investigated. Four root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Elaborator: binary set ops (`+`, `-`, `*`) typed as `int` | 6 | Type inference bug |
| Parser: empty set literal rejected | 1 | Parser limitation |
| Elaborator: record type Atom.T mismatch | 1 | String/symbol bug |
| Elaborator: undeclared port (test bug) | 1 | Test source bug |

## Individual Test Results

### set-rt-subset — FAIL

**Source:** Tests `a <= b` (subset) in guarded selection, uses `R!0`.

**Error:**
```
ERROR: Semantic error: undeclared channel or port 'R' in send in module SetRtSubset.
```

**Root cause:** Test source bug — `R` port undeclared. The `<=` operator itself
may or may not work, but the error fires first on the undeclared channel.

---

### set-rt-union — FAIL

**Source:** `c := a + b` (union of two sets).

**Error:**
```
ERROR: Type error: cannot assign int to set of (id color) in module SetRtUnion.
```

**Root cause:** Set union (`+`) returns `int` from elaborator.

---

### set-diff-e2e — FAIL

**Source:** `c := all - mid` (set difference), tests membership.

**Error:**
```
ERROR: Type error: cannot assign int to set of {red, green, blue} in module SetDiffE2e.
```

**Root cause:** Set difference (`-`) returns `int`.

---

### set-empty — FAIL

**Source:** `t := s - s` to produce empty set, tests membership.

**Error:**
```
ERROR: Type error: cannot assign int to set of {red, green, blue} in module SetEmpty.
```

**Root cause:** Same — set difference returns `int`.

---

### set-in-record — FAIL

**Source:** Record `status` with set fields, tests `s::pending * s::mask` intersection.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "status"
```

**Root cause:** Record type name as string — same Atom.T bug as all record tests.

---

### set-intersect-e2e — FAIL

**Source:** `c := a * b` (intersection), tests membership.

**Error:**
```
ERROR: Type error: cannot assign int to set of {red, green, blue} in module SetIntersectE2e.
```

**Root cause:** Set intersection (`*`) returns `int`.

---

### set-of-repr — FAIL

**Source:** Enum with `represents`, set type, tests union.

**Error:**
```
ERROR: Type error: cannot assign int to set of {nop, read, write, reset} in module SetOfRepr.
```

**Root cause:** Set union (`+`) returns `int`.

---

### set-proc-param — FAIL

**Source:** Procedure with set parameter, uses empty set `set of flag {}`.

**Error:**
```
ERROR: Semantic error: parse failed for imported file '../src/SetProcParam.cast3'.
```

**Root cause:** Parser rejects empty set literal `set of flag {}`.

---

### set-union-e2e — FAIL

**Source:** `c := a + b` (union), tests membership.

**Error:**
```
ERROR: Type error: cannot assign int to set of {red, green, blue} in module SetUnionE2e.
```

**Root cause:** Set union (`+`) returns `int`.

---

## Root Cause Classification

### 1. Binary set operators return `int` (6 tests)

The elaborator's type-checking treats `+`, `-`, `*` on sets as arithmetic operators
returning `int`. The `static-type-of` function needs set-type propagation for these
operators when both operands are set-typed.

### 2. Parser: empty set literal (1 test)

`set of T {}` is rejected by `cast3fe`. The parser grammar requires at least one member.

### 3. Record Atom.T mismatch (1 test)

Same root cause as all record tests — type name string vs symbol.

### 4. Test source bug (1 test)

`set-rt-subset` uses undeclared port `R`.
