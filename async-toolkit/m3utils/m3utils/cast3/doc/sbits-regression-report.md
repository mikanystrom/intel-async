# Signed-Type Record Test Regression Report

## Affected Tests

All `rec-*-sbits*` and `rec-*-int*` record tests with signed integer
fields (approximately 35 tests).

## Build Error

```
undefined (SInt9Ops)
```

The generated M3 code calls `SInt9Ops.SignExtend(...)` for sign-extending
signed integer values during record field unpack operations, but the
`SInt9Ops` module is not imported.

## Root Cause

The `ops-intfs` function in `codegen-m3.scm` (line 5385) computes which
`UIntNOps` / `SIntNOps` modules to import.  It only included Ops modules
for **struct field types** (`m3-struct-intfs`), but the `SIntNOps` module
is also needed for **variable types** when the pipeline proposes a wider
signed type for temporary variables used in record pack/unpack operations.

Example: a record with a `sbits[8]` field.  The pipeline proposes a 9-bit
signed temporary for the unpack result.  The codegen generates:

```modula3
m3__run_45_pass_45_temp1 := SInt9Ops.SignExtend(
    Word.And(frame.m3__r.m3__F, SInt9.Mask));
```

The `SInt9` type module IS generated (from `m3-var-intfs`), but
`SInt9Ops` is NOT because `ops-intfs` only processes `m3-struct-intfs`.

## Fix

Add `(ops-intfs m3-var-intfs)` to the `all-intfs` computation so that
Ops modules are generated for both struct field types AND variable types:

```scheme
(all-intfs  (set-union all-intfs0
                       (ops-intfs m3-struct-intfs)
                       (ops-intfs m3-var-intfs)))
```

## When Introduced

This regression was introduced when the pipeline started proposing
wider signed types for record field temporaries.  The exact commit
is unclear but the issue manifests whenever a signed field's unpack
temporary gets a width that differs from any struct field width.
