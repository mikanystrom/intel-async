# Triage: Replication-in-Selection (Nondeterministic) Build Errors

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| repl-sel-ndet-n0c-proc | FAIL | Parse error (procedure in CHP) |
| repl-sel-ndet-n0c-simple | PASS | — |
| repl-sel-ndet-n0r-nested | FAIL | Lowering crash (idx type) |
| repl-sel-ndet-n0r-proc | FAIL | Parse error (procedure in CHP) |
| repl-sel-ndet-n0r-simple | FAIL | Lowering crash (idx type) |
| repl-sel-ndet-n1-proc | FAIL | Parse error (procedure in CHP) |
| repl-sel-ndet-n16-proc | FAIL | Parse error (procedure in CHP) |
| repl-sel-ndet-n5-proc | FAIL | Parse error (procedure in CHP) |
| repl-nondet-proc | FAIL | Parse error (procedure in CHP) |
| repl-nondet-same-out | PASS | — |

## Root Causes

### Bug 1: PARSE-FAIL-PROCEDURE (6 tests)

Tests: n0c-proc, n0r-proc, n1-proc, n16-proc, n5-proc, nondet-proc

```
syntax error near [reserved word: procedure]
```

Parser does not accept `procedure` declarations inside CHP
`begin...end` blocks. Every test with a local procedure fails at
the parse stage.

### Bug 2: LOWER-FAIL-REPL-INDEX (2 tests)

Tests: n0r-nested, n0r-simple

```
ERROR: cast3c -c: expected a string, got: i
(called from) eval (string->symbol idx-name)
```

The lowering pass expects the replication index name as a string
but receives a symbol. Same root cause as the deterministic variant.

## Tests that PASS

### repl-sel-ndet-n0c-simple

Nondeterministic replicated selection with compile-time empty range
(const HI=0). Simple body `print(i)`. Compiles and links.

### repl-nondet-same-out

Replicated nondeterministic selection where multiple guards can be
true simultaneously: `(: i : 0..9 : i >= 3 -> print(42))`.
Compiles and links.
