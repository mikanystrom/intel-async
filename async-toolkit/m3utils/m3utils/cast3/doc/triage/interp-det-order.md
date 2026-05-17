# Interpreter Triage: Deterministic Ordering Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Deterministic Ordering

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| det-order-1 | 1 | 1 | PASS |
| det-order-2 | (not tested) | - | - |
| det-order-3 | 3 | (not tested) | - |
| det-order-4 | (not tested) | - | - |
| det-order-5 | (not tested) | - | - |
| do-multi-guard | (not tested) | - | - |

## Observations

- det-order-1 passes: single-guard deterministic selection works.
- det-order-3 fails on the compiled path (known issue from
  verify-types results). Expected behavior: the 3rd guard is
  the only true one. Interpreter likely works since it enforces
  mutual exclusion (only one true guard is fine).

## Note on Overlapping Guards

The interpreter enforces STRICT mutual exclusion for `[...]`.
Tests where exactly one guard is true will PASS. Tests where
multiple guards are simultaneously true will ERROR (see
interp-selection.md for details).
