# Triage: Procedure Return Value Build Errors

Date: 2026-05-16

## Summary

4 tests investigated. Two distinct root causes:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Compiler: `get-stmt-kw` receives `#f` for return-variable assignment | 3 | Missing lowering |
| Compiler: record type name as string vs Atom.T | 1 | String/symbol mismatch |

## Individual Test Results

### proc-return-bool

**Source:** Procedure `is_big(-x : nat[8]) : bool` returns `x > 100`. Calls with 200, prints `b2i(b)`.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Procedure return-variable assignment form (`is_big := x > 100`) produces
a node that `get-stmt-kw` doesn't recognize. The implicit return variable is not being
lowered into a form the cspc statement walker can process.

---

### proc-return-enum

**Source:** Enum type `color`, procedure `next_color(-c : color) : color` cycles through
values via selection. Tests enum return type.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — return-variable assignment inside selection guards not recognized.

---

### proc-return-nat8

**Source:** Procedure `double(-x : nat[8]) : nat[8]` returns `x + x`. Calls with 21.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — return-variable assignment form not handled.

---

### proc-return-record

**Source:** Record type `point`, procedure `make_point(-x : nat[8]; -y : nat[8]) : point`
assigns to `make_point::x` and `make_point::y` (field access on return variable).

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "point"
```

**Root cause:** Record type name `"point"` reaches `atom-hash` as a string where
`Atom.Hash` expects a symbol. This is the same string/symbol mismatch seen in
other struct-related failures (same root cause as proc-val-record).

---

## Root Cause Classification

### 1. Return-variable assignment form (3 tests)

When a procedure has a non-void return type, the return value is assigned via
`proc_name := expr`. This assignment form is not being lowered into a statement
that cspc's `prepostvisit-stmt` / `get-stmt-kw` can handle. Fix belongs in
`cast3c-lower.scm` — the return-variable assignment needs to be translated to
a standard assignment to a synthesized output variable.

### 2. String type names in atom-hash (1 test)

Same root cause as proc-val-record and other record struct failures. Record type
names flow as strings through to cspc's `atom-hash` which calls `Atom.Hash`
(symbol-only). Fix: either convert to symbols earlier, or make `atom-hash` handle
strings.
