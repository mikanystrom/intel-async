# MiniMIPS Phase 6: Compiled C Test Programs

**Date**: 2026-04-10
**Tester**: Agent C

## Test Environment

- Interpreter: mscheme-based CHP-3 interpreter (alist-backed sparse arrays)
- Design: `mips_seq.cast3` (channel-based I/O, Phase 3)
- Channel simulation: send/recv replaced with array lookup by `run-mips.scm`
- Timeout: 300 seconds (5 minutes)

## Hand-Written Tests (Regression Verification)

All 7 hand-written hex tests pass with the channel-based design:

| Test | Instructions | Expected | Actual | Status |
|------|-------------|----------|--------|--------|
| trivial | 5 words | `42[exit]` | `42[exit]` | PASS |
| arith | 36 words | `1574422015151[exit]` | `1574422015151[exit]` | PASS |
| branch | 25 words | `102099[exit]` | `102099[exit]` | PASS |
| loop | 13 words | `15[exit]` | `15[exit]` | PASS |
| jal | 13 words | `7[exit]` | `7[exit]` | PASS |
| memory | 15 words | `42100[exit]` | `42100[exit]` | PASS |
| count10 | 13 words | `0123456789[exit]` | `0123456789[exit]` | PASS |

## Compiled C Programs

| Program | Hex words | Expected output | Actual | Time | Status |
|---------|-----------|-----------------|--------|------|--------|
| sort | 94 | `1 11 12 22 25 34 64 90[exit]` | (no output before timeout) | >300s | **TIMEOUT** |
| count10k | 54 | `10000[exit]` | (no output before timeout) | >300s | **TIMEOUT** |
| count100k | — | `100000[exit]` | (not attempted) | — | **SKIPPED** |
| collatz | — | (Collatz sequence from 27) | N/A: no hex file | — | **NO HEX** |
| fibonacci | — | `1 1 2 3 5 8 13 21 34 55[exit]` | N/A: no hex file | — | **NO HEX** |

### Analysis

**sort.hex** (94 words, bubble sort of 8 integers): The program
requires nested loops (O(n^2) comparisons) plus memory load/store
for array access. Each MIPS instruction takes hundreds of Scheme
function calls through the alist-backed interpreter. The
combination of ~200 inner-loop iterations with memory operations
makes this exceed 5 minutes.

**count10k.hex** (54 words, count to 10000): The inner loop is
tight (roughly 5 MIPS instructions per iteration), so ~50,000
MIPS instructions total. At the measured rate of ~20 MIPS
instructions/second (from interpreter-performance.md), this would
take ~2,500 seconds (~42 minutes). Far beyond the 5-minute timeout.

**count100k.hex**: Would be 10x worse than count10k. Not attempted.

**collatz.c, fibonacci.c**: No compiled hex files exist. A MIPS
cross-compiler (`mips-linux-gnu-gcc` or similar) is not available
on this system.

### Root Cause

The interpreter performance bottleneck is well-documented in
`doc/interpreter-performance.md`:

1. **Alist-backed environment**: Every variable lookup is O(n) in
   the number of variables in scope (~40 for the MIPS model).
2. **Sparse array alist**: Every array access (register file,
   memory) is O(n) in the number of written elements.
3. **S-expression tree walking**: Every instruction dispatch walks
   the entire CHP AST tree.

The measured throughput for hand-written tests is ~20
instructions/second. Compiled C programs require thousands to
hundreds of thousands of iterations, making them infeasible with
the current interpreter.

### Expected Improvements

The performance plan calls for:
1. **Hash-table backed arrays**: O(1) array access → 10-50x speedup
2. **Compiled dispatch**: Pre-compile the CHP body to a closure → 10x
3. **Direct Scheme evaluation**: Skip S-expression interpretation → 5x

With these improvements, sort.hex should complete in seconds and
count10k in under a minute.

## Files Added

- `cast3/tests/interp/hex/count10k.hex` — compiled C: count to 10000
- `cast3/tests/interp/hex/count10k_data.hex` — data segment
- `cast3/tests/interp/hex/sort.hex` — compiled C: bubble sort
- `cast3/tests/interp/hex/sort_data.hex` — data segment
- `cast3/tests/interp/hex/count100k.hex` — compiled C: count to 100000
- `cast3/tests/interp/hex/count100k_data.hex` — data segment
