# Type Test Results — May 9, 2026

**Commit:** `da66b32cf` (cast3: codegen succ/pred/ord/val handle booleans #80)
**Runner:** `verify-types.sh` with `JOBS=4`
**Platform:** ARM64_DARWIN

## Summary

| Category | Count |
|----------|-------|
| PASS | 315 |
| FAIL (wrong output) | 31 |
| COMPILE-ERR (build failure) | 98 |
| SKIP | 0 |
| **TOTAL** | **444** |

**Pass rate:** 71.0% (315/444)
**Working tests:** 315 + 31 = 346 (78.0% compile and run)

---

## FAIL — Wrong Output (31 tests)

### Boolean logic (1)

| Test | Expected | Actual | Diagnosis |
|------|----------|--------|-----------|
| bool-basic | `1 0 1` | `1 1 1` | `false` not printing as 0; likely b2i or boolean codegen issue |

### Set operations (9)

| Test | Expected | Actual | Diagnosis |
|------|----------|--------|-----------|
| set-union-e2e | `1 0 1` | `0 0 0` | Set union produces empty set; lowering of `+` for sets broken |
| set-intersect-e2e | `0 1 0` | `0 0 0` | Set intersect produces empty set |
| set-diff-e2e | `1 0 1` | `0 0 0` | Set diff produces empty set |
| set-member-e2e | `1 0` | `0 0` | Set member test always false |
| set-literal-e2e | `1 0 1` | `0 0 0` | Set literal evaluates to 0 |
| set-equality-e2e | `1 0` | `1 1` | Set inequality (!=) returns wrong result |
| set-subset-e2e | `1 0` | `1 1` | Subset test always true |
| set-rt-chain | `3` | `21` | Runtime set chain produces wrong value |
| set-rt-intersect | `2` | `18` | Runtime set intersect wrong value |
| enum-set-ops | `1 1 1 0 0 1 0 1 0` | `1 0 0 1 0 1 0 1 0` | Mixed: some ops work, others fail |

**Pattern:** Set literal/membership/operations are systematically broken.
The bitmask encoding or the `in` operator is not producing correct results.

### Represents / encoding (3)

| Test | Expected | Actual | Diagnosis |
|------|----------|--------|-----------|
| repr-onehot-e2e | `2 2` | `1 2` | One-hot rep() returns ordinal (1) instead of one-hot (2) for second value |
| repr-decode-valid | `0 1 2` | `0 0 0` | decode() always returns 0; decoding chain not working |
| enum-repr-custom | `2 3` | `2 7` | Custom encoding: second value wrong (7 vs 3); encoding table error |
| rec-represents-field | `1 99` | `5 99` | Record with represents field: encoded value wrong |

### Scope / shadowing (4)

| Test | Expected | Actual | Diagnosis |
|------|----------|--------|-----------|
| scope-reinit-loop | `0 10 0 11 0 12` | `0 10 10 11 11 12` | Loop variable not reinitialized per iteration; alpha-rename or init issue |
| scope-shadow-kind | `200 50` | `72 50` | Shadow with different width produces wrong value (72 = 200 & 0xFF?) |
| scope-shadow-type | `4294967295 0` | `255 0` | Shadow with bits[32] shows bits[8] range; width not applied to shadowed var |
| scope-local-type | `1001` | (empty) | Local type alias produces no output; likely crash |

### ABORT tests (7)

| Test | Expected | Actual | Diagnosis |
|------|----------|--------|-----------|
| int-range-overflow | `ABORT` | (empty) | Out-of-range assign doesn't abort; range check not implemented |
| nat-range-overflow | `ABORT` | (empty) | Same |
| nat-range-underflow | `ABORT` | (empty) | Same |
| rec-nat-overflow | `ABORT` | (empty) | Record field overflow doesn't abort |
| nondet-all-false | `ABORT` | (empty) | Nondeterministic selection with all-false guards doesn't abort |
| repl-det-no-match | `ABORT` | (empty) | Replicated selection with no match doesn't abort |
| repl-nondet-no-match | `ABORT` | (empty) | Same, nondeterministic |

**Pattern:** Runtime abort/assertion is not implemented. All 7 tests
expect the program to terminate on a violation, but it silently continues.

### While-loop (2)

| Test | Expected | Actual | Diagnosis |
|------|----------|--------|-----------|
| while-modify-guard | `1` | `0` | Guard variable modified inside loop body not reflected in guard check |
| while-two-cond | `10 55` | `11 55` | Off-by-one: loop exits one iteration late (11 vs 10) |

### Other (5)

| Test | Expected | Actual | Diagnosis |
|------|----------|--------|-----------|
| covar-value-param | `42` | segfault | Crash in CspIntrinsics.m3 print; NIL dereference |
| inner-const | `42` | (empty) | Inner module constant not visible; no output |
| inner-type-alias | `1234` | (empty) | Inner type alias not visible; no output |

---

## COMPILE-ERR — Build Failures (98 tests)

### By error category

| Category | Count | Description |
|----------|-------|-------------|
| parse-failed | 36 | Elaborator can't parse imported file (typically multi-file tests where import resolution fails) |
| cspc-not-a-statement | 21 | cspc pipeline crashes: "not a statement : #f" — statement node is #f after lowering |
| empty-output | 12 | No error message captured (timeout or silent crash) |
| unbound-variable | 10 | Scheme unbound variable in pipeline (missing function or global) |
| car-of-non-pair | 5 | Scheme car/cdr on nil — data structure mismatch |
| undeclared-port | 3 | "undeclared channel or port" — elaborator can't resolve port names |
| m3-compile-error | 2 | Generated M3 code has syntax errors |
| bitwise-op-on-bool | 2 | "bitwise op: not an exact integer: (#t)" — boolean in integer context |
| file-open-error | 2 | "/tmp/cast3-elab-import.sexp" — temp file issue |
| string-to-integer | 2 | "can't convert string to integer" — type confusion in codegen |
| elaborate-format | 1 | "expected (cast3-file ...)" — elaborator format mismatch |
| m3-syntax-error | 2 | Generated .i3 file has M3 syntax error (scope-shadow tests) |

### Affected test groups

| Group | Count | Common error |
|-------|-------|-------------|
| ghost-* | 8 | parse-failed (ghost types not elaborated) |
| repl-loop-* | 24 | cspc-not-a-statement (replicated loop guard nodes survive to pipeline) |
| repl-sel-* | 14 | cspc-not-a-statement or parse-failed |
| rec-proc-* | 5 | parse-failed or unbound-variable |
| rec-nest-* | 4 | car-of-non-pair (nested record access crashes) |
| scope-* | 4 | parse-failed or m3-syntax-error |
| sel-* | 4 | unbound-variable or parse-failed |
| while-* | 4 | cspc-not-a-statement |
| set-* | 5 | parse-failed or bitwise-op |
| proc-* | 4 | parse-failed |

---

## Analysis

### Systemic issues (ordered by impact)

1. **Replicated guards in loops (24 tests):** The lowering pass
   produces nodes that cspc doesn't understand. This blocks ALL
   replicated-loop tests. Root cause: `repl-det-guard`/`repl-nondet-guard`
   nodes inside `do` bodies not fully expanded before reaching cspc.

2. **Set operations (9 tests wrong, 5 compile errors):** The
   bitmask representation for sets is not producing correct results.
   `set-literal` evaluates to 0, and all set operations produce
   wrong values. Root cause likely in cast3c-lower.scm set lowering.

3. **Import/parse resolution (36 tests):** Multi-file tests fail
   because the elaborator can't find imported files. Search path
   configuration issue in the test runner.

4. **Runtime assertions not implemented (7 tests):** Range checks,
   guard-all-false assertions produce no abort. The codegen emits
   `(call-intrinsic 'assert #f)` but the runtime doesn't halt.

5. **Ghost types (8 tests):** Ghost variables, maps, sets, options,
   sequences are not implemented in the elaborator.

6. **Scope/shadowing (4 tests wrong, 4 compile errors):** Alpha-
   renaming doesn't correctly handle type-width differences between
   inner and outer scope variables.

### Clean areas

315 tests pass, covering:
- Basic arithmetic (all operators)
- Enum types (ordinal, comparison, first/last, succ/pred, guard)
- Boolean operations
- Record types (1-field, 2-field, various widths)
- Covariance checks (nat→bits, bits→nat, mixed)
- Subrange types (nat, int, bits wrapping)
- Type intrinsics (ord, val, succ, pred for non-edge cases)
- Procedure calls (basic, with params)
- Simple while-loops and selections
