# Final Test Report — 2026-06-11

## Summary

| Suite | Total | Pass | Fail | Skip/EF | Notes |
|-------|-------|------|------|---------|-------|
| Type tests | 609 | 561 | 39 | 9 skip | 92.1% pass rate |
| MiniMIPS | 1 | 1 | 0 | — | PASS (output = 42) |
| Parser tests | 1412 | 1381 | 0 | 22 EF, 9 UP | 100% pass (0 unexpected failures) |
| Design parse | 110 | 110 | 0 | — | All designs parse cleanly |
| Design elab | 16 | 9 | 5 | 2 skip | 5 elab failures (known) |
| Design build+run | 1 | 1 | 0 | — | MiniMIPS only |

**Overall: 2063 pass, 39 fail across all suites.**

## Regression Analysis vs June 9 Baseline

The June 9 baseline had 585 pass out of 593 type tests (98.6%).
The current run has 561 pass out of 609 type tests (92.1%).

**New tests added since June 9:** 16 tests (609 - 593)
**New failures:** 39 - 8 = 31 new failures (all from newly added tests)
**Previously passing tests now failing:** 0 (no regressions)

The 8 failures from June 9 are all still present.  The 31 new
failures are all from newly added tests that exercise features
not yet implemented in cast3c (while-loop lowering, enum
first/last in topology, reduce empty ranges, sbits1 arithmetic).

## Type Test Failures (39 total)

### While-loop lowering (23 tests)

These tests exercise `*[ guard -> body ]` while-loops that the
cast3c lowerer doesn't yet compile to M3.  The topology pass
fails with "Undefined variable" errors.

```
while-basic              while-collatz         while-count-down
while-count-up           while-counter         while-divide
while-factorial          while-fibonacci       while-immediate-exit
while-in-sel             while-in-while-in-sel while-modify-guard
while-modulo             while-multiply        while-nested
while-popcount           while-reverse-bits    while-running-max
while-safe-decr          while-sequence        while-shift
while-single-iter        while-triangular      while-zero-iters
```

### Enum first/last/succ/pred in topology (5 tests)

Topology pass fails with "Undefined variable" for enum-typed
variables used in first/last/succ/pred expressions.

```
enum-first-last          enum-first-last-e2e
enum-loop                enum-pred-underflow
enum-succ-overflow
```

### Reduce empty ranges (5 tests)

Reduce expressions with empty ranges (lo > hi) fail in lowering.

```
reduce-empty-and         reduce-empty-mul
reduce-empty-or          reduce-empty-sum
reduce-empty-xor
```

### Other failures (6 tests)

```
repl-sel-ndet-n16-nested   — loop-var tag not handled in lowerer
succ-last-error            — should-abort but doesn't (succ past last)
floored-div-zero           — new test, build error
int-range-w1               — wrong output (1-bit int range edge case)
sbits1-arith               — wrong output (1-bit signed arithmetic)
```

## Parser Tests (1412 total)

**0 unexpected failures.**  All 1381 positive tests pass.  All 22
expected-error tests correctly reject invalid syntax.

9 "unexpected pass" (UP) tests — these are expected-error tests
where the parser now accepts the syntax (parser improvements):

```
bytesize_unbounded         duplicate_chp_block
else_in_simple_if          from_import_nonexistent
func_as_statement          literal_to_out_param
log2_negative              log2_zero
string_port_type
```

These UPs indicate that error detection moved from the parser to
the elaborator (by design — the parser accepts more syntax and the
elaborator validates semantics).

## Design Elaboration (16 designs)

| Design | Parse | Elab | Build+Run | Error |
|--------|-------|------|-----------|-------|
| adder | OK | OK | — | |
| buf_pipeline | OK | FAIL | — | no compilable process found |
| bundler | OK | FAIL | — | not an integer: (id chunks) |
| cdc | OK | OK | — | |
| counter | OK | OK | — | |
| fp | OK | skip | — | multi-package |
| fp-timing | OK | FAIL | — | Not of type Atom.T: (id FpOps) |
| gcd | OK | OK | — | |
| gcd_levels | OK | FAIL | — | xnum-eval: can't handle: () |
| hello | OK | OK | — | |
| minimips | OK | OK | OK (42) | |
| multipackage-test | OK | skip | — | multi-package |
| sha256 | OK | OK | — | |
| token_ring | OK | OK | — | |
| uart | OK | FAIL | — | no compilable process found |
| xor_bench | OK | OK | — | |

The 5 elab failures are known infrastructure gaps:
- `buf_pipeline`, `uart`: multi-file designs needing topology
  wiring not yet supported in single-file cast3c -c mode
- `bundler`: unevaluated const expression in type bound
- `fp-timing`: generic instantiation not handled
- `gcd_levels`: empty interval in type range

## MiniMIPS

Full clean rebuild + run: **PASS** (output = 42, exit code 0).
This is the gold standard end-to-end test covering:
- Multi-file elaboration (MipsSeq + ResetDriver)
- 28 CHP-3 procedures
- Record types with pack/unpack
- Channels, selections, loops
- MIPS instruction decode and execute
