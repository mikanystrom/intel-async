# Validation: 6-Stage Pipelined FP Adder — Functional Equivalence

**Validator**: Agent A
**Date**: 2026-04-14
**Branch**: cast3-agent-a

---

## 1. Parse

| File | Status |
|------|--------|
| fp_pipeline_types.cast3 | PASS |
| fp_unpack.cast3 | PASS |
| fp_align.cast3 | PASS |
| fp_add_mantissa.cast3 | PASS |
| fp_normalize.cast3 | PASS |
| fp_round.cast3 | PASS |
| fp_pack.cast3 | PASS |
| fp_add_pipeline.cast3 | PASS |
| interp_fadd_pipeline.cast3 (test) | PASS |

**Result: 9/9 PASS.**

## 2. Multi-File Elaboration

```
cast3c cast3/designs/fp/pipeline/fp_add_pipeline.cast3 --elaborate
```

- **Status**: PASS
- **Processes**: 13 (top-level + 6 stages + 6 re-elaborated modules)
- **Errors**: None
- **Warnings**: 6 cosmetic "import not found: FPPipelineTypes" from
  re-elaboration step (pre-existing `elaborate-design` limitation —
  cached imports not re-registered in fresh environments)

## 3. Functional Equivalence — 8 IEEE 754 Test Vectors

Each test vector was run through both the sequential (`interp_fadd.cast3`)
and pipeline (`interp_fadd_pipeline.cast3`) interpreter tests.

| # | Input A | Input B | Expected | Sequential | Pipeline | Match |
|---|---------|---------|----------|------------|----------|-------|
| 1 | 1.0 (0x3F800000) | 1.0 (0x3F800000) | 1073741824 (2.0) | 1073741824 | 1073741824 | PASS |
| 2 | 0.0 | 0.0 | 0 | 0 | 0 | PASS |
| 3 | Inf (0x7F800000) | 1.0 (0x3F800000) | 2139095040 (Inf) | 2139095040 | 2139095040 | PASS |
| 4 | 1.0 (0x3F800000) | 0.0 | 1065353216 (1.0) | 1065353216 | 1065353216 | PASS |
| 5 | 1.0 (0x3F800000) | -1.0 (0xBF800000) | 0 (0.0) | 0 | 0 | PASS |
| 6 | 2.0 (0x40000000) | 2.0 (0x40000000) | 1082130432 (4.0) | 1082130432 | 1082130432 | PASS |
| 7 | NaN (0x7FC00000) | 1.0 (0x3F800000) | 2143289344 (NaN) | 2143289344 | 2143289344 | PASS |
| 8 | Inf (0x7F800000) | -Inf (0xFF800000) | 2143289344 (NaN) | 2143289344 | 2143289344 | PASS |

**Result: 8/8 bit-identical. PASS.**

## 4. Bugs Found and Fixed

### Bug 1: Mantissa carry overflow in bit packing (stages 3-6)

**Symptom**: Tests 1 (1.0+1.0) and 6 (2.0+2.0) produced 0 instead of
the correct result.

**Root cause**: The original pipeline used the full `fp_add.cast3`
algorithm which shifts mantissas left by 1 (`<< 1`) to make room for
guard/round bits. After this shift, a normal mantissa occupies 25 bits
(bit 24 set). Adding two such values produces a 26-bit result (bit 25
set), but the inter-stage packing allocated only 25 bits for `r_mant`
at positions [80:56]. The carry bit bled into the exponent field,
corrupting downstream computation.

**Fix**: Aligned the pipeline with the validated `interp_fadd.cast3`
algorithm, which does not use the `<< 1` shift (round-to-zero only).
Widened `r_mant` to 26 bits at positions [80:55] in the result-form
packing to accommodate future carry without truncation.

### Bug 2: Latent bug in `fp_add.cast3` (design file, not pipeline)

The sequential `fp_add.cast3` design uses `bits[25]` mantissa with
`<< 1` shift, then checks `r_mant{24:24}` for carry. After same-sign
addition of two shifted mantissas (each with bit 24 set), the result
has bit 25 set — but the carry check looks at bit 24, which is 0.
This bug was never exposed because `fp_add.cast3` was never run
through the interpreter; only the simplified `interp_fadd.cast3`
(which omits the `<< 1` shift) was tested.

**Status**: Not fixed — out of scope for this pipeline validation.
Documented for future work (requires widening to `bits[26]` and
checking bit 25 for carry, plus fixing `clz25` to handle 26 bits).

## 5. Regression Gate

```
verify-port-keyword-regression.sh: PASS — no regressions detected
Design parse: 62 (was 61, +1 from pipeline test file)
```

## 6. Summary

| Check | Status |
|-------|--------|
| Parse (9 files) | PASS |
| Multi-file elaboration | PASS |
| Functional equivalence (8/8) | PASS |
| Regression gate | PASS |
| Bugs found | 2 (1 fixed, 1 documented) |
