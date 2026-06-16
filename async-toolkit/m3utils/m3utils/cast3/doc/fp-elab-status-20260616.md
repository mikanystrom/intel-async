# FP Elaboration Status — 2026-06-16

Previous report (fp-synth-status-20260615.md) showed 0/46 FP files
elaborating. After node-*.scm loading and Env.Get fixes, the
situation has improved dramatically.

## Summary

| Result | Count | Percentage |
|--------|-------|------------|
| PASS   | 35    | 71%        |
| FAIL   | 14    | 29%        |
| TOTAL  | 49    | 100%       |

## Passing Files (35)

All files in these packages elaborate cleanly:

- **fplib** (1/1): FPTypes
- **fp-add-pipeline** (8/9): FPPipelineTypes, FPUnpack, FPAlign,
  FPAddMantissa, FPNormalize, FPRound, FPPack, FPAddPipeline
- **fp-add** (1/2): FPAddGeneric
- **fp-convert** (10/10): FPConvert, FPConvertImpl, HalfToSingle,
  HalfToSingleImpl, SingleToHalf, SingleToHalfImpl, SingleToDouble,
  SingleToDoubleImpl, DoubleToSingle, DoubleToSingleImpl
- **fp-fma-pipeline** (8/9): FPFMATypes, FPFMAUnpack, FPFMAAdd,
  FPFMAMultiply, FPFMANormalize, FPFMARound, FPFMAPack, FPFMAPipeline
- **fp-mul-pipeline** (6/6): FPMulUnpack, FPMulMultiply,
  FPMulNormalize, FPMulRound, FPMulPack, FPMulPipeline
- **fp-mul** (1/1): FPMulIntf

## Failing Files (14)

### Syntax Error: else in simple-if (2 files)

The parser now correctly rejects `else` in `#[...]` per the LRM.
These files use `#[... [] else -> skip]` which must be rewritten
to `[... [] else -> skip]` (use selection, not simple-if).

| File | Line | Fix |
|------|------|-----|
| FPAddIntf.cast3 | 119 | Change `#[` to `[` |
| FPFMAAlign.cast3 | 70 | Change `#[` to `[` |

### Multi-file import: generic not found (8 files)

These files instantiate generics from other packages. The
elaborator's single-file mode cannot resolve cross-package
generic references.

| File | Missing Generic |
|------|----------------|
| FPAddPipelineSP.cast3 | FPUnpack (parameter `E` unresolved) |
| FPAddSP.cast3 (fp-add) | FPAddGeneric |
| FPAddBF16.cast3 | FPAddGeneric |
| FPAddDP.cast3 | FPAddGeneric |
| FPAddHP.cast3 | FPAddGeneric |
| FPAddSP.cast3 (fp-instances) | FPAddGeneric |
| DP.cast3 | FPTypes |
| HP.cast3 | FPTypes |
| SP.cast3 | FPTypes |

These will pass once multi-file elaboration with import path
resolution is implemented.

### Multi-file import: interface not found (3 files)

These files import interfaces from other packages that the
single-file elaborator cannot locate.

| File | Missing Import |
|------|---------------|
| FPAddSim.cast3 | SP (from fp-instances) |
| FPSink.cast3 | SP (from fp-instances) |
| FPStim.cast3 | SP (from fp-instances) |

## Failure Categories

| Category | Count | Blocked By |
|----------|-------|-----------|
| Syntax: else in #[] | 2 | Design file fix (trivial) |
| Multi-file: generic not found | 8 | Multi-file elaboration |
| Multi-file: import not found | 3 | Multi-file elaboration |
| Semantic: undeclared identifier | 1 | Multi-file (parameter E from generic) |

## Key Observations

1. **71% of FP files now elaborate** — up from 0% before fixes.
2. **All single-file designs pass.** Every file that does not
   depend on cross-package imports elaborates successfully.
3. **The remaining 14 failures are all multi-file issues** (11)
   or syntax fixes needed in design files (2, trivial).
   The FPAddPipelineSP "undeclared E" is also a multi-file
   issue (E is a generic parameter from FPUnpack).
4. **fp-convert is 100%** — all 10 files pass.
5. **No elaborator bugs found.** All failures trace to missing
   infrastructure (multi-file) or design file syntax (else in #[]).
