# Interpreter Triage: While-Loop Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: While Loops (10/10 PASS)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| while-basic | 0 | 0 | PASS |
| while-count-up | 0,1,2,3,4 | 0,1,2,3,4 | PASS |
| while-count-down | 5,4,3,2,1 | 5,4,3,2,1 | PASS |
| while-factorial | 720 | 720 | PASS |
| while-fibonacci | 55 | 55 | PASS |
| while-gcd | 6 | 6 | PASS |
| while-collatz | 111 | 111 | PASS |
| while-power2 | 256 | 256 | PASS |
| while-multiply | 42 | 42 | PASS |
| while-divide | 10 | 10 | PASS |

## Observations

- All while-loop tests pass with correct output.
- Guard evaluation and loop exit semantics match compiled path.
- No issues with nested arithmetic in loop bodies.
- No step-limit issues (default 1000 steps sufficient for all).
