# Interpreter Triage: Arithmetic/Basic Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp` (uses mscheme directly)
Note: `cast3interp` binary does NOT exist — `cast3runtime` is not built.

## Invocation

The interpreter runs via `cast3c/cast3c-driver --interp`, which:
1. Parses with cast3fe
2. Loads elaborate/src/*.scm into mscheme
3. Calls `(interp-design *flat* '() 1000)`

## Results: Arithmetic (10/10 PASS)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| bits8-wrap | 0, 255 | 0, 255 | PASS |
| bits16-wrap | 0, 65535 | 0, 65535 | PASS |
| bits32-wrap | 0, 4294967295 | 0, 4294967295 | PASS |
| sbits8-wrap | -128, 127 | -128, 127 | PASS |
| abs-value | 100 | 100 | PASS |
| clamp-value | 200 | 200 | PASS |
| max-of-three | 9 | 9 | PASS |
| min-of-three | 3 | 3 | PASS |
| swap-values | 20, 10 | 20, 10 | PASS |
| sort-three | 10, 20, 30 | 10, 20, 30 | PASS |

## Observations

- All arithmetic operations work correctly including wrap-around
  semantics for bits/sbits types.
- Ring arithmetic (unsigned and signed overflow/underflow) is
  properly modeled.
- No discrepancies between interpreter and compiled path.
