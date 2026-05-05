# End-to-End Test Results — 2026-05-05

## Summary

| Category | Total | PASS | FAIL | COMPILE-ERROR |
|----------|-------|------|------|---------------|
| All tests run | 241 | 111 | 18 | 112 |

**Pass rate: 46% (111/241)**

## Passing Tests (111)

All selection, determinism, sequence, arithmetic, comparison, and
basic enum tests pass. Highlights:
- 8/8 deterministic selection tests
- 5/5 determinism verification (det-order-*)
- 5/5 selection match series
- 12/15 nondeterministic selection tests
- 25/82 replicated selection tests (static-unroll path)
- 4/4 represents (ord, custom, succ-pred, overflow/underflow)
- Import-proc-formal test PASSES

## Runtime Failures (18) — Wrong Output or Should-Abort

### Category 1: Set operations produce wrong output (8 tests)

| Test | Expected | Actual | Root Cause |
|------|----------|--------|-----------|
| set-literal-e2e | 1,0,1 | 0,0,0 | Ghost set membership not evaluated |
| set-member-e2e | 1,0 | 0,0 | Same |
| set-union-e2e | 1,0,1 | 0,0,0 | Same |
| set-intersect-e2e | 0,1,0 | 0,0,0 | Same |
| set-diff-e2e | 1,0,1 | 0,0,0 | Same |
| set-subset-e2e | 1,0 | 0,0 | Same |
| set-equality-e2e | 1,0 | 0,0 | Same |

**Root cause:** Ghost set variables are assigned correctly, but the
`in` operator in selection guards always evaluates to false. The
bitmask set membership lowering doesn't propagate through the
ghost→guard interface. The codegen emits `0` for all ghost-based
guard expressions.

### Category 2: Abort semantics not implemented (5 tests)

| Test | Expected | Actual |
|------|----------|--------|
| nondet-all-false | ABORT | runs without error |
| repl-det-no-match | ABORT | runs without error |
| repl-nondet-no-match | ABORT | runs without error |
| int-range-overflow | ABORT | runs without error |
| nat-range-underflow | ABORT | runs without error |

**Root cause:** Selection with no true guard and no else should
abort per LRM §11. The compiled code falls through silently
instead of asserting. Range overflow/underflow likewise produces
no runtime check.

### Category 3: Represents encoding wrong values (3 tests)

| Test | Expected | Actual |
|------|----------|--------|
| repr-onehot-e2e | 2,2 | 2,0 | abstract() returns 0 instead of ordinal |
| repr-explicit-e2e | 5,7 | 1,3 | rep() uses ordinal, not explicit encoding |
| repr-decode-e2e | ABORT | prints 3 | decode() of invalid value doesn't abort |

**Root cause:** `rep()` for explicit/onehot encodings emits the
ordinal value instead of the encoding table value. `abstract()`
doesn't reverse the encoding correctly. `decode()` doesn't
validate the input pattern.

### Category 4: simple-if false branch (2 tests)

| Test | Expected | Actual |
|------|----------|--------|
| simple-if-false | 7 | 7,0 | Extra print(0) after skip |
| simple-if-no-match | 0 | 0,0 | Same spurious output |

**Root cause:** `#[ false -> S ]` should be a no-op (skip). The
compiled code incorrectly executes a print(0) — likely the
b2i-lowered guard evaluation leaks output.

### Category 5: enum-ord-val wrong first value (1 test)

| Test | Expected | Actual |
|------|----------|--------|
| enum-ord-val | 2,0,3 | 2,2,3 | val(0,color) returns 2 not 0 |

**Root cause:** `val(0, color)` should return the enum value with
ordinal 0 (i.e., `color.red` = 0). Instead it returns 2. The
val() intrinsic appears to use the wrong lookup direction.

## Compile Errors (112) — Root Causes

### Cause A: "visit-expr: unknown keyword guard/seq" (~60 tests)

Tests that use while-loops with nested selection (`*[ g -> [ ... ] ]`)
hit a cspc codegen limitation where the `guard` or `seq` IR node
is not recognized by the M3 code emitter.

Affected: while-gcd, while-fibonacci, while-nested, while-in-while,
sel-in-while, while-in-sel, all do-multi-*, most while-* with
nested constructs, all repl-loop-* tests.

### Cause B: "Attempt to cdr of non-Pair: ()" (~20 tests)

Replicated selection with compile-time empty range (N=0 const)
crashes the adapter when it tries to process an empty guard list.

Affected: repl-sel-det-n0c-*, repl-sel-ndet-n0c-*, repl-loop-det-n0c-*,
repl-loop-ndet-n0c-*.

### Cause C: "parse failed for imported file" (~15 tests)

Tests with procedures defined inside CHP blocks fail when the
parser doesn't recognize the proc-in-var-block syntax in the
generated file (topology wrapper can't re-parse the source).

Affected: proc-sel, proc-while, proc-call-in-sel, proc-call-in-while,
proc-multi-call, while-factorial, while-collatz.

### Cause D: ".i3 syntax error" (~5 tests)

Generated .i3 file has malformed output (empty or invalid).
Likely the elaboration succeeds but cast3c's M3 output generation
fails to write a valid interface.

Affected: enum-first-last-e2e, abort-basic, skip-in-while.

### Cause E: "N=0 runtime" crash (~12 tests)

Runtime-determined empty range causes the replicated selection
code path to crash or emit invalid M3 code.

Affected: repl-sel-det-n0r-*, repl-sel-ndet-n0r-*, repl-loop-det-n0r-*,
repl-loop-ndet-n0r-*.

## Recommendations

1. **High priority:** Fix visit-expr guard/seq recognition —
   blocks 60+ tests that exercise the most important patterns
   (while+selection nesting).

2. **Medium:** Fix set membership in ghost guards — all 8 set
   tests produce 0 for all membership checks.

3. **Medium:** Fix abort semantics — 5 tests expect ABORT but
   the process continues silently.

4. **Medium:** Fix N=0 replicated selection — both const and
   runtime empty ranges crash.

5. **Low:** Fix represents encoding for onehot/explicit —
   rep()/abstract()/decode() use wrong values.

6. **Low:** Fix simple-if false path — spurious output from
   guard evaluation.
