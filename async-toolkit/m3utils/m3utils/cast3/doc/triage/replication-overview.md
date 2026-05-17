# Triage: Replication Feature Overview

Date: 2026-05-16

## Syntax

Deterministic replicated selection (`[]` separator):
```
([] i : lo..hi : guard -> body)
```

Nondeterministic replicated selection (`:` separator):
```
(: i : lo..hi : guard -> body)
```

Can appear standalone or inside regular guard lists as a `guard_element`.

## Test Categories (82 tests total)

| Category | Count | PASS | COMPILE-ERR | FAIL |
|----------|-------|------|-------------|------|
| repl-det-* | 15 | 12 | 3 | 0 |
| repl-nondet-* | 7 | 5 | 2 | 0 |
| repl-loop-det-* | 15 | 6 | 7 | 2 |
| repl-loop-ndet-* | 15 | 6 | 7 | 2 |
| repl-sel-det-* | 15 | 9 | 6 | 0 |
| repl-sel-ndet-* | 15 | 9 | 5 | 1 |
| **Total** | **82** | **47** | **32** | **3** |

Pass rate: 57% (47/82)

## Pattern Analysis

### What passes:
- Simple replicated selections (no procedures, literal ranges)
- Compile-time zero-count in selections (correctly ABORT)
- Moderate-size ranges (n1, n5) in non-loop contexts

### What fails by pattern:

| Pattern | Tests | Root Cause |
|---------|-------|------------|
| ALL `-proc` variants | 17 | Parser rejects `procedure` in CHP blocks |
| ALL `n0r` variants (runtime zero) | 10 | Lowerer: `string->symbol` on symbol index |
| `n0c` loop variants | 4 | `make-binop` crash on empty guard list |
| `n5-nested` loop | 1 | Same lowerer index-type bug |
| Large-range loop (n16, n5) | 3 | Wrong output (semantic bug in loop exit) |

## Root Causes (4 distinct bugs)

### BUG-1: PARSE-FAIL-PROCEDURE (17 tests)

Parser grammar does not allow `procedure` declarations inside CHP
`begin...end` blocks. Syntax error on the `procedure` keyword.

### BUG-2: LOWER-FAIL-REPL-INDEX (10 tests)

`cast3c-lower.scm` calls `(string->symbol idx-name)` but the parser
emits the replication index as a symbol, not a string.

Fix: `(if (symbol? idx-name) idx-name (string->symbol idx-name))`

### BUG-3: make-binop of empty list (4 tests)

The `remove-do` pass builds `(make-binop '| g-list)` for loop guards.
When zero replications produce an empty guard list, `make-binop` crashes.

Fix: return `false` when `g-list` is empty.

### BUG-4: Wrong loop output (3 tests)

Replicated do-loops with larger ranges (n5, n16) produce incorrect
iteration counts. Semantic bug in loop termination logic.

## Priority Assessment

| Bug | Impact | Effort | Priority |
|-----|--------|--------|----------|
| BUG-2 | 10 tests | Trivial (1-line) | HIGH |
| BUG-3 | 4 tests | Simple (empty-list check) | HIGH |
| BUG-4 | 3 tests | Medium (semantic debugging) | MEDIUM |
| BUG-1 | 17 tests | Large (parser grammar change) | LOW (broader issue) |
