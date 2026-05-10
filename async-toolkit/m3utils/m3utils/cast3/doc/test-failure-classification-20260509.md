# Test Failure Classification — May 9, 2026

**Commit:** `dac39a505` (cast3: execute module bodies via interpreter)
**Runner:** `verify-types.sh`
**Platform:** ARM64_DARWIN

## Summary

| Category | Count |
|----------|-------|
| PASS | 302 |
| FAIL (wrong output) | 24 |
| COMPILE-ERR (build failure) | 85+ |
| **TOTAL** | ~444 |

---

## 1. FAIL — Wrong Output (24 tests)

### Root Cause A: Set operations broken (12 tests)

Set bitmask encoding/decoding is systematically wrong. `set-literal`
evaluates to 0, all set operations produce wrong results.

| Test | Expected | Actual | Root Cause |
|------|----------|--------|------------|
| set-literal-e2e | 1 0 1 | 0 0 0 | Set literal bitmask evaluates to 0 |
| set-member-e2e | 1 0 | 0 0 | Membership test always false |
| set-union-e2e | 1 0 1 | 0 0 0 | Union produces empty set |
| set-intersect-e2e | 0 1 0 | 0 0 0 | Intersect produces empty set |
| set-diff-e2e | 1 0 1 | 0 0 0 | Diff produces empty set |
| set-equality-e2e | 1 0 | 1 1 | Inequality always true |
| set-subset-e2e | 1 0 | 1 1 | Subset always true |
| set-rt-chain | 3 | 21 | Runtime set chain wrong (21 = 3 values ORed wrong) |
| set-rt-intersect | 2 | 18 | Runtime intersect wrong |
| enum-set-ops | 1 1 1 0 0 | 1 0 0 1 0 | Mixed: some ops work, others broken |

**Location:** `cast3c-lower.scm` set-literal/set-member lowering.
The lowering pass converts set operations to bitwise ops, but the
bitmask values are wrong — likely enum ordinal→encoding mapping issue.

### Root Cause B: Represents/encoding lookup wrong (4 tests)

The `rep`/`abstract`/`decode` functions use wrong lookup logic for
non-ordinal encodings.

| Test | Expected | Actual | Root Cause |
|------|----------|--------|------------|
| repr-onehot-e2e | 2 2 | 1 2 | rep() returns ordinal instead of one-hot for 2nd value |
| repr-decode-valid | 0 1 2 | 0 0 0 | decode() always returns 0 |
| enum-repr-custom | 2 3 | 2 7 | Custom encoding: 2nd value wrong (7 vs 3) |
| rec-represents-field | 1 99 | 5 99 | Record with represents field: encoded value wrong |

**Location:** `cast3c-lower.scm` rep/abstract/decode handlers.
rep() confuses ordinal with encoded value; decode() returns
encoded value instead of ordinal.

### Root Cause C: Boolean codegen (1 test)

| Test | Expected | Actual | Root Cause |
|------|----------|--------|------------|
| bool-basic | 1 0 1 | 1 1 1 | `false` prints as 1 instead of 0 |

**Location:** `codegen-m3.scm` boolean value emission. The b2i()
lowering or boolean literal codegen maps `false` to 1.

### Root Cause D: Scope/shadow width issues (4 tests)

| Test | Expected | Actual | Root Cause |
|------|----------|--------|------------|
| scope-reinit-loop | 0 10 0 11 0 | 0 10 10 11 11 | Loop var not reinitialized per iteration |
| scope-shadow-kind | 200 50 | 72 50 | Shadow with different width truncates (72 = 200 & 0xFF) |
| scope-shadow-type | 4294967295 0 | 255 0 | bits[32] shadow shows bits[8] range |
| scope-local-type | 1001 | (empty) | Local type alias produces no output |

**Location:** `cast3c-lower.scm` alpha-rename or `codegen-m3.scm`
variable width propagation. Shadowed variables keep the width of
the outer variable instead of the inner declaration.

### Root Cause E: While-loop guard evaluation (2 tests)

| Test | Expected | Actual | Root Cause |
|------|----------|--------|------------|
| while-modify-guard | 1 | 0 | Guard var modified inside loop not reflected in guard check |
| while-two-cond | 10 55 | 11 55 | Off-by-one: loop exits one iteration late |

**Location:** `do.scm` or `codegen-m3.scm` WHILE code generation.
Guard variables are evaluated BEFORE the loop body update reaches them.

### Root Cause F: Inner module scoping (2 tests)

| Test | Expected | Actual | Root Cause |
|------|----------|--------|------------|
| inner-const | 42 | (empty) | Inner constant not visible |
| inner-type-alias | 1234 | (empty) | Inner type alias not visible |

**Location:** Elaborator module scoping — inner module declarations
not propagated to the process scope.

### Root Cause G: Covariance segfault (1 test)

| Test | Expected | Actual | Root Cause |
|------|----------|--------|------------|
| covar-value-param | 42 | segfault | NIL dereference in CspIntrinsics.m3 print |

**Location:** `codegen-m3.scm` or runtime — procedure call with
covariant value parameter produces NIL argument.

---

## 2. COMPILE-ERR — Build Failures (85+ tests)

### Error Group 1: Parse-failed (36 tests)

**Error:** `Semantic error: parse failed for imported file '...cast3'`

Tests: proc-sel, proc-while, proc-call-in-sel, proc-call-in-while,
nondet-proc-call, repl-det-proc, repl-nondet-proc, scope-shadow-deep,
scope-shadow-same-type, scope-parallel-same, while-shift,
while-popcount, while-reverse-bits, while-running-max, sel-bool-and,
sel-bool-or, sel-bitwise-mask, + more.

**Root cause:** The elaborator's `parse-cast3-file` function uses
`system()` to invoke `cast3fe` but the binary is not found at the
expected path during the cm3 build. The test topology files import
the process module, triggering the parse-failed error.

**Fix:** Ensure parser binary is on PATH during test builds, or
fix the elaborator's parser path resolution.

### Error Group 2: Unbound `defined?` (15 tests)

**Error:** `Unbound variable in lookup: defined?`

Tests: rec-nest-2, rec-proc-return, rec-with-array-of-rec,
rec-array-nested, rec-proc-bool-field, rec-proc-value-param,
rec-proc-var-param, rec-proc-out-param, rec-task-var-param,
scope-forward-type, + more.

**Root cause:** `codegen-m3.scm` or `cast3-to-csp.scm` uses
`(defined? 'var)` which is not a standard mscheme function. This
was introduced in the forward-declaration code for type generation.

**Fix:** Remove `defined?` calls — use unconditional `define`
with safe defaults that get overridden at runtime.

### Error Group 3: `get-stmt-kw` not a statement (20+ tests)

**Error:** `get-stmt-kw : not a statement : i` or `...#f`

Tests: repl-loop-det-n1-simple, repl-loop-det-n5-*, repl-loop-det-n16-*,
repl-loop-ndet-n*, inner-proc, + more.

**Root cause:** Replicated loop guard nodes (`repl-det-guard`,
`repl-nondet-guard`) or loop variable symbols survive into the
cspc pipeline without being lowered to standard statements.
The `do` handler passes through guard pairs that cspc doesn't
recognize.

**Fix:** The lowering pass must fully expand replicated guards
BEFORE they reach the `do` handler, and ensure all guard pairs
are valid `(condition body)` pairs.

### Error Group 4: `car of non-pair` (5 tests)

**Error:** `Attempt to car of a non-Pair:()`

Tests: enum-array-index, rec-nest-3, rec-nest-bool-deep,
rec-nest-unbounded, rec-set-field.

**Root cause:** Nested record field access or enum array index
produces empty nodes that the pipeline tries to destructure.

### Error Group 5: Boolean in integer context (3 tests)

**Error:** `bitwise op: not an exact integer: (#t)`

Tests: sel-bool-and, sel-bool-or, sel-bitwise-mask.

**Root cause:** Boolean values reach bitwise operations without
b2i conversion. The codegen or lowering doesn't insert b2i
for booleans used in integer contexts.

### Error Group 6: Undeclared port (3 tests)

**Error:** `undeclared channel or port 'R' in send`

Tests: set-rt-equality, set-rt-inequality, set-proc-param.

**Root cause:** Port name resolution fails — likely symbol/string
name mismatch in the elaborator's env lookup.

### Error Group 7: String to integer conversion (2 tests)

**Error:** `can't convert "flags" to integer`

Tests: rec-set-field, set-in-record.

**Root cause:** Record field name (string) leaks into integer
context during type width computation for set-of-enum fields.

### Error Group 8: Abort not implemented (1 test)

**Error:** Build failure (abort-basic)

Tests: abort-basic.

**Root cause:** The `abort` statement is not implemented in the
compilation pipeline.

---

## 3. Root Causes Ranked by Test Count

| Rank | Root Cause | FAIL | COMPILE-ERR | Total |
|------|-----------|------|-------------|-------|
| 1 | Parse-failed (import resolution) | 0 | 36 | 36 |
| 2 | Replicated guard/loop lowering | 0 | 20+ | 20+ |
| 3 | Unbound `defined?` | 0 | 15 | 15 |
| 4 | Set operations broken | 10 | 5 | 15 |
| 5 | Represents encoding lookup | 4 | 0 | 4 |
| 6 | Scope/shadow width | 4 | 4 | 8 |
| 7 | Car-of-non-pair (nested records) | 0 | 5 | 5 |
| 8 | Boolean in integer context | 0 | 3 | 3 |
| 9 | While-loop guard evaluation | 2 | 0 | 2 |
| 10 | Undeclared port (name mismatch) | 0 | 3 | 3 |
| 11 | Boolean codegen | 1 | 0 | 1 |
| 12 | Inner module scoping | 2 | 0 | 2 |
| 13 | Covariance segfault | 1 | 0 | 1 |
| 14 | String-to-integer confusion | 0 | 2 | 2 |
| 15 | Abort not implemented | 0 | 1 | 1 |

---

## 4. Top 5 Fixes by Impact

### Fix 1: Parser path in test builds (36 tests)
Ensure `cast3fe` is on PATH when `cm3 -override` runs for test
packages. The `_cast3_exec` function in `cast3.tmpl` needs the
parser in the search path.

### Fix 2: Remove `defined?` calls (15 tests)
Replace `(defined? 'var)` with unconditional `define` throughout
`codegen-m3.scm` and `cast3-to-csp.scm`. Already fixed on some
branches.

### Fix 3: Fix replicated guard lowering in do loops (20+ tests)
The lowering pass must expand all `repl-det-guard`/`repl-nondet-guard`
nodes BEFORE they reach the `do` handler. The `do` handler must
receive only standard `(condition body)` guard pairs.

### Fix 4: Fix set bitmask encoding (15 tests)
The lowering pass's set-literal handler produces wrong bitmask
values. The enum ordinal→position mapping for `set of enum` needs
to use the correct ordinal values (not encoded values).

### Fix 5: Fix rep/abstract/decode logic (4 tests)
`rep(ordinal, T)` should index into table by position.
`abstract(encoded, T)` should scan for matching encoding and return
position. `decode(bits, T)` same as abstract. Already fixed in
interp.scm (commit 33c29c0c2), needs same fix in lowering pass.
