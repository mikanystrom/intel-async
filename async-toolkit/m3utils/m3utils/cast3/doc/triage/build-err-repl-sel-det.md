# Triage: Replication-in-Selection (Deterministic) Build Errors

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| repl-sel-det-n0c-nested | PASS | — |
| repl-sel-det-n0c-proc | FAIL | Parse error (procedure in CHP) |
| repl-sel-det-n0r-nested | FAIL | Lowering crash (idx type) |
| repl-sel-det-n0r-proc | FAIL | Parse error (procedure in CHP) |
| repl-sel-det-n0r-simple | FAIL | Lowering crash (idx type) |
| repl-sel-det-n1-proc | FAIL | Parse error (procedure in CHP) |
| repl-sel-det-n1-simple | PASS | — |
| repl-sel-det-n16-proc | FAIL | Parse error (procedure in CHP) |
| repl-sel-det-n5-proc | FAIL | Parse error (procedure in CHP) |

## Root Causes

### Bug 1: PARSE-FAIL-PROCEDURE (5 tests)

Tests: n0c-proc, n0r-proc, n1-proc, n16-proc, n5-proc

```
syntax error near [reserved word: procedure]
```

Parser does not accept `procedure` declarations inside CHP blocks.
Note: ALL tests with procedure declarations fail; all without pass
or hit a different bug.

### Bug 2: LOWER-FAIL-REPL-INDEX (2 tests)

Tests: n0r-nested, n0r-simple

```
ERROR: cast3c -c: expected a string, got: i
(called from) eval (string->symbol idx-name)
(called from) eval (chp3-lower-stmt ...)
```

The `chp3-lower-stmt` function calls `(string->symbol idx-name)`
expecting `idx-name` to be a string, but the parser emits the index
variable as a bare symbol in the replicated-selection S-expression.

Fix: either make the parser emit the index name as a string, or
make the lowerer handle both: `(if (symbol? idx-name) idx-name
(string->symbol idx-name))`.

## Individual Test Details

### repl-sel-det-n0c-nested — PASS

Compile-time empty range (`1..0`) with nested selection. Compiles
and links successfully.

### repl-sel-det-n1-simple — PASS

Single-iteration range (`0..0`) with simple body. Compiles and
links successfully.

### repl-sel-det-n0r-simple — FAIL (lowering)

Runtime empty range with `var hi := 0; ([] i : 1..hi : ...)`.
Simple body `print(i)`.

### repl-sel-det-n0r-nested — FAIL (lowering)

Runtime empty range with nested replication in body.
