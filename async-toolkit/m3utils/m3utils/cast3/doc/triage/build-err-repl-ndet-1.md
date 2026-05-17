# Triage: Nondeterministic Replication Build Errors (Batch 1)

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| repl-loop-ndet-n0c-nested | FAIL | make-binop of empty list |
| repl-loop-ndet-n0c-proc | FAIL | Parse error (procedure in CHP) |
| repl-loop-ndet-n0c-simple | FAIL | make-binop of empty list |
| repl-loop-ndet-n0r-nested | FAIL | make-binop of empty list |
| repl-loop-ndet-n0r-proc | FAIL | Parse error (procedure in CHP) |
| repl-loop-ndet-n0r-simple | FAIL | make-binop of empty list |
| repl-loop-ndet-n1-proc | FAIL | Parse error (procedure in CHP) |
| repl-loop-ndet-n16-proc | FAIL | Parse error (procedure in CHP) |
| repl-loop-ndet-n5-proc | FAIL | Parse error (procedure in CHP) |

## Root Causes

### Bug 1: make-binop of empty list (4 tests)

Tests: n0c-nested, n0c-simple, n0r-nested, n0r-simple

```
ERROR: cast3c -c: ("make-binop of empty list")
(called from) eval (make-binop '| g-list)
```

The `remove-do` pass in compile2 collects guard expressions into
`g-list` and builds `(make-binop '| g-list)`. When the replicated
range is empty (e.g., `1..0`), `g-list` is empty and `make-binop`
crashes.

Fix: when `g-list` is empty, the OR expression should be `false`.

### Bug 2: Parse failure — procedure in CHP (5 tests)

Tests: n0c-proc, n0r-proc, n1-proc, n5-proc, n16-proc

```
Semantic error: parse failed for imported file
```

The parser cannot handle `procedure` declarations inside a CHP
`begin...end` block. The nested `begin procedure ... var ... begin
... end` structure is not accepted.

## Individual Test Details

### repl-loop-ndet-n0c-simple — make-binop

Nondeterministic replicated guard `(: i : 1..HI : ...)` with const
HI=0 (empty range), simplest body.

### repl-loop-ndet-n0c-nested — make-binop

Nested nondeterministic replicated guards with zero outer replicas
via constant. Body contains inner replication.

### repl-loop-ndet-n0c-proc — parse

Zero-replica ndet guard with procedure call in body, constant bound.

### repl-loop-ndet-n0r-simple — make-binop

Runtime zero-count. `var hi := 0;` then `(: i : 1..hi : ...)`.

### repl-loop-ndet-n0r-nested — make-binop

Runtime zero-count with nested replication in body.

### repl-loop-ndet-n0r-proc — parse

Runtime zero-count with procedure call in body.

### repl-loop-ndet-n1-proc — parse

Single-replica (range 0..0) ndet guard with procedure call.

### repl-loop-ndet-n5-proc — parse

4-replica ndet guard with procedure call, index in guard condition.

### repl-loop-ndet-n16-proc — parse

15-replica ndet guard with procedure call, multi-statement body.
