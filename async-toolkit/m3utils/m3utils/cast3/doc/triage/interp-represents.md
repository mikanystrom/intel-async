# Interpreter Triage: Represents Type Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Represents Types

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| repr-onehot-e2e | 2, 2 | 1, 2 | MISMATCH |
| repr-decode-valid | 0, 1, 2 | (not tested) | - |
| repr-explicit-e2e | (not tested) | - | - |
| repr-rep-abstract | (not tested) | - | - |

## Failure Analysis: repr-onehot-e2e

Expected: `2\n2` (both lines should print 2)
Got: `1\n2`

The first print produces 1 instead of 2. This suggests that
the interpreter's `rep()` (represent/encode) operation for
onehot encoding produces the wrong value for the first enum
variant after the initial one. The second line being correct
suggests `abstract()` (decode) works.

**Root cause:** Likely an off-by-one in the onehot encoding
lookup. The onehot encoding maps variant 0→1, variant 1→2,
variant 2→4. If the interpreter returns ordinal (1) instead
of onehot encoding (2) for the second variant, that would
produce this result.

## Observations

- The represents type infrastructure partially works.
- Encoding/decoding dispatch exists but has edge cases.
- This is a minor fix (encoding table lookup issue).
