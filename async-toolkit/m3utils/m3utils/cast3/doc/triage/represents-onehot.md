# Represents One-Hot Encoding

Date: 2026-05-16

## What One-Hot Means in CHP-3

`represents T as onehot` creates a binary encoding where each enum value maps
to a single set bit: ordinal 0 → `1`, ordinal 1 → `2`, ordinal 2 → `4`, etc.

For `ch = {a, b, c, d}` with `ch_oh = represents ch as onehot`:
- `a` → `1` (bit 0), `b` → `2` (bit 1), `c` → `4` (bit 2), `d` → `8` (bit 3)

Operations:
- `rep(val, T)` — encode: enum ordinal → one-hot bitmask
- `abstract(encoded)` — decode: one-hot bitmask → enum ordinal
- `ord(val)` — get ordinal of abstract enum value

## Test Status

| Test | Status | What It Tests |
|------|--------|---------------|
| repr-onehot-e2e | **PASS** | `rep()` + `abstract()` in assignment form |
| enum-repr-onehot | **FAIL** (wrong output) | `abstract()` as sub-expression in `ord(abstract(x))` |
| rec-represents-onehot | **FAIL** (build error) | Record with `phase_oh` field |

## repr-onehot-e2e (PASS) — What Works

Tests `rep(state.run, state_oh)` → constant `2`, then `s := abstract(e)` (assignment
form) which generates a `local-if` decode chain:

```
if (e == 1) → s=0; elif (e == 2) → s=1; elif (e == 4) → s=2; else s=0
```

The **assignment-form** abstract handler (`cast3c-lower.scm` lines 834–852) correctly
generates the full decode chain.

## enum-repr-onehot (FAIL wrong-output) — The Bug

**Expected:** `0`, `2`
**Actual:** `1`, `4` (raw encoded values, not decoded ordinals)

The source does `print(ord(abstract(x)))` — abstract used as a **sub-expression**
inside `ord()`.

**Generated CSP:**
```scheme
(eval (apply (id print) (apply (id ord) (id x))))
```

`abstract(x)` was lowered to just `x` — the decode chain is completely absent.

**Root cause:** In `chp3-lower-expr` (line 551 of `cast3c-lower.scm`):

```scheme
(if (number? v)
    ...  ;; compile-time decode (constant folding)
    v)   ;; ← BUG: returns raw variable unchanged for non-constant
```

When `abstract(expr)` appears in **expression context** and `expr` is a variable
(non-constant), the code simply returns the variable unchanged. No runtime decode
is generated.

The assignment handler at line 834 has the correct decode chain generator, but the
expression handler at line 551 does not.

**Fix:** The expression-level `abstract` handler needs to generate a decode
expression (e.g., an inline conditional) for non-constant operands, similar to
what the assignment handler does.

## rec-represents-onehot (FAIL build-error) — Record + Represents

**Error:** `ERROR: cast3c -c: Not of type Atom.T : "R"`

Record type `R` contains a `phase_oh` field. Fails before any represents logic
is reached — it's the same `atom-hash` string/symbol bug that blocks ALL record
tests.

**Root cause:** Pre-existing record type name bug (documented in build-err-records-1.md).
Nothing represents-specific.

## Implementation Architecture

1. **Elaborator** (`serialize-env.scm`): Computes encoding alist using `(expt 2 i)`.
   Stores in symtab as `(enum-info alist onehot)`.

2. **Symtab** (`cast3c-symtab.scm`): `symtab-enum-encoding` → `'onehot`/`'ord`/`'explicit`.
   `symtab-enum-info` → `((name . value) ...)` alist.

3. **Lowering** (`cast3c-lower.scm`):
   - `rep(expr, T)` expression: constant-folds or generates if-chain ✓
   - `abstract(expr)` assignment RHS: generates `local-if` decode chain ✓
   - `abstract(expr)` sub-expression: **BUG** — returns expr unchanged

## Summary

| Issue | Location | Impact |
|-------|----------|--------|
| `abstract` in expr context doesn't decode | `cast3c-lower.scm:551` | 1 test wrong-output |
| Record type Atom.T bug | `cast3c-symtab.scm:373` | 1 test build-error (pre-existing) |
