# Triage: Deterministic Replication Build Errors (Batch 2)

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| repl-loop-det-n1-proc | FAIL | Parse error (procedure in CHP) |
| repl-loop-det-n5-nested | FAIL | Lowering crash (idx type) |
| repl-loop-det-n5-proc | FAIL | Parse error (procedure in CHP) |
| repl-loop-det-n5-simple | FAIL | Parse error (nested sel as guard) |
| repl-loop-det-n16-proc | FAIL | Parse error (procedure in CHP) |

## Root Causes

### Bug 1: PARSE-FAIL-PROCEDURE (3 tests: n1-proc, n5-proc, n16-proc)

```
syntax error near [reserved word: procedure]
```

The parser does not accept `procedure` declarations inside CHP
`begin...end` blocks. The `procedure` keyword is reserved but
not valid in that grammar position.

### Bug 2: PARSE-FAIL-NESTED-SEL (1 test: n5-simple)

```
syntax error near '['
```

The parser does not accept a selection expression `[ g -> S [] ... ]`
in the guard position of a replicated selection arm. The grammar
expects a simple boolean expression as the guard.

### Bug 3: LOWER-FAIL-REPL-INDEX (1 test: n5-nested)

```
ERROR: cast3c -c: expected a string, got: j
(called from) eval (string->symbol idx-name)
```

The CHP-3 lowering pass receives the replication index variable as
a symbol but `(string->symbol idx-name)` expects a string. The index
name arrives as a symbol from the parser/elaborator but the lowering
code assumes it will be a string.

## Individual Test Details

### repl-loop-det-n1-proc — FAIL (parse)

Feature: replicated selection (range 0..0, single guard) with
procedure call in body. `procedure dec(...)` declared in CHP block.

### repl-loop-det-n5-nested — FAIL (lowering)

Feature: nested replicated selections (outer `i`, inner `j`) where
inner range depends on a variable (`1..x`). No procedure declarations.

### repl-loop-det-n5-proc — FAIL (parse)

Feature: replicated selection (range 0..0) with procedure calls and
arithmetic in body.

### repl-loop-det-n5-simple — FAIL (parse)

Feature: replicated selection (range 0..2) with nested deterministic
selection `[ ... ]` used as a guard condition.

### repl-loop-det-n16-proc — FAIL (parse)

Feature: replicated selection with large range (1..15), procedure call,
multi-statement body.
