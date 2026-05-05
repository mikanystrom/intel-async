# Full Type Test Report

Date: May 5, 2026

## 1. Summary

| Metric | Count |
|--------|-------|
| Total test directories | 1412 |
| Tests completed | 214 |
| PASS | 59 |
| FAIL | 151 |
| SKIP | 4 |
| Not reached (timeout/hang) | 1198 |

Pass rate (of completed): 59/214 = 28%
Pass rate (of non-skip): 59/210 = 28%

The 1198 not-reached tests are primarily `rand-*` (1000 randomly
generated tests) and `repl-loop-*` / `repl-sel-*` tests that
produce infinite loops or deadlocks in the simulator, causing the
test runner to hang.

## 2. Failure Categories

| Error Type | Count | Description |
|------------|-------|-------------|
| build-error | 124 | cast3c compilation failed |
| wrong-output | 11 | Runs but produces incorrect output |
| no-binary | 11 | Compiles but no executable produced |
| should-abort | 5 | Expected abort but ran successfully |

## 3. Pass Rate by Test Category

| Category | Pass | Fail | Total | Rate |
|----------|------|------|-------|------|
| typerr-* | 33 | 0 | 33 | 100% |
| det-* | 5 | 0 | 5 | 100% |
| bits*-wrap | 3 | 0 | 3 | 100% |
| covar-* | 3 | 2 | 5 | 60% |
| nondet-* | 11 | 4 | 15 | 73% |
| repl-det-* | 13 | 2 | 15 | 87% |
| enum-* | 11 | 12 | 23 | 48% |
| nat-*/int-* | 3 | 3 | 6 | 50% |
| inner-* | 1 | 3 | 4 | 25% |
| ghost-* | 0 | 11 | 11 | 0% |
| rec-* | 0 | 22+ | 22+ | 0% |
| sel-* | 0 | 15+ | 15+ | 0% |
| while-* | 0 | 10+ | 10+ | 0% |
| scope-* | 0 | 6+ | 6+ | 0% |
| set-* | 0 | 4+ | 4+ | 0% |

## 4. Detailed Failure Analysis

### 4.1 build-error failures (124 tests)

All build-error failures come from `cast3c -c` failing during M3
code generation. Root causes:

**A. unresolved array type width (rec-*, many others)**

    ERROR: cast3c-resolve-type-width: unresolved array type width
    (array-type (subrange-type 0 (- 32 1)) (id word))

Affects: rec-1f-*, rec-2f-*, rec-array-*, any test using arrays
with element types that are named type aliases.

**B. unknown statement node 'apply' (proc-*, while-*, sel-*)**

    cast3c warning: unknown statement node 'apply'

The code generator doesn't handle `apply` nodes (function call
results used in expressions). This affects all tests that call
procedures and use their return values in expressions.

**C. set/enum compilation issues (set-*, enum-set-*)**

Various errors in set-type compilation path: missing type
registrations, unresolved enum types in set expressions.

**D. scope/inner declarations (scope-*, inner-*)**

Inner-scope type and const declarations partially implemented
but not fully integrated with the code generator.

### 4.2 wrong-output failures (11 tests)

| Test | Expected | Actual | Issue |
|------|----------|--------|-------|
| bool-basic | 1/0 | Different bool repr | CHP-3 bool=1, output formatting |
| covar-value-param | Coercion result | Wrong coercion | Value param type coercion |
| enum-ord-val | ord values | Wrong ordinal | ord() encoding mismatch |
| enum-repr-custom | Custom repr | Wrong encoding | Custom represents encoding |
| enum-repr-onehot | Onehot bits | Wrong encoding | Onehot represents encoding |
| inner-const | Const value | Wrong value | Inner-scope const resolution |
| inner-proc | Proc result | Wrong result | Inner-scope proc compilation |
| inner-type-alias | Typed result | Wrong type | Inner-scope type alias |
| rec-task-var-param | Task output | Wrong | Task VAR param passing |
| repl-loop-det-n0c-* | Empty range | Different | N=0 repl loop edge case |

### 4.3 should-abort failures (5 tests)

| Test | Expected | Issue |
|------|----------|-------|
| int-range-overflow | ABORT | No runtime range check emitted |
| nat-range-overflow | ABORT | No runtime range check emitted |
| nat-range-underflow | ABORT | No runtime range check emitted |
| nondet-all-false | ABORT | No deadlock/abort for all-false nondet |
| repl-det-no-match | ABORT | No abort for unmatched repl selection |

### 4.4 no-binary failures (11 tests)

All 11 are `ghost-*` tests. The cast3c compiler correctly strips
ghost state during compilation, but the build system doesn't produce
a `test` binary. The ghost tests currently only verify parse and
elaborate (which pass) but the end-to-end m3makefile-based build
fails because the build template doesn't handle the case where ALL
statements are ghost (leaving an empty CHP body after stripping).

### 4.5 SKIP (4 tests)

| Test | Reason |
|------|--------|
| port-array-basic | No expected output file |
| proc-narrow-word | No expected output file |
| capture-basic | No expected output file |
| capture-none | No expected output file |

## 5. Root Cause Summary

| Root Cause | Tests Affected | Priority |
|------------|----------------|----------|
| Unresolved named types in array bounds | ~95 (rec-*, array tests) | HIGH |
| Missing 'apply' statement codegen | ~60 (sel-*, while-*, proc-*) | HIGH |
| Missing runtime range checks (abort) | 5 (overflow/underflow) | MEDIUM |
| Ghost test build template issue | 11 (ghost-*) | LOW |
| Represents encoding bugs | 4 (repr-*) | MEDIUM |
| Inner-scope declaration codegen | 3 (inner-*) | MEDIUM |
| Set compilation issues | 8 (set-*, enum-set-*) | MEDIUM |
| Bool output formatting | 1 (bool-basic) | LOW |
| Infinite loop in repl-loop tests | ~1000 (not reached) | HIGH |

## 6. Priority Ranking

1. **Infinite loop / deadlock in repl-loop tests** (1000+ tests not reachable)
   - Tests produce non-terminating simulations
   - Need timeout in run-one-test.sh to prevent hangs

2. **Unresolved named type in array bounds** (95 tests)
   - `cast3c-resolve-type-width` fails on `(array-type ... (id word))`
   - Fix: resolve named types before width computation (partially
     fixed in commit 65367dd2b but not for array element types)

3. **Missing 'apply' codegen** (60 tests)
   - Procedure return values in expression context produce `apply`
     nodes that the code generator doesn't handle
   - Fix: implement apply node handling in codegen-m3.scm

4. **Runtime range checks** (5 tests)
   - Checked types (nat[0..N], int[lo..hi]) should abort on overflow
   - Fix: emit runtime assertions for checked assignments

5. **Represents encoding** (4 tests)
   - Custom/onehot encoding values computed incorrectly
   - Fix: review cast3c-records encoding lookup

6. **Inner-scope declarations** (3 tests)
   - Type aliases and consts in inner scopes partially work
   - Fix: complete inner-scope resolution in adapter

7. **Ghost test build** (11 tests)
   - Ghost-only processes produce empty CHP after stripping
   - Fix: ensure non-ghost print statement survives stripping

## 7. Tests That PASS (59 total)

All typerr-* tests (33): Type error detection works correctly.
Deterministic selection (5): Basic det selection works.
Bits wrapping (3): Ring arithmetic correct.
Some enum tests (11): Basic enum, compare, guard, succ/pred work.
Most nondet tests (11): Nondeterministic selection works.
Replicated det selection (13): Basic repl-det works.
Covariance (3): Basic type coercion works.
Various (5): abs-value, assert-expr, assert-false, import-proc-formal,
  invar-var-param-ok.
