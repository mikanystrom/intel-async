# Test Curation Report

Date: April 21, 2026.

## Inventory

| Directory | .cast3 files |
|-----------|-------------|
| tests/ (top-level) | 276 |
| ch03-lexical | 39 |
| ch04-types | 62 |
| ch05-subtype | 12 |
| ch10-procs | 26 |
| ch11-process | 21 |
| ch12-chp | 55 |
| ch13-expr | 63 |
| ch14-ghost | 12 |
| ch16-pragmas | 8 |
| interactions | 41 |
| interp | 45 |
| manual-walk | 73 |
| multifile | 45 |
| negative | 20 |
| ops | 27 |
| **Total** | **825** |

Companion files: 669 .expected.sexp, 88 .expected-error,
45 .expected-output.

## Stale Syntax

- Old angle-bracket `<...>` syntax: **0** (all converted)
- `var x : T = init` (wrong, should be `:=`): **0** (all fixed)
- Comma-separated generic params: **0**
- Module with params: **1** (`negative/neg-param-on-module.cast3` —
  intentional negative test)

## Feature Coverage Gaps

Features documented in the manual with ZERO or minimal tests:

| Feature | Tests | Status |
|---------|-------|--------|
| Replicated det selection `(: i:N: ...)` | 0 | **NO TESTS** |
| Replicated nondet selection `([] i:N: ...)` | 1 | Minimal |
| `var x := expr` (type inference) | 5 | Parse only, no runtime |
| `string(expr, width)` | 0 | **NO TESTS** |
| `decode(e, T)` | 4 | Parse only |
| `abstract(e)` | 5 | Parse only |
| `rep(e, T)` | 5 | Parse only |
| External procedure FFI | 5 | Parse only, no runtime |
| Non-deterministic scheduling | ~27 | Not tested for fairness |
| MIPS pipeline (multi-process) | 0 | **NOT TESTED** |
| `pragma` statement | 8 | Parse only |
| Procedure/task in CHP block | ~2 | Minimal |

## Tests Still to Write

1. `(: i : N : guard -> body)` — basic replicated det selection
2. `([] i : N : guard -> body)` — replicated nondet with multiple guards
3. `string(expr, width)` — string conversion
4. Multi-process MIPS pipeline through interpreter
5. Recv-discard runtime behavior
6. Conditional expression runtime (`(? cond -> e1 : e2)`)
7. Type inference runtime (verify inferred types are correct)
8. Probe in multi-process guards
9. Non-deterministic selection with multiple true guards

## Contradictions Found

### 1. Replicated selection grammar names swapped

The manual says:
- `([] i : N : guard -> body)` is **deterministic** (expands with `[]`)
- `(: i : N : guard -> body)` is **nondeterministic** (expands with `:`)

The grammar (cast3.y) has the names backwards:
- `chp_repl_det '(' ':' ...` — WRONG, `:` is nondet per manual
- `chp_repl_nondet '(' T_DBRACKET ...` — WRONG, `[]` is det per manual

**Fix needed**: swap names in cast3.y and S-expression tags in ParseExt.e.
