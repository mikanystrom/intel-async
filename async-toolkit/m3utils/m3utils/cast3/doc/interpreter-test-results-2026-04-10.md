# Interpreter Test Suite Results

**Date**: 2026-04-10
**Reviewer**: Agent D
**Test runner**: `cast3/scripts/run-interp-tests.sh`
**Test directory**: `cast3/tests/interp/` (16 .cast3 files + 16 .expected-output)

## Summary

```
================================================================
  Total: 16 pass, 0 fail, 0 skip
================================================================
```

**All 16 interpreter tests PASS.** The interpreter correctly handles
every feature exercised by the test suite.

## Test inventory

| # | Test name | Feature exercised | Status |
|---|-----------|-------------------|--------|
| 1 | interp_arith | Arithmetic operators (+ - * / % **) | PASS |
| 2 | interp_array | Array indexing | PASS |
| 3 | interp_assign | Assignments — checked vs truncating | PASS |
| 4 | interp_bitwise | Bitwise operators (& \| ^ ~) | PASS |
| 5 | interp_compare | Comparison operators (= # < > <= >=) | PASS |
| 6 | interp_counted_loop | `<i:N:body>` counted loop | PASS |
| 7 | interp_logical | `&&` and `\|\|` basic evaluation | PASS |
| 8 | interp_loop | `*[]` repetition with termination | PASS |
| 9 | interp_pipeline | Simple pipeline (single process emulating two stages) | PASS |
| 10 | interp_proc_call | Procedure call | PASS |
| 11 | interp_record | Record field access | PASS |
| 12 | interp_select_det | Deterministic selection (`[]` separator) | PASS |
| 13 | interp_select_nd | Nondeterministic selection (Dijkstra) | PASS |
| 14 | interp_send_recv | Send/receive (single-process, auto-accept) | PASS |
| 15 | interp_simple_if | `#[ G -> S ]` simple-if (non-blocking) | PASS |
| 16 | interp_var_param | Parameter passing with output | PASS |

## Test runner details

`cast3/scripts/run-interp-tests.sh`:
- Iterates over `cast3/tests/interp/*.cast3`
- For each test, runs `cast3c file.cast3 --interp` (parse → elaborate → interpret)
- Extracts the interpreter output (skipping the elaborator's pretty-printed
  flat-design banner)
- Normalizes output (strips banner lines, trailing whitespace)
- Diffs against `file.expected-output`

`cast3/scripts/run-interp.sh`:
- Helper that runs a single .cast3 file through the interpreter
- Locates `cast3fe` parser and `mscheme`
- Loads types/env/generics/elaborate/interp.scm in order
- Calls `(elaborate-file ...)` then `(interp-design *flat* '() max-steps)`

`cast3/cast3c --interp`:
- Driver flag that triggers the interpreter after elaboration
- Loads `interp.scm` AFTER elaboration (since interp.scm redefines
  `env-lookup` for ref-cell support, which would break the elaborator
  if loaded earlier)

## Coverage assessment

The 16 tests provide good coverage of the interpreter's core capabilities:

### Operators (4 tests)
- Arithmetic, bitwise, comparison, logical short-circuit

### CHP control flow (5 tests)
- Counted loops, repetition with termination, simple-if,
  deterministic selection, nondeterministic selection

### Process structure (3 tests)
- Single-process pipeline, send/receive rendezvous (single-process),
  procedure calls

### Data (3 tests)
- Array indexing, record field access, var (output) parameters

### Type system (1 test)
- Assignment semantics (checked nat vs truncating bits)

## Gaps still present

While all CURRENT tests pass, the interpreter still has known gaps
documented in `interpreter-gaps-2026-04-10.md`:

- **Enum types** (decl, ord/val/succ/pred/first/last) — no test in suite
- **Reduce expressions** (`<+ <* <& <| <^`) — no test in suite
- **Type built-ins** (bitsize, bytesize, etc.) — no test in suite
- **Multi-process subcells** loading from flat-design — no test
- **Bit range** `x{hi:lo}` — no test
- **Set types** — no test

These should be added in a future test expansion. The current 16 tests
cover the most important user-facing features.

## Fixes applied this round

**No fixes were needed** — all tests passed on first run.

The test suite, the interpreter, the run-interp.sh and run-interp-tests.sh
scripts, and the cast3c `--interp` flag are all working correctly together.

## Next steps

1. Expand the test suite to cover the gaps listed above (especially
   enum types and multi-process loading from flat-design)
2. Add an `--interp-trace` mode that emits a more detailed trace
   suitable for waveform comparison
3. Add a CI hook so that any interpreter or grammar change runs
   `run-interp-tests.sh` automatically
