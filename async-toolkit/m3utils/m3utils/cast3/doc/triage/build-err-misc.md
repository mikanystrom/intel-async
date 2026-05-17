# Triage: Miscellaneous Build Errors

Date: 2026-05-16

## Summary

11 tests investigated. 8 PASS, 3 distinct failures:

| Root Cause | Tests Affected | Category |
|-----------|---------------|----------|
| Codegen: `abort` emits malformed M3 qualified name | 1 | Code generation |
| Parser: `bitsize(T)` not implemented | 1 | Parser/grammar gap |
| Compiler: inner/nested procedures in CHP not supported | 1 | Missing feature |

## Individual Test Results

### abort-basic — FAIL

**Source:** Process with a single `abort` statement.

**Error (M3 compile):**
```
"../ARM64_DARWIN/m3__AbortBasic.m3", line 152: unknown qualification '.' (Halt)
```

**Root cause:** The `abort` statement is compiled to a reference to `Halt` in generated
M3, but uses wrong qualification syntax. The M3 front-end rejects it as an unknown
qualified name.

---

### abs-value — PASS

**Source:** Absolute value of difference using guarded selection.

---

### bitsize-bool — FAIL

**Source:** `bitsize(bool)` built-in expression.

**Error:**
```
ERROR: Semantic error: parse failed for imported file '../src/BitsizeBool.cast3'.
```

**Root cause:** The `bitsize(T)` expression is not in the parser grammar. `cast3fe`
fails to parse it.

---

### det-order-3 — PASS

**Source:** 5-arm deterministic selection, first true guard chosen.

---

### import-proc-formal — PASS

**Source:** Procedure with enum formal that requires `UInt4` import.

---

### init-decl-bool-false — PASS

**Source:** `var b : bool := false` explicit initializer.

---

### init-decl-nat — PASS

**Source:** `var x : nat[8] := 42` explicit initializer.

---

### inner-proc — FAIL

**Source:** Locally-declared procedure inside CHP body, called with argument.

**Error:**
```
ERROR: cast3c -c: ("get-stmt-kw : not a statement : " #f)
```

**Root cause:** Inner/nested procedure declarations inside CHP blocks produce a `#f`
node that the statement walker cannot dispatch. The lowering phase does not handle
locally-scoped procedure definitions.

---

### seq-print — PASS

**Source:** Three sequential print statements.

---

### repr-decode-e2e — PASS

**Source:** `decode()` with invalid encoding, expects runtime abort.

---

### repr-ord-e2e — PASS

**Source:** `rep`/`abstract` round-trip with `represents ... as ord`.

---

## Key Findings

1. **8 of 11 tests PASS** — basic sequential CHP, selections, initializers, imports,
   and represents `ord`/`decode` all work correctly.

2. **abort** is a simple codegen fix — the M3 qualification for `Halt` is malformed.

3. **bitsize(T)** needs parser support — it's a type intrinsic not yet in the grammar.

4. **inner-proc** is the `get-stmt-kw` issue — same root cause as procedure calls in
   other tests, but here it's the procedure *definition* (not call) that triggers it.
