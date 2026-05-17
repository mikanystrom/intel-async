# Interpreter Triage: Procedure Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Procedure Tests

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| covar-value-param | 42 | 42 | PASS |
| enum-proc-param | 1, 2, 0 | 1, 2, 0 | PASS |
| rec-proc-bool-field | (record) | ERROR (record) | MISMATCH |
| rec-proc-out-param | (record) | ERROR (record) | MISMATCH |
| rec-proc-return | (record) | ERROR (record) | MISMATCH |
| rec-proc-value-param | (record) | ERROR (record) | MISMATCH |
| rec-proc-var-param | (record) | ERROR (record) | MISMATCH |

## Analysis

Procedures WORK when parameters are scalars (nat, bits, enum, bool).
The covar-value-param test passes, confirming that:
- Procedure definition and lookup work
- Value parameter passing works
- Return value works
- Cross-type parameter assignment (nat[8] → bits[8]) works

All procedure tests involving records fail due to the known record
initialization limitation (not a procedure-specific issue).

## Observations

- Basic procedure call/return: WORKS
- Value parameters (scalar): WORKS
- Return values (scalar): WORKS
- Enum parameters: WORKS
- Record parameters: BLOCKED by record initialization bug
- VAR/OUT parameters with records: BLOCKED by same issue
