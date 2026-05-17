# Interpreter Triage: Covariance Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Covariance

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| covar-value-param | 42 | 42 | PASS |
| covar-array-nat-bits | (not tested) | - | - |
| covar-bits-from-nat | (not tested) | - | - |
| covar-nat-from-bits | (not tested) | - | - |
| covar-record-mixed | (record) | ERROR (record) | MISMATCH |

## Observations

- covar-value-param PASSES: nat[8] → bits[8] value param works.
  This confirms structural assignability works in the interpreter
  for scalar types (same as compiled path).
- covar-record-mixed fails due to record initialization bug
  (not a covariance issue).
- The interpreter does not need explicit coercion for compatible
  integer types — values are represented as plain Scheme numbers
  with range checking handled by the type system.
