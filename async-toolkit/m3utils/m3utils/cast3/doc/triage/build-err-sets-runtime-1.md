# Triage: Set Runtime Operation Build Errors (Batch 1)

Date: 2026-05-16

## Summary

10 tests investigated. Multiple root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Elaborator: binary set ops typed as `int` | 3 | Type inference bug |
| Elaborator: undeclared port `R` | 2 | Test source bug |
| Parser: empty set literal rejected | 1 | Parser limitation |
| Codegen: port parameter not wired | 1 | Test harness bug |
| **PASS** (no error) | 3 | Working correctly |

## Individual Test Results

### set-rt-assign-var — PASS

**Source:** Variable-to-variable set assignment `s2 := s1`. Works correctly.

---

### set-rt-chain — FAIL

**Source:** Compound expression `(s1 + s2) * s3` (union then intersection).

**Error:**
```
ERROR: Type error: cannot assign int to set of (id color) in module SetRtChain.
```

**Root cause:** Binary set operators (`+`, `*`) are typed as returning `int` by the
elaborator's `static-type-of`. The result of `s1 + s2` is inferred as `int`, which
then fails assignment to a set variable.

---

### set-rt-diff — FAIL

**Source:** Set difference `a - b`.

**Error:**
```
ERROR: Type error: cannot assign int to set of (id color) in module SetRtDiff.
```

**Root cause:** Same — set `-` operator typed as `int`.

---

### set-rt-equality — FAIL

**Source:** Set equality `a = b` in a guarded selection, uses `R!0`.

**Error:**
```
ERROR: Semantic error: undeclared channel or port 'R' in send in module SetRtEquality.
```

**Root cause:** Test source bug — process declared as `process ()` with no ports,
but source uses `R!0`. Port `R` is not declared.

---

### set-rt-inequality — FAIL

**Source:** Set inequality `a # b` in a guarded selection, uses `R!0`.

**Error:**
```
ERROR: Semantic error: undeclared channel or port 'R' in send in module SetRtInequality.
```

**Root cause:** Same test source bug — `R` undeclared.

---

### set-rt-intersect — FAIL

**Source:** Set intersection `a * b`.

**Error:**
```
ERROR: Type error: cannot assign int to set of (id color) in module SetRtIntersect.
```

**Root cause:** Same — set `*` operator typed as `int`.

---

### set-rt-literal-empty — FAIL

**Source:** Empty set literal `set of color {}`.

**Error:**
```
ERROR: Semantic error: parse failed for imported file '../src/SetRtLiteralEmpty.cast3'.
```

**Root cause:** Parser (`cast3fe`) rejects the empty set literal syntax `set of color {}`.
The parser likely requires at least one element in the set literal.

---

### set-rt-literal — PASS

**Source:** Two-element set literal `set of color { color.red, color.blue }`. Works.

---

### set-rt-medium — FAIL

**Source:** 8-value enum, set variable, process with `+R : port nat[16]`.

**Error:**
```
"../ARM64_DARWIN/SetRtMediumTest.m3", line 14: parameter not specified (2.3.2): (m3__R)
```

**Root cause:** Generated test harness `SetRtMediumTest.m3` doesn't wire the `+R` port
parameter when instantiating the process. The codegen template doesn't handle output ports
in test harness generation.

---

### set-rt-small — PASS

**Source:** 2-value enum, single-element set literal, prints. Works.

---

## Root Cause Classification

### 1. Binary set operators typed as `int` (3 tests)

The elaborator's `static-type-of` does not propagate set types through binary
operations `+` (union), `*` (intersection), `-` (difference). These operators
are handled by the generic arithmetic path which returns `int`. Fix: add set-type
cases to `static-type-of` for these operators when operands are set types.

### 2. Test source bugs (2 tests)

`set-rt-equality` and `set-rt-inequality` use `R!0` but don't declare port `R`.
Fix: add `+R : port nat[8]` to the process type.

### 3. Parser: empty set literal (1 test)

`set of color {}` is not parsed. Fix: add empty-set production to the parser.

### 4. Test harness port wiring (1 test)

`set-rt-medium` has a `+R` port that the generated test harness doesn't connect.
Fix: update the test template generation to wire output ports.
