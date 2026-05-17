# Triage: Procedure Value Parameter Build Errors

Date: 2026-05-16

## Summary

8 tests investigated. Three distinct root causes found:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Parser: hex literal `16#AB` misparsed | 1 | Parser bug |
| Compiler: `(apply ...)` not recognized as statement | 6 | Missing lowering |
| Compiler: record type name as string vs Atom.T | 1 | String/symbol mismatch |

## Individual Test Results

### proc-val-bits8

**Source:** Procedure `show(-x : bits[8])`, calls `show(b)` where `b := 16#AB`.

**Error:**
```
ERROR: Semantic error: undeclared identifier 'AB' in expression in module ProcValBits8.
```

**Root cause:** Parser tokenizes `16#AB` as `(!= 16 (id AB))` — the `#` is treated as
the not-equal operator. Hex literal syntax `base#digits` is not implemented in the parser.

---

### proc-val-bool

**Source:** Procedure `show(-x : bool)`, calls `show(b)` where `b := true`.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** The `(apply (id show) (id b))` procedure call is emitted as a statement
by the elaborator, but `prepostvisit-stmt` / `get-stmt-kw` in cspc does not recognize
`apply` as a statement node (returns `#f`).

---

### proc-val-enum

**Source:** Procedure `show(-c : color)` with enum type, calls `show(c)`.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same as proc-val-bool — bare `(apply ...)` not recognized as statement.

---

### proc-val-int-coerce

**Source:** Procedure `show(-x : nat[8])`, passes `bits[8]` arg (implicit coercion).

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — bare `(apply ...)` not recognized as statement.

---

### proc-val-int-wide

**Source:** Procedure `show(-x : nat[16])`, passes `nat[8]` arg (widening coercion).

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — bare `(apply ...)` not recognized as statement.

---

### proc-val-nat8-lit

**Source:** Procedure `show(-x : nat[8])`, calls `show(99)` (literal argument).

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — bare `(apply ...)` not recognized as statement.

---

### proc-val-nat8

**Source:** Procedure `show(-x : nat[8])`, calls `show(n)` where `n := 42`.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Same — bare `(apply ...)` not recognized as statement.

---

### proc-val-record

**Source:** Record type `point`, procedure `show(-p : point)`, calls `show(p)`.

**Error:**
```
ERROR: cast3c -c: Not of type Atom.T : "point"
```

**Root cause:** The record type name `"point"` reaches cspc's `atom-hash` as a string.
`Atom.Hash` only accepts symbols. The type name is not converted from string to symbol
before entering the hash table code path.

---

## Root Cause Classification

### 1. Parser: hex literal syntax (1 test)

`16#AB` is valid CAST-3 syntax for hex literals but the parser treats `#` as
the not-equal operator. Fix belongs in Agent C (parser).

### 2. Compiler: procedure call as statement (6 tests)

The cspc lowering pass does not recognize `(apply ...)` as a valid statement form.
In CHP, a procedure call IS a statement (it's a communication action). The lowerer
needs to translate `(apply proc args...)` to whatever cspc's statement walker expects
(likely a `call` or `proc-call` node). Fix belongs in `cast3c-lower.scm`.

### 3. Compiler: string type names in atom-hash (1 test)

Record type names flow through as strings where `Atom.Hash` expects symbols. This is
the same `atom-hash` issue seen in other struct-related failures. Fix belongs in
`csp/src/cspc.scm` (make `atom-hash` handle strings) or in the cast3c lowerer
(convert type names to symbols before passing to cspc).
