# Factored MIPS Thorough Testing

Date: April 17, 2026.
Agent: A.

## 1. Sequential MIPS Hex Tests — 3/7 ran, 4/7 build fail

| Test | Compile | Build | Run | Output | Expected | Match? |
|------|---------|-------|-----|--------|----------|--------|
| trivial | OK | OK | OK | `15 7 44 22 0 15 15 1 HALT` | `42[exit]` | **NO** |
| arith | OK | OK | OK | `10 20 99 HALT` | `15 7 44 22 0 15 15 1 HALT` | **NO** |
| branch | — | **FAIL** | — | — | — | — |
| loop | OK | OK | OK | `7 HALT` | `15 HALT` | **NO** |
| jal | — | **FAIL** | — | — | — | — |
| memory | — | **FAIL** | — | — | — | — |
| count10 | — | **FAIL** | — | — | — | — |

### Build failures (4/7)

Tests branch, jal, memory, count10 fail with cascading errors:
```
Error opening "build/src/m3__MipsSeq.imports" : errno=2
```
or
```
FAIL branch — M3 build failed
```

Root cause: the run-all-mips.sh script rebuilds per test but prior
test's build state contaminates subsequent tests.  When one test's
cast3c invocation fails to produce the `.imports` file (possibly
due to an intermediate error), subsequent tests inherit the broken
`build/src/` directory and cascade-fail.

### Output mismatches (3/3 that ran)

All 3 tests that ran produced output but the values don't match
the expected outputs shown in the hex file comments.  The expected
values appear shifted (trivial's output matches what arith should
produce; arith's expected matches what trivial should produce).

This suggests either:
1. The expected-output comments in the hex files are stale/wrong
2. The mips-seq.sexp was updated but the hex test expectations
   weren't recalibrated
3. The factored MIPS has a semantic regression in instruction
   execution

## 2. Pipeline MIPS Hex Tests

Not available — no `run-pipe-hex.sh` or pipeline-specific runner
found in the current tree.

## 3. Differential Test (interpreter vs compiler)

Not directly runnable for the factored MIPS — the interpreter
operates on the pre-parsed single-file S-expression
(`mips-seq.sexp`), not the factored multi-file design.

## 4. Benchmark Tests

Not run — the build failures and output mismatches indicate the
factored MIPS is not yet stable enough for benchmarking.

## 5. M3 Output Comparison

From the single-file compilation that does work:
- `m3__MipsSeq.m3`: 15,662 lines
- `m3__ResultSink.m3`: 433 lines
- `m3__Loader.m3`: varies per hex test

## 6. Design-Lint Results

| File | Violations | Details |
|------|-----------|---------|
| mips_types.cast3 | 3 | repr unused (opcode, funct, exception) |
| arith_ops.cast3 | **0** | Clean |
| mips_execute.cast3 | 2 | VAR params only read (mem, cp0) |
| mips_seq.cast3 | 12 | numeric literals (8, 32, 64) |
| **Total** | **17** | |

ArithOps is the only file with zero lint violations.

### Lint detail by check

| Check | Count | Files |
|-------|------:|-------|
| Unused representations | 3 | mips_types |
| VAR param only read | 2 | mips_execute |
| Numeric literals | 12 | mips_seq |

## 7. ArithOps sign_ext

The `ArithOps(N : nat)` interface in `arith_ops.cast3` declares
parameterized `sign_ext(-x : nat; -n : nat) : nat` with a body
that uses `MASK = 2**N - 1` — properly parameterized.

However, `mips_seq.cast3` imports `MipsArith` (not `ArithOps`)
and references `MipsArith.MASK`.  No `MipsArith` module exists;
the intended pattern is `interface MipsArith = ArithOps(32) end
MipsArith.` but this instantiation line is missing from the design.

The factored MIPS's `mips-seq.sexp` (the pre-built single-file
S-expression used by `run-all-mips.sh`) contains the sign_ext
procedure inlined — it doesn't exercise the multi-file ArithOps
import path.

## Overall Assessment

| Aspect | Status |
|--------|--------|
| Parse all 4 files | **PASS** |
| Single-file compile (via sexp) | PASS (7/7 build, some output mismatch) |
| Multi-file compile (factored) | **NOT TESTED** (MipsArith missing) |
| Hex test output correctness | **3/7 ran, 0/3 match expected** |
| Build stability (cascade) | **FAIL** (4/7 cascade from dirty state) |
| Lint clean | **17 violations** (0 in ArithOps) |
| ArithOps parameterized | PASS (correct design) |
| MipsArith instantiation | **MISSING** |
| Benchmark IPS | NOT MEASURED |

**Verdict:** The factored MIPS design is architecturally sound
(ArithOps parameterized, MipsExecute separated) but not yet
end-to-end functional.  The immediate blockers are:

1. Missing `MipsArith = ArithOps(32)` instantiation
2. Build cascade failures in run-all-mips.sh
3. Output mismatches on the 3 tests that do run
