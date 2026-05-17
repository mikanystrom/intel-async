# Triage: Deterministic Replication Build Errors (Batch 1)

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| repl-det-all-true | PASS | (compiles and links) |
| repl-det-in-sel | PASS | (compiles and links) |
| repl-det-proc | FAIL | Parse error |
| repl-loop-det-n0c-nested | FAIL | make-binop of empty list |
| repl-loop-det-n0c-proc | FAIL | Parse error |
| repl-loop-det-n0c-simple | FAIL | make-binop of empty list |
| repl-loop-det-n0r-nested | FAIL | make-binop of empty list |
| repl-loop-det-n0r-proc | FAIL | Parse error |
| repl-loop-det-n0r-simple | FAIL | make-binop of empty list |

## Root Causes

### Bug 1: `make-binop of empty list` (4 tests)

Tests affected: n0c-nested, n0c-simple, n0r-nested, n0r-simple

```
ERROR: cast3c -c: ("make-binop of empty list")
(called from) eval (make-binop '| g-list)
```

The `remove-do` pass in compile2 transforms replicated selections into
while-loop form. It collects guard expressions into `g-list` and builds
`(make-binop '| g-list)` for the loop continuation condition. When the
replicated range is empty (e.g., `1..0`), `g-list` is empty and
`make-binop` crashes because it cannot OR zero operands.

Fix: when `g-list` is empty, the OR expression should be `false`
(the loop body is never entered).

### Bug 2: Parse failure with procedure in CHP (3 tests)

Tests affected: repl-det-proc, n0c-proc, n0r-proc

```
ERROR: Semantic error: parse failed for imported file '../src/<Name>.cast3'.
```

The parser cannot handle `procedure` declarations inside a CHP `begin`
block followed by `var` declarations and a nested `begin`. Pattern:

```
begin
  procedure f(...) = begin ... end f;
  var x : ...; begin
    ...
  end
```

Fix: parser needs to accept procedure declarations interleaved with
variable declarations in CHP blocks, or test syntax needs adjustment.

## Individual Test Details

### repl-det-all-true — PASS

Feature: replicated selection `([] i : 0..9 : true -> print(i))` where
ALL guards are `true`.

### repl-det-in-sel — PASS

Feature: replicated selection nested inside a regular selection.
`[ mode=0 -> ... [] mode=1 -> ([] i : 0..7 : i=x -> ...) ]`

### repl-det-proc — FAIL (parse)

Feature: replicated selection with procedure call in body.
Uses `procedure sq(...) = begin ... end sq;` before the replication.

### repl-loop-det-n0c-simple — FAIL (make-binop)

Feature: simplest zero-count case. `const HI = 0;` then
`*[ ([] i : 1..HI : false -> x := 0) ]`. Should be a no-op.

### repl-loop-det-n0c-nested — FAIL (make-binop)

Feature: zero-count with nested replication in body.
`*[ ([] i : 1..HI : false -> ([] j : 0..1 : true -> x := 0)) ]`

### repl-loop-det-n0c-proc — FAIL (parse)

Feature: zero-count with procedure call in body.
Same parse issue as repl-det-proc.

### repl-loop-det-n0r-simple — FAIL (make-binop)

Feature: runtime zero-count. `var hi : bits[8]; hi := 0;`
`*[ ([] i : 1..hi : false -> x := 0) ]`

### repl-loop-det-n0r-nested — FAIL (make-binop)

Feature: runtime zero-count with nested replication in body.

### repl-loop-det-n0r-proc — FAIL (parse)

Feature: runtime zero-count with procedure call in body.
Same parse issue as repl-det-proc.
