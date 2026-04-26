# Nondeterministic Selection Audit

**Date:** April 26, 2026

## Background

CHP-3 has two selection forms:

```
[ g1 -> S1 [] g2 -> S2 ]     deterministic  ([] arm separator)
[ g1 -> S1 :  g2 -> S2 ]     nondeterministic (: arm separator)
```

Deterministic selection requires at most one guard true at a time.
Nondeterministic selection allows multiple true guards; the
implementation may choose any.

**Rule:** If guards are statically mutually exclusive, use `[]`.
Using `:` for mutually exclusive guards weakens the specification
needlessly and can mask correctness issues.

## Methodology

Searched all `.cast3` files under `cast3/` for lines matching
the pattern `:\s+<expr>\s+->` (nondeterministic arm separator)
inside CHP selection contexts. Excluded type annotations
(`var x : T`), range expressions, conditional expressions
(`(? c -> t : f)`), and replicated selection parameters.

454 instances of `:` as guard separator found across 58 files.

## Summary

| Category | Files | Instances | Action |
|----------|-------|-----------|--------|
| Correct nondet (overlapping guards) | 4 | 6 | None |
| Mutually exclusive — should be `[]` | 35+ | ~300 | Change `:` to `[]` |
| FP priority cascades — dangerous | 10+ | ~100 | Restructure |
| Test harness `r = X : else` | 5 | ~100 | Change `:` to `[]` |

## Correct Nondeterministic Usage (keep `:`)

These are the ONLY files where `:` is semantically appropriate:

### 1. `cast3/tests/GCDUnit.cast3:56-57` — Channel merge

```
*[ [ #r0 -> var v : nat[W]; begin r0?v; Result!v end
   : #r1 -> var v : nat[W]; begin r1?v; Result!v end
   ]
 ]
```

Guards `#r0` and `#r1` are channel probes. Both channels can have
data simultaneously. The merge process genuinely doesn't care which
it services first.

### 2. `cast3/tests/ByteElem.cast3:31-35` — FIFO arbiter

```
*[ [ count < Depth & #Enq ->
        Enq?buf[tail]; tail := (tail + 1) % Depth; count := count + 1
   : count > 0 & #Deq ->
        Deq!buf[head]; head := (head + 1) % Depth; count := count - 1
   ]
```

When `0 < count < Depth`, both enqueue and dequeue are possible.
The choice is genuinely nondeterministic.

### 3. `cast3/tests/generic_intf.cast3:21-24` — Same FIFO pattern

Same as ByteElem: `count < Depth` vs `count > 0` overlap when
buffer is partially full.

### 4. `cast3/tests/ch12-chp/loop_guarded.cast3:11-12`

```
*[ [ true -> a--
   : true -> b--
   ] ]
```

Both guards always true. Genuinely nondeterministic (test file
for the nondet feature itself).

## CRITICAL: FP Priority Cascades (10+ design files)

The floating-point designs use `:` for what are semantically
priority-encoded if/elif/else cascades. This is the most
dangerous category.

### `cast3/designs/fp/FPAddGeneric.cast3:100-138`

```
[ a_is_nan = true ->
    result := a | QNAN_BIT; is_special := true
: b_is_nan = true ->
    result := b | QNAN_BIT; is_special := true
: a_is_inf = true & b_is_inf = true ->
    [ a_sign = b_sign -> result := a; is_special := true
    [] else -> result := CANON_NAN; flags := flags | 8; is_special := true
    ]
: a_is_inf = true ->
    result := a; is_special := true
: b_is_inf = true ->
    result := b; is_special := true
: a_is_zero = true & b_is_zero = true ->
    ...
: a_is_zero = true ->
    result := b; is_special := true
: b_is_zero = true ->
    result := a; is_special := true
[] else -> skip
]
```

**Guards overlap:** When both `a` and `b` are NaN, guards 1 and 2
are both true. When both are infinity, guards 3, 4, and 5 are all
true. IEEE 754 mandates specific priority (NaN > Inf > Zero;
first operand NaN propagated). Nondeterministic selection allows
the implementation to choose ANY true guard, violating IEEE 754.

**Fix:** Restructure as nested deterministic selections or add
explicit mutual exclusion (`a_is_nan & ~b_is_nan`).

**Affected files (same pattern):**

| File | Lines | Pattern |
|------|-------|---------|
| `designs/fp/FPAddGeneric.cast3` | 100-138 | NaN/Inf/Zero cascade |
| `designs/fp/FPAddGeneric.cast3` | 176-179, 248-256, 283-289 | Rounding, normalization, pack |
| `designs/fp/FPAddIntf.cast3` | 74-97, 117-118, 153-157 | Same as FPAddGeneric |
| `designs/fp/FPMulIntf.cast3` | 65-83, 111-116 | Multiply special cases |
| `designs/fp/FPConvert.cast3` | 67-213 | Conversion special cases |
| `designs/fp/FPConvertImpl.cast3` | 83-233 | Same |
| `designs/fp/fp-add/src/FPAddGeneric.cast3` | 100-138 | Duplicate of above |
| `designs/fp/fp-add/src/FPAddIntf.cast3` | 74-97 | Duplicate |
| `designs/fp/fp-mul/src/FPMulIntf.cast3` | 65-83 | Duplicate |
| `designs/fp/fp-add-pipeline/src/FPAlign.cast3` | 55-121 | Alignment cascade |
| `designs/fp/fp-add-pipeline/src/FPNormalize.cast3` | 50 | Normalization |
| `designs/fp/fp-add-pipeline/src/FPPack.cast3` | 58 | Pack cascade |
| `designs/fp/fp-mul-pipeline/src/FPMulMultiply.cast3` | 45-72 | Multiply special cases |
| `designs/fp/fp-mul-pipeline/src/FPMulNormalize.cast3` | 37-42 | Normalization |
| `designs/fp/fp-mul-pipeline/src/FPMulPack.cast3` | 50 | Pack |
| `designs/fp/fp-mul-pipeline/src/FPMulRound.cast3` | 58-70 | Rounding mode dispatch |
| `designs/fp/fp-fma-pipeline/src/FPFMAMultiply.cast3` | 45-77 | FMA special cases |
| `designs/fp/fp-fma-pipeline/src/FPFMAAlign.cast3` | 69 | Alignment |
| `designs/fp/fp-fma-pipeline/src/FPFMANormalize.cast3` | 39 | Normalization |
| `designs/fp/fp-fma-pipeline/src/FPFMAPack.cast3` | 49 | Pack |
| `designs/fp/pipeline/FPAlign.cast3` | 56-121 | Duplicate |
| `designs/fp/pipeline/FPNormalize.cast3` | 50 | Duplicate |
| `designs/fp/pipeline/FPPack.cast3` | 58 | Duplicate |
| `designs/fp/pipeline/FPMulMultiply.cast3` | 48-69 | Duplicate |
| `designs/fp/pipeline/FPMulNormalize.cast3` | 39 | Duplicate |
| `designs/fp/pipeline/FPMulPack.cast3` | 50 | Duplicate |
| `designs/fp/pipeline/FPMulRound.cast3` | 61-67 | Duplicate |
| `designs/fp/pipeline/FPFMAMultiply.cast3` | 51-77 | Duplicate |
| `designs/fp/pipeline/FPFMAAlign.cast3` | 69 | Duplicate |
| `designs/fp/pipeline/FPFMANormalize.cast3` | 39 | Duplicate |
| `designs/fp/pipeline/FPFMAPack.cast3` | 49 | Duplicate |

**Note:** Many files are duplicated across `designs/fp/`,
`designs/fp/fp-add/src/`, and `designs/fp/pipeline/`.
De-duplication is a separate concern.

### Rounding mode dispatch (mutually exclusive, less dangerous)

```
[ mode = 0 -> ...
: mode = 1 -> ...
: mode = 2 -> ...
: mode = 3 -> ...
[] else -> ...
]
```

`mode` values are mutually exclusive. Not a correctness hazard
(any choice gives the same result since only one is true), but
should still be `[]` for specification clarity.

## Design Files — Mutually Exclusive Guards

### `cast3/designs/gcd/GCD.cast3:34-35`

```
*[ a # b ->
     [ a > b -> a := a - b
     : b > a -> b := b - a
     ]
]
```

Inside loop guarded by `a # b`: exactly one of `a > b` or `b > a`
is true. **Should be `[]`.**

Also: `cast3/designs/gcd_levels/GcdBits.cast3:26`,
`cast3/designs/gcd_levels/GcdMath.cast3:25`,
`cast3/designs/gcd_levels/src/GcdBits.cast3:26`,
`cast3/designs/gcd_levels/src/GcdMath.cast3:25`.

### `cast3/designs/sha256/SHA256Top.cast3:47,61`

```
[ done = false -> ... Block processing ...
: done = true  -> Hash!state_a
]
```

Boolean complement. **Should be `[]`.**

### `cast3/designs/minimips/REFERENCE_STRUCTURE.cast3:461-462`

```
[ #Interrupt -> Interrupt?; exc_code := EXC_INT
: else -> skip
]
```

Probe guard and else are complements. **Should be `[]`.**

## Test Files — Mutually Exclusive Guards

These test files all use `:` where `[]` is correct. Listed by
guard pattern:

### Boolean complements (`x` vs `~x`, `true` vs `false`)

| File | Lines | Guards |
|------|-------|--------|
| `tests/bidir_port.cast3` | 13-14 | `read` / `~read` |
| `tests/WCHB.cast3` | 18-19 | `~v` / `v` |
| `tests/GhostCounter.cast3` | 19-22 | `cmd = true` / `cmd = false` |

### Arithmetic complements (`x > y` vs `x <= y`)

| File | Lines | Guards |
|------|-------|--------|
| `tests/Saturate.cast3` | 13-14 | `x >= MAX` / `x < MAX` |
| `tests/ScopeSelection.cast3` | 12-15 | `x > 100` / `x <= 100` |
| `tests/AllCHPOps.cast3` | 31-32 | `a > b` / `a <= b` |
| `tests/BlockNest.cast3` | 19-20 | `x < 128` / `x >= 128` |
| `tests/FunctionDecl.cast3` | 5-6, 12-13 | `a <= b` / `a > b` |
| `tests/multi_module_same_intf.cast3` | 27-28 | `sum <= 255` / `sum > 255` |
| `tests/new_syntax.cast3` | 64-65 | `x > 200` / `x <= 200` |
| `tests/FSMDecode.cast3` | 14-15 | `raw <= 2` / `raw > 2` |
| `tests/EnvBlock.cast3` | 20-21 | `i < 10` / `i = 10` |

### Equality complements (`x = y` vs `x # y`)

| File | Lines | Guards |
|------|-------|--------|
| `tests/PacketRouter.cast3` | 18-19 | `h.dst # 0` / `h.dst = 0` |
| `tests/EnumFuncs.cast3` | 17-18 | `d # last(day)` / `d = last(day)` |
| `tests/clock_mod.cast3` | 35-39 | `s = 0` / `s # 0`; `m = 0` / `m # 0` |

### Enum/value dispatch (disjoint values)

| File | Lines | Guards |
|------|-------|--------|
| `tests/AbortTest.cast3` | 12-15 | `cmd = 0` / `cmd = 1` / `cmd = 2` / `cmd = 3` |
| `tests/deep_qualified.cast3` | 35-38 | `cmd = alu_add` / `= alu_sub` / `= alu_xor` / `= alu_and` |
| `tests/NondetSel.cast3` | 13-15 | `a > b` / `b > a` / `a = b` |

### Arithmetic complements in interp tests

| File | Lines | Guards |
|------|-------|--------|
| `tests/interp/Collatz.cast3` | 20-21 | `n % 2 = 0` / `n % 2 # 0` |
| `tests/interp/InterpVarParam.cast3` | 6-7 | `a >= b` / `a < b`; etc. |
| `tests/interp/InterpSelectNd.cast3` | 15-16 | `true` / `else` |
| `tests/interp/InterpProcAbort.cast3` | varies | complement guards |
| `tests/interp/InterpTaskCall.cast3` | varies | complement guards |

### FP test harness pattern

| File | Instances | Pattern |
|------|-----------|---------|
| `tests/interp/InterpFaddComprehensive.cast3` | ~103 | `r = EXPECTED : else` |
| `tests/interp/InterpFadd.cast3` | ~10 | `r = EXPECTED : else` |
| `tests/interp/InterpFaddHP.cast3` | ~10 | `r = EXPECTED : else` |
| `tests/interp/InterpFaddPipeline.cast3` | ~10 | FP design cascades |
| `tests/interp/InterpFmulPipeline.cast3` | ~10 | FP design cascades |
| `tests/interp/InterpFmaPipeline.cast3` | ~10 | FP design cascades |

All `r = EXPECTED : else` patterns are complement guards.
**Should be `[]`.**

### `cast3/cast3c/tests/` files

| File | Lines | Guards |
|------|-------|--------|
| `cast3c/tests/FPC.cast3` | 22-23 | `raw < MAX_EXP` / `else` |
| `cast3c/tests/coverage/f12-nested-sel.cast3` | 14-17 | `a + b > 6` / `else` |

### Other test files

| File | Lines | Guards |
|------|-------|--------|
| `tests/arbiter.cast3` | 26-62 | `#Ri & priority = pi` (4 arms) |
| `tests/arbiter.cast3` | 31-32, 40-41, 49-50, 58-59 | `priority # last` / `priority = last` |
| `tests/gcd.cast3` | 23-24 | `a > b` / `b > a` |
| `tests/GCDUnit.cast3` | 23-24 | `a > b` / `b > a` |
| `tests/MathLib.cast3` | 7-8, 13-14 | complement guards in max/clamp |
| `tests/MutualRecur.cast3` | 7, 13 | `n = 0` / `n > 0` |
| `tests/ConstElab.cast3` | 11, 26 | complement guards |
| `tests/counter.cast3` | 14 | complement guards |
| `tests/SaturatingAdder.cast3` | varies | overflow check complements |
| `tests/SatAdd.cast3` | varies | same pattern |
| `tests/e2e/e2e-mutual-recursion.cast3` | 12-13, 18-19 | `n = 0` / `n > 0` |
| `tests/ch12-chp/sel_nondet.cast3` | 10-12 | `true` / `~true` / `else` |

## Reverse Problem: Deterministic Selection with Overlapping Guards

No instances found. All `[]` selections examined have genuinely
mutually exclusive guards. This is the expected situation — there
are no correctness bugs from overlapping guards in deterministic
selections.

## Recommendations

### Priority 1: Fix FP priority cascades

The FP designs have a genuine correctness hazard. IEEE 754 requires
specific priority ordering for special values (NaN > Inf > Zero).
Nondeterministic selection does not guarantee priority.

**Fix approach:** Restructure as nested deterministic selections:
```
[ a_is_nan = true -> ... NaN handling ...
[] a_is_nan = false ->
     [ b_is_nan = true -> ... NaN handling ...
     [] b_is_nan = false ->
          [ a_is_inf = true & b_is_inf = true -> ... Inf+Inf ...
          [] ... remaining cases ...
          ]
     ]
]
```

Or add explicit exclusion guards:
```
[ a_is_nan = true -> ...
[] ~a_is_nan & b_is_nan = true -> ...
[] ~a_is_nan & ~b_is_nan & a_is_inf = true & b_is_inf = true -> ...
...
```

### Priority 2: Fix design files (gcd, sha256, REFERENCE)

5 files in `cast3/designs/`. Simple `:` to `[]` replacement.

### Priority 3: Fix test files

~35 files with ~300 instances. Bulk `:` to `[]` replacement
where guards are identified as mutually exclusive.

### Priority 4: De-duplicate FP design files

Many FP files exist in 2-3 copies across `designs/fp/`,
`designs/fp/fp-add/src/`, and `designs/fp/pipeline/`.
Fix once, propagate.

## Verification Status

- `bash cast3/scripts/run-interp-tests.sh` -> 118/120 pass
  (2 pre-existing failures: InterpSelectNd, ReplDetSelInLoop)
- `cd cast3/designs/minimips/src && cm3 -override` -> cannot
  verify (cast3c binary not built)
