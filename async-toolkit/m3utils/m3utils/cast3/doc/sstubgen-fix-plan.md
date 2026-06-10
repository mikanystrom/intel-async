# sstubgen Warning Elimination Plan (Phase 1.1e)

**Date:** 2026-06-10
**Source:** `~/cm3-git/m3-scheme/sstubgen/sstubgen_prog/src/sstubgen.scm` (3129 lines)
**Impact:** 4,826 warnings → 0

## Executive Summary

All 4,826 sstubgen warnings come from **5 code patterns** in one file
(`sstubgen.scm`).  Each pattern has a mechanical fix.  Total effort:
~50 lines of changes in sstubgen.scm.

## Warning Root Causes and Fixes

### Fix 1: Unused `interp`/`excHandler` parameters (2,633 warnings)

**Root cause:** Every `CallStub_` procedure declares `interp : Scheme.T`
and `excHandler : SchemeObject.T` as parameters (lines 1798–1800).
These are only used inside exception handlers.  When the M3 procedure
raises nothing (`RAISES {}`), the generated `EXCEPT END` block is empty,
making both parameters unused.

**Fix site:** sstubgen.scm lines 1798–1800.

**Fix:** Conditionally emit `<*UNUSED*>` when the exception list is empty:

```scheme
;; Current (line 1798):
"PROCEDURE "stub-name"(interp : Scheme.T;" dnl

;; Fixed:
(if (null? (car exceptions))
    "PROCEDURE "stub-name"(<*UNUSED*>interp : Scheme.T;"
    "PROCEDURE "stub-name"(interp : Scheme.T;")
dnl
```

Same for `excHandler` on line 1800.  The exception list is already
computed by `(extract-field 'raises sig)` before the emit point.

**Eliminates:** ~1,633 `not used (interp)` + ~1,000 `not used (excHandler)` = 2,633 warnings.

### Fix 2: Unused parameters in field/method stubs (673 warnings)

**Root cause:** `FieldList_`, `MethodList_`, `FieldGet_`, `FieldSet_`
procedures are generated for every stubbed type, even types with no
fields or methods (e.g., opaque types like `Wr.T`).  The parameters
`args`, `obj`, `narrow`, `value` are declared but never used.

**Fix sites:** sstubgen.scm lines 2160, 2163, 2204, 2207, 2217, 2231.

**Fix:** Check field/method count before emitting:

```scheme
;; In make-field-stubs (line 2160):
;; If (null? fields):
;;   Add <*UNUSED*> to args, obj, narrow in FieldList_ and FieldGet_ signatures
;;   Skip emitting FieldSet_ entirely (no fields to set)
```

For each stub procedure, guard the parameter pragma on whether the
field/method list is non-empty.  This is a simple `(if (null? fields) ...)`
check at each emit site.

**Eliminates:** ~297 `not used (obj)` + ~297 `not used (narrow)` +
~79 `not used (value)` = 673 warnings.

### Fix 3: `Scheme.E` exception handling (806 warnings)

**Root cause:** Two related issues:

**3a.** `RAISES { Scheme.E }` is declared unconditionally on every
`CallStub_` procedure (line 1801), but for procedures that raise nothing,
the blank `EXCEPT END` swallows `Scheme.E` from conversion routines,
making the declaration false → `"exception is never raised: Scheme.E"`.

**3b.** For procedures that raise specific M3 exceptions (e.g.,
`Wr.Failure`), the EXCEPT only names those, letting `Scheme.E`
propagate implicitly → `"potentially unhandled exception: Scheme.E"`.

**Fix site:** sstubgen.scm lines 1801, 1812–1814.

**Fix for 3a:** Change the blank `EXCEPT END` to explicitly re-raise
`Scheme.E`:

```scheme
;; Current (for RAISES {} procedures):
"  EXCEPT" dnl
"  END;" dnl

;; Fixed:
"  EXCEPT Scheme.E => RAISE" dnl
"  END;" dnl
```

This makes the `RAISES { Scheme.E }` declaration truthful: `Scheme.E`
from conversion routines passes through the EXCEPT handler and is
properly re-raised.

**Fix for 3b:** Add `Scheme.E => RAISE` as the first arm of the
EXCEPT block for all stubs, before the specific exception handlers:

```scheme
;; Current:
"  EXCEPT" dnl
"  | Wr.Failure(e) => ..." dnl
"  END;" dnl

;; Fixed:
"  EXCEPT" dnl
"  | Scheme.E => RAISE" dnl
"  | Wr.Failure(e) => ..." dnl
"  END;" dnl
```

**Eliminates:** ~401 `exception is never raised` + ~405 `potentially
unhandled exception` = 806 warnings.

### Fix 4: Unreachable statements (79 warnings)

**Root cause:** The `IF FALSE THEN <*ASSERT FALSE*>` pattern in
`FieldGet_`/`FieldSet_` for zero-field types produces unreachable
code.  The main `RETURN SchemeBoolean.False()` at the end of
`CallStub_` is already suppressed with `<*NOWARN*>`.

**Fix site:** sstubgen.scm lines 2221, 2237.

**Fix:** For zero-field types, skip emitting the `FieldGet_`/`FieldSet_`
body entirely and emit a simple `RAISE Scheme.E(...)` instead of the
`IF FALSE` pattern.

**Eliminates:** ~79 `unreachable statement` warnings.

### Fix 5: Unused module imports (635 warnings)

**Root cause:** Every generated `*SchemeStubs.m3` file imports a
fixed set of modules (`SchemeUtils`, `SchemePair`, `SchemeBoolean`,
`SchemeNumber`, `SchemePrimitive`, `SchemeObject`, `SchemeSymbol`,
`SchemeString`, etc.) at the top, regardless of whether the stub
actually uses them.

**Fix site:** The import block is emitted near the top of the
generated module (sstubgen.scm `emit-stubs-module`, around lines
2500–2530).

**Fix:** Track which modules are actually referenced during stub
generation (maintain a set).  After generating all stubs, emit
only the used imports.  This requires a two-pass approach:
1. Generate stub body text to a buffer
2. Scan buffer for module references
3. Emit imports + body

Alternatively, add `<*NOWARN*>` to all import lines (simpler but
less clean).

**Eliminates:** ~635 `not used (SchemeUtils)` etc. warnings.

## Implementation Plan

### Phase A: Quick wins (Fixes 1–3) — ~30 lines

These three fixes are mechanical changes to sstubgen.scm's template
strings.  They don't require architectural changes.

| Fix | Lines to change | Warnings eliminated |
|-----|----------------|---------------------|
| Fix 1 (interp/excHandler) | ~6 | 2,633 |
| Fix 2 (field/method stubs) | ~12 | 673 |
| Fix 3 (Scheme.E handling) | ~8 | 806 |
| **Subtotal** | **~26** | **4,112 (85%)** |

### Phase B: Import tracking (Fix 5) — ~20 lines

Requires either a two-pass approach or `<*NOWARN*>` on imports.

| Fix | Lines to change | Warnings eliminated |
|-----|----------------|---------------------|
| Fix 5 (imports) | ~20 | 635 |

### Phase C: Cleanup (Fix 4) — ~10 lines

| Fix | Lines to change | Warnings eliminated |
|-----|----------------|---------------------|
| Fix 4 (unreachable) | ~10 | 79 |

### Total: ~56 lines → 4,826 warnings eliminated

## Verification

After modifying sstubgen.scm:

1. Rebuild sstubgen:
   ```
   cd ~/cm3-git/m3-scheme/sstubgen/sstubgen_prog/src && cm3 -override
   ```

2. Install the updated sstubgen:
   ```
   cm3 -override -ship
   ```

3. Clean-rebuild cspclib to regenerate all stubs:
   ```
   cd $M3UTILS/csp/cspclib/src && cm3 -override -clean && cm3 -override
   ```

4. Run MiniMIPS verification:
   ```
   env PATH=... bash cast3/scripts/verify-minimips.sh
   ```

5. Count remaining warnings:
   ```
   verify-minimips.sh 2>&1 | grep "warning:" | wc -l
   ```

## Risk Assessment

- **Low risk:** Fixes 1, 2, 5 — adding `<*UNUSED*>` pragmas or
  suppressing imports.  Cannot change runtime behavior.
- **Medium risk:** Fix 3 — changing EXCEPT block structure.  The
  `Scheme.E => RAISE` arm makes exception propagation explicit
  (previously it was either swallowed or implicit).  This could
  change error-handling behavior if any code depends on `Scheme.E`
  being silently caught by blank EXCEPT.
- **Low risk:** Fix 4 — simplifying dead code in zero-field stubs.

## Dependencies

- Requires write access to `~/cm3-git/m3-scheme/sstubgen/`.
- Requires rebuilding and shipping the sstubgen binary.
- All downstream packages (cspclib, cspc, cast3c) must be rebuilt
  after the sstubgen change.
