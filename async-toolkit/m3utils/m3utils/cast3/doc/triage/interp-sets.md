# Interpreter Triage: Set Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Set Tests (0/7 tested PASS)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| set-rt-member-true | 1 | ERROR | MISMATCH |
| set-rt-member-false | 1 | ERROR | MISMATCH |
| set-rt-member-in-guard | (varies) | ERROR | MISMATCH |
| set-rt-chain | (varies) | ERROR | MISMATCH |
| set-rt-diff | 5 | ERROR | MISMATCH |
| set-rt-intersect | (varies) | ERROR | MISMATCH |
| set-rt-union | 5 | ERROR | MISMATCH |

Note: set-literal-e2e, set-member-e2e, etc. not found as test dirs.

## Failure Analysis

All set tests fail with:
```
Undefined variable: color.red
```

**Root cause:** The interpreter does not resolve qualified enum
constants used in set literal expressions. When a set is written
as `{color.red, color.blue}`, the elaborator flattens this to
use qualified names like `color.red`. The interpreter's `eval-expr`
does not handle qualified identifiers — it tries to look up
`color.red` as a single symbol and fails.

**Fix needed:** The interpreter must handle qualified name lookup
(module.member) in expression evaluation, splitting on the dot
and resolving through the import/scope chain.
