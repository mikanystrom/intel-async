# Interpreter Triage: Nondeterministic Selection Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Nondeterministic Selection (10/10 PASS)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| nondet-one-true | 2 | 2 | PASS |
| nondet-first-only | 10 | 10 | PASS |
| nondet-last-only | 30 | 30 | PASS |
| nondet-three-way | 2 | 2 | PASS |
| nondet-else-taken | 99 | 99 | PASS |
| nondet-same-output | 42 | 42 | PASS |
| nondet-with-var | 1 | 1 | PASS |
| nondet-sequence | 111 | 111 | PASS |
| nondet-single-guard | 42 | 42 | PASS |
| nondet-arith-guard | 2 | 2 | PASS |

## Observations

- All nondeterministic selection tests pass.
- The interpreter correctly picks one of the true guards
  (implementation uses first-true, which is valid for
  nondeterministic selection since any true guard is correct).
- Nondeterministic selection does NOT enforce mutual exclusion
  (multiple true guards are expected and legal).
- No issues with arithmetic guard expressions.
