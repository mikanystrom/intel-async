# Channel Test Triage Report (issue #130)

## Summary

| Suite | Total | PASS | COMPILE-ERR | EXPECTED-ERR | Bugs |
|-------|-------|------|-------------|--------------|------|
| channels/ | 48 | 28 | 13 | 7 correct | 1 (err-chan-enum-mismatch) |
| interactions/ | 41 | 27 | 14 | — | 2 sexp mismatches |

## Channel Tests (`cast3/tests/channels/`)

### Parsing: All 48 tests parse successfully.

### PASS (28 tests)

chan-bits, chan-bits32, chan-bits64, chan-bool, chan-sbits,
chan-int-range, chan-nat-range, chan-deep-4level, chan-deep-unbounded,
chan-enum-gray, chan-enum-onehot, chan-rec-bool, chan-rec-deep,
chan-rec-enum, chan-rec-int-range, chan-rec-int-unb, chan-rec-nat-unb,
chan-rec-nested, chan-rec-sbits, chan-rec-string, chan-rec-unbounded,
chan-record, chan-represents, chan-set, chan-generic-combined,
chan-generic-nested, chan-generic-type, chan-generic-value

### COMPILE-ERR (13 tests)

| Test | Error | Root Cause |
|------|-------|------------|
| chan-array | `peel-array: not an array type (array-type ...)` | `peel-array` doesn't recognize `array-type` tag |
| chan-array-2d | same | same |
| chan-array-enum | same | same |
| chan-array-record | same | same |
| chan-array-unbounded | same | same |
| chan-deep-rec-arr-rec | same | same (array inside record) |
| chan-enum | `not a struct: (integer #f #f () ())` | Enum type elaborated to unbounded integer |
| chan-enum-repr | same | same |
| chan-int-unb | `xnum-eval: can't handle: ()` | Unbounded integer width |
| chan-nat-unb | same | same |
| chan-nil | `derive-type: don't know type of ()` | Nil channel type unhandled |
| chan-string | `not an integer: "hello"` | String values in channels |
| chan-rec-set | `unknown expression type [tag=record-constructor-positional]` | Positional record constructor not lowered |

### Expected Error Tests (8 tests)

| Test | Result |
|------|--------|
| err-chan-width | Correct: reports port type mismatch |
| err-chan-width-mismatch | Correct: reports port type mismatch |
| err-chan-bool-bits | Correct: reports port type mismatch |
| err-chan-bounded-unbounded | Correct: reports port type mismatch |
| err-chan-record-field | Correct: reports port type mismatch |
| err-chan-array-elem | Correct: reports port type mismatch |
| err-chan-array-range | Correct: reports port type mismatch |
| **err-chan-enum-mismatch** | **BUG**: should reject enum A connected to enum B (same member names, different types) but `types-structurally-identical?` treats them as equal |

## Interaction Tests (`cast3/tests/interactions/`)

### Parsing: 39/41 match expected sexp, 2 have sexp mismatches

| Test | Issue |
|------|-------|
| ArrayAccess | Parser emits `array-type` but expected says `array` |
| ParReplication | Same `array-type` vs `array` tag mismatch |

### COMPILE-ERR (14 tests)

| Test | Error | Root Cause |
|------|-------|------------|
| ArrayAccess | `elab-loop-var: not an elab-loop` | `sequential-loop` not recognized |
| CountedLoop | same | same |
| B2iTrue | `b2i() requires a bool argument, got (bool-type #f)` | `(bool-type #f)` not recognized as bool |
| BitRangeAssign | `()` (empty error) | Crash during bit-range assignment codegen |
| CondRecvExpr | `unknown expression type [tag=recv-expression]` | recv-expression not lowered |
| RecvExpr | same | same |
| PeekExpr | `unknown expression type [tag=peek]` | peek not lowered |
| IncrDecr | `visit-stmt: need to desugar: increment` | Increment not desugared |
| ParLoopReduce | `unknown expression type [tag=loop-expression]` | Reduce expressions not lowered |
| ReduceIdentity | same | same |
| ReduceNonEmpty | same | same |
| ParReplication | `m3-gen-type-module: unhandled type: (port-type ...)` | Port array type unhandled |
| StringConv | `unknown expression type [tag=string-conv]` | string-conv not lowered |
| GenericEnumRepr | `no compilable process found` | Generic module, no process |

## Distinct Root Causes (priority order)

### High priority (blocks many tests)

1. **`peel-array` / `array-type` tag mismatch** (6 channel + 2 interaction tests):
   Parser now emits `array-type` but `peel-array` in cast3c-lower.scm
   only recognizes `array` and `open-array` tags. Fix: add `array-type`
   to `peel-array`.

2. **Enum channel codegen** (2 channel tests): Enum types are elaborated
   to `(integer #f #f () ())` losing enum identity. The codegen then
   fails expecting a struct.

3. **Unbounded integer width** (2 channel tests): `xnum-eval` cannot
   handle `()` as width for unbounded nat/int. Fix: detect unbounded
   and use a default simulation width (e.g., 64 bits).

### Medium priority (individual features)

4. **`sequential-loop` not recognized** (2 interaction tests):
   `elab-loop-var` doesn't handle this node tag.

5. **Unimplemented lowering** (7 interaction tests): recv-expression,
   peek, loop-expression (reduce), string-conv, increment/decrement,
   record-constructor-positional — parsed but not lowered.

6. **`types-structurally-identical?` enum bug** (1 err- test): Two
   different enum types with same member names are incorrectly treated
   as identical. Fix: compare type names, not just structure.

### Low priority (edge cases)

7. **b2i type check** (1 test): `(bool-type #f)` not recognized.
8. **Nil channel type** (1 test): derive-type doesn't handle nil.
9. **String in channels** (1 test): Not a real use case.
10. **BitRangeAssign crash** (1 test): Bare error with no message.
11. **Port array M3 type** (1 test): Port array not in m3-gen-type-module.
12. **Generic module standalone** (1 test): Not a real failure.

## Recommended Fix Order

1. Fix `peel-array` to accept `array-type` → unblocks 6 channel tests
2. Fix `elab-loop-var` for `sequential-loop` → unblocks 2 interaction tests
3. Fix `types-structurally-identical?` for enums → fixes err- test bug
4. Fix enum channel codegen → unblocks 2 channel tests
5. Fix unbounded integer width → unblocks 2 channel tests
6. Add lowering for increment/decrement → unblocks 1 test
7. Remaining unimplemented lowerings (recv-expr, peek, reduce, etc.)
