# Type System Test Baseline

Date: May 5, 2026
Branch: csp-decomposition (commit 80f6ba377)

## Summary

| Metric | Count |
|--------|-------|
| Total test directories | 1434 |
| Tests with src/ + expected | 432 |
| Tests completed | 422 |
| PASS | 150 |
| FAIL | 267 |
| SKIP | 5 |
| Timed out | 10 |

**Pass rate: 150/422 = 36%**

## Failure Breakdown

| Type | Count |
|------|-------|
| build-error | 231 |
| wrong-output | 20 |
| no-binary | 11 |
| should-abort | 5 |

## Top 5 Compile-Error Patterns

1. **"visit-expr : unknown keyword guard"** (~80 tests)
   - Affects: while-*, sel-in-while, do-*, if-in-while, proc-while, etc.
   - Cause: While-loop guards produce `(guard ...)` nodes that
     cspc's visit-expr doesn't handle in CHP-3 mode.

2. **"member-access : not an accesser"** (~60 tests)
   - Affects: rec-*, enum-in-record, covar-record-*, etc.
   - Cause: Record field access (r.F) produces member-access nodes
     that the code generator rejects.

3. **"Semantic error: type 'set of ...' may only be used in ghost"** (~8 tests)
   - Affects: enum-set-*, set-* (non-e2e)
   - Cause: The elaborator restricts set types to ghost vars, but
     these tests use sets as regular (non-ghost) variables per the
     CHP-3 spec where sets are hardware-synthesizable bitmasks.

4. **"visit-expr : unknown keyword apply"** (~15 tests)
   - Affects: proc-call-in-sel, proc-call-in-while, nondet-proc-call
   - Cause: Function calls in expression context produce `apply`
     nodes the visitor doesn't handle.

5. **"unknown keyword string-conv / string-lit"** (~5 tests)
   - Affects: scope-*, inner-* (some)
   - Cause: String operations in scope/inner tests not supported.

## Wrong-Output Failures (20 tests)

| Test | Issue |
|------|-------|
| bool-basic | Bool representation mismatch |
| covar-value-param | Value parameter coercion wrong |
| enum-ord-val | ord() encoding mismatch |
| enum-repr-custom | Custom represents encoding |
| enum-repr-onehot | Onehot encoding |
| inner-const | Inner-scope const not resolved |
| inner-proc | Inner-scope proc wrong result |
| inner-type-alias | Inner-scope type alias |
| rec-task-var-param | Task VAR parameter passing |
| repl-loop-det-n0c-simple | N=0 repl loop edge case |
| repl-loop-ndet-n0c-nested | N=0 repl loop edge case |
| repl-loop-ndet-n0c-simple | N=0 repl loop edge case |
| scope-local-type | Local type declaration |
| scope-shadow-type | Type shadowing |
| set-diff-e2e | Set difference wrong |
| set-equality-e2e | Set equality wrong |
| set-intersect-e2e | Set intersection wrong |
| set-literal-e2e | Set literal wrong |
| set-member-e2e | Set membership wrong |
| set-subset-e2e | Set subset wrong |

## Should-Abort Failures (5 tests)

| Test | Expected | Issue |
|------|----------|-------|
| int-range-overflow | ABORT on overflow | No runtime check |
| nat-range-overflow | ABORT on overflow | No runtime check |
| nat-range-underflow | ABORT on underflow | No runtime check |
| nondet-all-false | ABORT (deadlock) | No deadlock detection |
| repl-det-no-match | ABORT (no match) | No abort emitted |

## No-Binary Failures (11 tests)

All ghost-* tests: ghost state stripped leaves empty CHP body.

## Passing Tests (150 total)

### By category:
- typerr-* (type error detection): 33 pass / 33 total = 100%
- sel-* (deterministic selection): 23 pass
- repl-* (replicated selection): 24 pass
- nondet-* (nondeterministic): 11 pass
- enum-* (enumerations): 10 pass
- det-order-* (deterministic ordering): 4 pass
- scope-* (scoping): 6 pass
- covar-* (covariance): 3 pass
- repr-* (represents): 4 pass
- bits/sbits wrap: 3 pass
- seq-* (sequential): 2 pass
- set-empty: 1 pass
- simple-if-*: 2 pass
- skip-*: 1 pass
- Various: swap, sort, clamp, min/max, nest, nat, int, import, etc.

### Full PASS list:
assert-false, bits16-wrap, bits32-wrap, clamp-value,
covar-array-nat-bits, covar-bits-from-nat, covar-nat-from-bits,
det-order-1, det-order-2, det-order-3, det-order-5,
empty-sel-arm, enum-basic, enum-compare, enum-comparison,
enum-guard, enum-number-e2e, enum-pred-underflow,
enum-proc-param, enum-proc-var-param, enum-succ-overflow,
enum-succ-pred-e2e, enum-wide, import-proc-formal,
inner-type-in-var, int-range-ok, invar-var-param-ok,
max-of-three, min-of-three, nat-range-ok, nat-unbounded,
nest-3-deep, nondet-arith-guard, nondet-det-in-nondet,
nondet-else-taken, nondet-first-only, nondet-last-only,
nondet-one-true, nondet-sequence, nondet-single-guard,
nondet-three-way, nondet-with-var, repl-det-all-true,
repl-det-arith-guard, repl-det-basic, repl-det-const-bound,
repl-det-dispatch, repl-det-empty-range, repl-det-first-wins,
repl-det-in-sel, repl-det-n1, repl-det-n8, repl-det-sequence,
repl-nondet-basic, repl-nondet-const, repl-nondet-n1,
repl-nondet-same-out, repl-sel-det-n0c-nested,
repl-sel-det-n0c-simple, repl-sel-det-n1-nested,
repl-sel-det-n1-simple, repl-sel-det-n16-nested,
repl-sel-det-n16-simple, repl-sel-det-n5-nested,
repl-sel-det-n5-simple, repl-sel-ndet-n0c-nested,
repl-sel-ndet-n0c-simple, repl-sel-ndet-n1-nested,
repl-sel-ndet-n1-simple, repl-sel-ndet-n16-nested,
repl-sel-ndet-n16-simple, repl-sel-ndet-n5-nested,
repl-sel-ndet-n5-simple, repr-decode-e2e, repr-explicit-e2e,
repr-onehot-e2e, sbits8-wrap, scope-alias-basic,
scope-alias-chain, scope-alias-multi, scope-alias-proc,
scope-block-type, scope-shadow-kind, sel-all-same,
sel-arith-guard, sel-bool-or, sel-classify, sel-compute-1,
sel-compute-2, sel-det-all-true, sel-det-chain, sel-det-else,
sel-det-first, sel-det-nested, sel-det-second, sel-det-third,
sel-in-sel, sel-match-0, sel-match-1, sel-match-2, sel-match-3,
sel-match-4, sel-sequence, sel-subtract-guard, sel-three-way,
sel-var-eq-1, sel-var-eq-2, sel-var-eq-3, sel-var-range,
seq-assign-print, seq-print, set-empty, simple-if-no-match,
simple-if-true, skip-basic, sort-three, swap-values,
timing-harness, typerr-array-elem-type, typerr-array-enum-int,
typerr-array-size, typerr-bare-enum, typerr-bitrange-bool,
typerr-bitrange-enum, typerr-bitrange-record, typerr-bool-arith,
typerr-bool-from-int, typerr-enum-arith,
typerr-enum-array-index, typerr-enum-cmp-cross,
typerr-enum-cmp-int, typerr-enum-cross, typerr-enum-from-int,
typerr-enum-from-repr, typerr-int-cmp-bool,
typerr-int-from-bool, typerr-int-from-enum,
typerr-int-from-repr, typerr-proc-enum-field,
typerr-rec-enum-arith, typerr-rec-enum-field-int,
typerr-record-field-count, typerr-record-field-type,
typerr-repr-cross, typerr-repr-from-enum, typerr-repr-from-int,
typerr-set-cross, typerr-set-from-int, typerr-set-member-type,
typerr-var-array-enum, typerr-var-param-mismatch
