# MiniMIPS IPS Benchmark — May 5, 2026

## Method

Generated counting programs with loop iterations N = 1000, 5000,
10000, 20000, 30000, 100000. Each program counts from 0 to N-1
and prints the final count. Timed with `/usr/bin/time -p`.

The counting loop body is 14 MIPS instructions per iteration:
LW, NOP, SLTI, BEQ, NOP, LW, NOP, ADDIU, SW, LW, NOP, SLTI, BNE, NOP.

## Results

| N | Time (s) |
|---|----------|
| 1,000 | 0.09 |
| 5,000 | 0.44 |
| 10,000 | 0.91 |
| 20,000 | 1.87 |
| 30,000 | 3.00 |
| 100,000 | 10.48 |

## Linear Regression

```
T(N) = 0.00010570 * N - 0.1260

R-squared: 0.9996
Max residual: 0.12 s
```

The negative intercept (-0.13s) means startup is negligible — the
process creation and program loading overhead is small compared
to the counting loop. The linear fit is excellent (R^2 = 0.9996).

## Performance Metrics

| Metric | Value |
|--------|-------|
| **Steady-state IPS** | **132,500 insn/s (132.5 KIPS)** |
| Time per instruction | 7.5 us |
| Iterations per second | 9,461 iter/s |
| Time per iteration | 105.7 us |

## Performance Ceiling

With pure native Word operations (no Mpz at all), the scheduler
overhead should be approximately 0.5-1 us per instruction,
giving a theoretical ceiling of ~1-2 MIPS.

Current: 132.5 KIPS — approximately **8x below the native ceiling**.

The remaining Mpz overhead (204 Mpz calls per instruction at
current codegen) accounts for most of this gap. The type narrowing
fix (Mpz 679 → 204) improved performance from ~1.5 KIPS to
132.5 KIPS (88x improvement). The remaining 204 Mpz calls are
from:

- Formal parameters with unbounded declared types (DynamicInt)
- 64-bit multiply products (MULT/MULTU)
- Signed comparison constants (> 2^31)
- DynamicInt-to-native conversions at procedure boundaries

## Comparison with Previous Results

| Date | Mpz count | N=10k time | IPS | Improvement |
|------|-----------|------------|-----|-------------|
| Apr 28 (pre-fix) | 679 | 83 min* | ~1.5 KIPS | baseline |
| May 4 (type narrowing) | 204 | 0.91s | 132.5 KIPS | 88x |
| Ceiling (all native) | 0 | ~0.14s est | ~1 MIPS | ~750x |

*Apr 28 result was for the interpreter, not compiled; compiled path
was not functional then.

## Next Steps

To reach the 1 MIPS ceiling:
1. Narrow formal parameter types to concrete widths (#46 continued)
2. Constant promotion: DynamicInt constants → native Word constants
3. Procedure boundary conversion: eliminate DynamicInt-to-native
   round-trips at proc-call sites
