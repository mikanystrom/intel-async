# Sprint 2 MIPS Performance Benchmark Results

Date: 2026-04-28
Branch: cast3-agent-b
Platform: ARM64_DARWIN (Apple Silicon)

## Test Environment

- Interpreter built from cast3/interp/src with all sprint 2 changes
- Parser: cast3/parse/ARM64_DARWIN/cast3fe (rebuilt)
- Elaborator: cast3/elaborate/src/ (mscheme)
- Tests: cast3/tests/interp/hex/*.hex

## Individual Test Results

| Test      | Words | Result  | Wall Time | Notes |
|-----------|-------|---------|-----------|-------|
| trivial   |    5  | PASS    | 1.9s      | prints 42, clean exit |
| arith     |   17  | PASS    | 2.9s      | correct arithmetic outputs |
| branch    |   25  | HANG    | >60s      | deadlock after first RESET |
| loop      |   13  | HANG    | >60s      | deadlock after first RESET |
| jal       |   13  | HANG    | >60s      | deadlock after first RESET |
| memory    |   30  | PASS    | ~3s       | prints 42, 100, clean exit |
| count10   |   34  | WRONG   | >60s      | prints 0 repeatedly, never terminates |

**Summary: 3 pass, 3 deadlock, 1 wrong output**

## Deadlock Analysis

Tests that hang (branch, loop, jal) all deadlock immediately
after the first instruction fetch (RESET?1). These tests require
MIPS instructions not exercised by trivial/arith/memory — likely
branch instructions (beq/bne), jump-and-link (jal), or load/store
with offsets. The deadlock occurs in the CHP channel scheduler,
suggesting the interpreter's MipsSeq process gets stuck waiting
for a channel rendezvous that never completes.

## count10k Benchmark

Could not run count10k — count10 (prerequisite) does not produce
correct output. The count10 test prints 0 repeatedly instead of
1..10, indicating a bug in either the MIPS execution logic or the
syscall handler's print-integer path.

## Baseline Comparison

The 51.5-second baseline for count10k (from before sprint 2)
was measured on a working interpreter that could execute all
tests. The current branch cannot reproduce that benchmark due
to the deadlock/correctness issues above.

## Conclusion

The call-by-reference optimization for +/+- parameters (sprint 2)
cannot be benchmarked via MIPS hex tests on this branch because
3 of 7 tests deadlock and the count10/count10k tests produce
wrong output. The 3 passing tests (trivial, arith, memory) run
in 2-3 seconds each, dominated by parse/elaborate overhead, so
they don't exercise enough interpreter cycles to measure the
optimization's impact.

**Recommended next steps:**
1. Debug the branch/loop/jal deadlock (likely a MipsSeq CHP issue)
2. Debug count10 wrong output (syscall handler or register file)
3. Re-run count10k benchmark once tests pass
