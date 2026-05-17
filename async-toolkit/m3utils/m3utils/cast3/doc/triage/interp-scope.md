# Interpreter Triage: Scope Tests

Date: 2026-05-16
Interpreter path: `cast3c-driver --interp`

## Results: Scope Tests (4/13 PASS, 5 MISMATCH, 4 NOT FOUND)

| Test | Expected | Interpreter | Result |
|------|----------|-------------|--------|
| scope-alias-basic | 0 | 4294967296 | MISMATCH |
| scope-alias-chain | 0 | 256 | MISMATCH |
| scope-alias-multi | 255, 1000, 100000 | 255, 1000, 100000 | PASS |
| scope-alias-proc | 200 | 200 | PASS |
| scope-alias-record | 7, 31, 12345 | ERROR (record) | MISMATCH |
| scope-shadow-kind | 200, 50 | 200, then ERROR | MISMATCH |
| scope-shadow-multi | 1, 2, 10, 20 | 1, 2, 1, 2 | MISMATCH |
| scope-shadow-proc | 15, 5 | 15, 5 | PASS |
| scope-shadow-sel | 42, 100 | 42, 100 | PASS |
| scope-shadow-while | 0, 0, 0, 0 | (not tested) | - |
| scope-deep-3 | 1000,200,0,200,1000 | 1000,200,0,0,0 | MISMATCH |
| scope-outer-after-inner | 255, 1001 | (not tested) | - |
| scope-not-accessible | 100, 42, 100 | 100, 42, 42 | MISMATCH |

## Failure Analysis

### 1. Type alias default initialization (scope-alias-basic, scope-alias-chain)

The interpreter computes wrong default values when a type alias
has a constrained range. `type word = bits[32]` → default should
be 0, but interpreter produces 4294967296 (2^32), suggesting it's
using the upper bound instead of 0 as the default.

### 2. Record initialization (scope-alias-record)

Same root cause as all record tests — `Field assign on non-record`.

### 3. Inline type-def statement (scope-shadow-kind)

Error: `Unknown statement: type-def`. The interpreter doesn't handle
`type` declarations appearing as statements inside CHP blocks.

### 4. Block scoping / variable restoration (scope-deep-3, scope-not-accessible, scope-shadow-multi)

After leaving an inner block, the interpreter does not restore the
outer variable's value. In scope-deep-3: expects `0, 200, 1000`
after unwinding blocks, gets `0, 0, 0`. The interpreter uses a flat
environment without proper block-scope lifetime tracking.

## Root Causes

1. **Type aliases with range types**: Default value computation is wrong.
2. **Records**: Not initialized as alists (known limitation).
3. **Block-local type declarations**: `type-def` not handled as a statement.
4. **Block scope unwinding**: Flat env doesn't restore outer values on block exit.
