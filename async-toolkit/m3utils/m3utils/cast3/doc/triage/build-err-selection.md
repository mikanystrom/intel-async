# Triage: Selection Build Errors

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| sel-bool-and | FAIL | Bitwise op on boolean |
| sel-bool-or | FAIL | Bitwise op on boolean |
| sel-det-chain | PASS | — |
| sel-match-1 | PASS | — |

2 of 4 tests pass.

## Root Cause

### Bitwise operators applied to boolean operands (2 tests)

Tests: sel-bool-and, sel-bool-or

**sel-bool-and error:**
```
ERROR: cast3c -c: bitwise op: not an exact integer: (#t)
```

**sel-bool-or error:**
```
ERROR: cast3c -c: bitwise op: not an exact integer: (#f)
```

The guards use `&` and `|` with comparison subexpressions:
- `(a > 3) & (b > 2)` — boolean AND
- `(a > 3) | (b > 3)` — boolean OR

The constant-folding pass evaluates `(a > 3)` to a Scheme boolean
(`#t`/`#f`), then applies `bitwise-and`/`bitwise-ior` which require
exact integers. The compiler conflates bitwise and logical operators
when operands are boolean-typed.

Fix: either:
1. Treat `&`/`|` as logical when operands are booleans, or
2. Represent booleans as 0/1 integers in the compiler IR, or
3. Add separate logical-and/or paths for guard expressions

## Tests that Pass

- **sel-det-chain**: Sequential deterministic selections with else clause
- **sel-match-1**: Multi-arm value-matching selection (5 arms)
