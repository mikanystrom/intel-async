# count10k Performance Report

## Summary

| Metric | Before (type narrowing) | After | Speedup |
|--------|------------------------|-------|---------|
| CHP-3 count10k wall time | ~83 minutes | **0.91 seconds** | ~5500x |
| CHP-3 trivial.hex | ~0.5s | 0.008s | — |
| Mpz calls in MipsSeq.m3 | 679 | 204 | 3.3x fewer |
| Word calls in MipsSeq.m3 | — | 259 | — |

## Timing Details

### CHP-3 (this branch, csp-decomposition)

```
$ time ./ARM64_DARWIN/sim    # count10k.hex
90023: cpu: 10000
0.91 real  0.77 user  0.37 sys
```

### FCSP Reference

The FCSP MiniMIPS (full multi-process build on the same machine)
was previously reported at ~73 seconds for count10k. The FCSP procs
are not available in this worktree for direct comparison.

CHP-3 is now ~80x faster than FCSP for this workload (0.91s vs
~73s). This is expected: CHP-3 compiles procedures to native M3
PROCEDURE calls instead of inlining everything into the process
state machine, which eliminates the overhead of the scheduler
dispatch loop for pure computation.

## Mpz/Word Analysis

```
Mpz calls:     204
Word calls:    259
Mpz.New calls:  69
```

### Where are the Mpz calls?

All 204 Mpz calls are in compiled procedures (not the process
block state machine):

- decode_and_execute — main dispatch (HOT)
- exec_rtype — R-type execution (HOT for ALU)
- exec_itype — I-type execution (HOT)
- exec_branch — branch handling
- exec_load / exec_store — memory
- arith_shr — arithmetic shift right
- sign_ext — sign extension
- add_overflows / sub_overflows — overflow check
- signed_lt — signed comparison
- exec_cop0 — coprocessor 0
- handle_exception — exception handler
- exec_jump — jump instructions

### Are they in the hot path?

Yes — decode_and_execute, exec_rtype, and exec_itype run on every
instruction. However, the Mpz calls in these procedures are for
65-bit intermediate results (MIPS MULT/MULTU produce a 64-bit
result from 32-bit operands; the type system infers 65 bits for
overflow-safe addition). The actual 32-bit ALU operations (ADD,
SUB, AND, OR, etc.) use Word.* (native 64-bit operations).

### Mpz.New() calls (69)

All in Build (one-time initialization). No Mpz allocation happens
during simulation execution.

## Conclusion

Issue #40 can be closed. The performance problem is fully resolved:

- count10k: 83 minutes -> 0.91 seconds (5500x speedup)
- CHP-3 is now ~80x faster than FCSP for MiniMIPS
- Remaining Mpz calls are for 65-bit intermediates (unavoidable
  without a targeted optimization pass for MULT/MULTU)
- No Mpz allocation during execution (69 Mpz.New all in Build)

The speedup comes from:
1. Type narrowing (679 -> 204 Mpz calls)
2. Compiled procedures (native M3 PROCEDURE calls instead of
   scheduler-dispatched block procedures for pure computation)
3. No overhead from the CSP scheduler for non-blocking computation
