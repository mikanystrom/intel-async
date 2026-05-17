# Triage: Procedure VAR/OUT Parameter Build Errors

Date: 2026-05-16

## Summary

5 tests investigated. Two distinct root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Compiler: `(apply ...)` not recognized as statement | 4 | Missing lowering |
| Compiler: record type name as string vs Atom.T | 1 | String/symbol mismatch |

## Individual Test Results

### proc-var-enum

**Source:** Enum type `color`, procedure `set_blue(+-c : color)` with inout parameter.
Calls `set_blue(c)` and prints `ord(c)`.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Procedure call statement not recognized by `get-stmt-kw`.

---

### proc-var-nat8

**Source:** Procedure `inc(+-n : nat[8])` with inout parameter. Sets `n := 41`,
calls `inc(n)`, prints `n` (expected: 42).

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — procedure call statement not handled.

---

### proc-out-nat8

**Source:** Procedure `get(+n : nat[8])` with out parameter. Writes 99 to parameter,
caller prints `n` (expected: 99).

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — procedure call statement not handled.

---

### proc-mixed-modes

**Source:** Procedure `swap(+-x : nat[8]; +-y : nat[8])` with two inout parameters
and a local tmp variable. Tests pass-by-reference semantics.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — procedure call statement not handled.

---

### proc-combo-compound

**Source:** Record type `point`, procedure with value (`-`) nat[8], inout (`+-`) point,
and value (`-`) array parameters. Tests compound types in procedure formals.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "point"
```

**Root cause:** Record type name `"point"` reaches `atom-hash` as a string. Fails before
reaching the procedure-call dispatch. Same string/symbol mismatch as other record tests.

---

## Root Cause Classification

### 1. Procedure call as statement (4 tests)

Same root cause as proc-val-* tests: `(apply proc args...)` in CHP body not recognized
by cspc's statement walker. Fix belongs in `cast3c-lower.scm`.

### 2. String type names in atom-hash (1 test)

Same root cause as all record-typed parameter tests: record type name is a string where
`Atom.Hash` expects a symbol. Fails earlier than the procedure-call issue.
