# FP Add Pipeline — End-to-End Status

Date: April 16, 2026.
Agent: D.

## Pipeline

6-stage IEEE 754 single-precision adder:
```
[Unpack] -> [Align] -> [AddMantissa] -> [Normalize] -> [Round] -> [Pack]
```

7 channels, 6 process instances, parameterized by `FPTypes(8, 23)`.

## Stage Results

| Stage | Status | Notes |
|-------|--------|-------|
| **Parse** | 8/8 PASS | Fixed port syntax: `-A : port` → `port -A :` |
| **Generic inst** | PASS | `FPTypes(8, 23)` → concrete `SP` with 22 types/consts |
| **Merge** | PASS | flat-design: 25 type-defs + 7 processes |
| **Topology** | PASS | 7 channels, 6 instances extracted |
| **Compile FPUnpack** | FAIL | "not an integer: (id run-pass-temp2)" — codegen boolean |
| **Compile others** | FAIL | "not a struct" — stage_data is bits[128], not record |
| **Build M3** | — | blocked |
| **Run** | — | blocked |

## Root Causes

### 1. Port syntax mismatch (FIXED)
Pipeline files used old-style `-A : port bits[32]`. Parser requires
`port -A : bits[32]`.  Fixed with sed in all 8 files.

### 2. stage_data vs records (OPEN)
The pipeline passes 128-bit packed words (`stage_data = bits[128]`)
between stages, then uses `unpack(word)` / `pack(record)` to convert
to/from named records (`stage1_fields`, `stage_result_fields`).

Cast3c's pack/unpack machinery requires knowing the record layout.
The `unpack(a)` call in FPUnpack expects `fp_ieee_fields` to be
registered as a struct in `*cast3c-record-types*`.  But the pipeline
stages reference `fp_ieee_fields` which comes from the generic
`FPTypes(8, 23)`.

After generic instantiation, `fp_ieee_fields` is available in the
SP interface.  Promoting its type-defs to top-level resolves name
lookup, but the codegen still fails on boolean expressions involving
non-literal temporaries.

### 3. Boolean comparison codegen (OPEN)
FPUnpack has expressions like:
```
var a_is_nan : bits[1] = (ua.exp = EXP_MAX) & (ua.mant # 0);
```

The `=` and `#` produce boolean results that get `&`'d together.
cspc's codegen chokes on the intermediate temp being used in a
non-integer context: `"not an integer: (id run-pass-temp2)"`.

This may be related to how cspc handles `(== x 255)` producing a
boolean result that's then used in a bitwise `&`.

## What Works

- **Parse**: all 8 pipeline files parse after port syntax fix.
- **Generic instantiation**: `FPTypes(8, 23)` produces concrete
  `fp_ieee_fields = record { sign : bits[1]; exp : bits[8];
  mant : bits[23] }` plus 22 constants and 7 types.
- **Topology extraction**: 7 inter-stage channels, 6 instances.

## What's Needed

1. Fix boolean-to-integer promotion in cspc's codegen for
   comparison-then-bitwise patterns.
2. Ensure record types from generic instantiation are properly
   registered in cast3c's pack/unpack machinery.
3. Re-run end-to-end after fixes.

## Test Vector

IEEE 754 single-precision: 1.5 + 2.5 = 4.0
```
A = 0x3FC00000  (1.5)
B = 0x40200000  (2.5)
R = 0x40800000  (4.0)
```
