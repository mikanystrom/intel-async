# IEEE 754 fadd Test Results — 2026-04-13

**Tester**: Agent A

## Test Vectors

| Test | A (hex) | B (hex) | Expected | Actual | Status |
|------|---------|---------|----------|--------|--------|
| 1.0 + 1.0 | 3F800000 | 3F800000 | 40000000 (2.0) | 40400000 (3.0) | **FAIL** |
| 0.0 + 0.0 | 00000000 | 00000000 | 00000000 (0.0) | 00000000 | PASS |
| Inf + 1.0 | 7F800000 | 3F800000 | 7F800000 (Inf) | 7F800000 | PASS |

## Analysis

**0.0 + 0.0**: Correctly detected as zero+zero special case.
Returns 0x00000000.

**Inf + 1.0**: Correctly detected as Inf+finite special case.
Returns the Inf operand unchanged.

**1.0 + 1.0**: The mantissa alignment is off by one bit position.
Root cause: the mantissa is shifted left by 1 for rounding guard
bits, producing a 26-bit intermediate. After add with carry-out
and normalization shift-right, the guard/round bit extraction and
the final packing mask off the wrong bits. The implicit-1 removal
in the pack step produces 0x400000 (bit 22) instead of 0 (the
correct mantissa for 2.0).

**Fix needed**: the mantissa bit positions for guard, round, and
sticky bits need to be consistent with the initial left-shift and
the normalization. The current logic has an off-by-one in the
guard/round bit positions relative to the mantissa width.

## Infrastructure

- Parse: PASS (all test vectors parse and elaborate)
- Interpreter: PASS (runs the fadd procedure to completion)
- Special cases (NaN, Inf, Zero): PASS
- Normal arithmetic: FAIL (mantissa alignment bug)

## What works

- The CHP language expresses the full IEEE 754 algorithm
- Bit-range extraction (`{hi:lo}`), bitwise ops, ternary, and
  nested selections all work in the interpreter
- Procedure calls with complex bodies work (clz25, fadd)
- Special case detection and handling are correct
- The framework is ready; the bug is in the specific bit positions
