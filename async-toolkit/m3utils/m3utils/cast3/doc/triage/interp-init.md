# Interpreter Triage: Variable Initialization Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Variable Initialization (14/14 PASS)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| init-assign-bool-false | 0 | 0 | PASS |
| init-assign-bool-true | 1 | 1 | PASS |
| init-assign-nat | 42 | 42 | PASS |
| init-decl-bool-true | 1 | 1 | PASS |
| init-decl-expr | 7 | 7 | PASS |
| init-default-bool | 0 | 0 | PASS |
| init-default-bits8 | 0 | 0 | PASS |
| init-default-nat8 | 0 | 0 | PASS |
| init-default-int | 0 | 0 | PASS |
| init-default-array | 0 | 0 | PASS |
| init-multi-var | 0, 0, 0 | 0, 0, 0 | PASS |
| init-reassign-bool | 1, 0 | 1, 0 | PASS |
| init-reassign-int | 10, 0 | 10, 0 | PASS |
| init-array-element | 5 | 5 | PASS |

## Observations

- Default initialization (zero/false) works for all scalar types.
- Declaration with initial value (var-decl-init) works.
- Array element assignment and default array init work.
- Multi-variable declarations work.
- Reassignment after initialization works.
- NOTE: Record variable initialization is BROKEN (see interp-records.md).
