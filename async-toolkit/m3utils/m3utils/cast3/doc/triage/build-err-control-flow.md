# Triage: Control Flow Build Errors

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| while-euclid-div | PASS | — |
| while-even-only | PASS | — |
| while-immediate-exit | PASS | — |
| while-nested | PASS | — |
| while-running-max | FAIL | close-integer-ranges! crash |
| while-sequence | PASS | — |
| skip-in-while | PASS | — |
| simple-if-true | PASS | — |
| simple-if-false | PASS | — |
| do-multi-exit-one | PASS | — |

9 of 10 tests pass. Only 1 failure.

## Root Cause

### close-integer-ranges! crash on modulo operator (1 test)

Test: while-running-max

```
ERROR: cast3c -c: Attempt to cdr of a non-Pair:()
(called from) eval (<close-integer-ranges!>)
```

The test uses the `%` (truncated modulo) operator:
`v := (i * 7 + 3) % 20`

The `close-integer-ranges!` pass (compile phase 6) attempts to `cdr`
an empty list. The modulo operator's expression produces an intermediate
form that the range-closure pass cannot destructure.

Fix: `close-integer-ranges!` needs to handle the `%` operator
(either compute the resulting range or leave it unresolved).

## Tests that Pass

- **while-euclid-div**: Euclidean division via repeated subtraction
- **while-even-only**: While-loop with `#[...]` conditional-skip filter
- **while-immediate-exit**: Guard false on first eval (zero iterations)
- **while-nested**: Nested while-loops (triangular sum)
- **while-sequence**: Two sequential while-loops sharing variables
- **skip-in-while**: `skip` statement inside while-loop body
- **simple-if-true**: Conditional-skip `#[true -> ...]`
- **simple-if-false**: Conditional-skip `#[false -> ...]` (body skipped)
- **do-multi-exit-one**: Multi-guard do-loop exits when all false
