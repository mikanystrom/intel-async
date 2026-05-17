# Interpreter Triage: Replication Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Replication (10/10 PASS)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| repl-det-basic | 3 | 3 | PASS |
| repl-det-n1 | 0 | 0 | PASS |
| repl-det-n8 | 70 | 70 | PASS |
| repl-det-compute | 16 | 16 | PASS |
| repl-det-dispatch | 40 | 40 | PASS |
| repl-det-sequence | 6, 20 | 6, 20 | PASS |
| repl-nondet-basic | 2 | 2 | PASS |
| repl-nondet-n1 | 99 | 99 | PASS |
| repl-nondet-const | 104 | 104 | PASS |
| repl-loop-det-n1-simple | 0 | 0 | PASS |

## Observations

- Both deterministic and nondeterministic replication work.
- Nested selections inside replications work correctly.
- Replication with arithmetic guards (dispatch, compute) works.
- Sequence of replicated statements works.
- No step-limit issues.
