# Interpreter Triage: Selection Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Deterministic Selection (7/10 PASS, 3 MISMATCH)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| sel-det-first | 10 | 10 | PASS |
| sel-det-second | 20 | 20 | PASS |
| sel-det-third | 3 | 3 | PASS |
| sel-det-last | 3 | 3 | PASS |
| sel-det-else | 99 | 99 | PASS |
| sel-det-nested | 12 | 12 | PASS |
| sel-det-all-true | 1 | ERROR | MISMATCH |
| sel-three-way | 0 | 0 | PASS |
| sel-cascade | 2 | ERROR | MISMATCH |
| sel-classify | 1 | ERROR | MISMATCH |

## Failure Analysis

Three tests fail with:
```
Deterministic selection error: N guards simultaneously true
(guards #X Y — must be mutually exclusive)
```

The interpreter enforces STRICT mutual exclusion for deterministic
selections (`[...]`). If multiple guards are simultaneously true,
it rejects the program rather than picking the first match.

The compiled path uses first-wins semantics: when overlapping guards
exist in a deterministic selection, it picks the first true guard.

**Root cause:** Semantic disagreement on deterministic selection with
overlapping guards. The interpreter follows the strict CSP semantics
(guards must be mutually exclusive), while the compiled path implements
a pragmatic first-wins rule.

**Impact:** Tests that intentionally use overlapping guards in `[...]`
will fail the interpreter. This is a design decision, not a bug —
the tests are using `[]` (deterministic) where the semantics may
require `:` (else-chain) or `[|]` (nondeterministic).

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

All nondeterministic selection tests pass correctly.
