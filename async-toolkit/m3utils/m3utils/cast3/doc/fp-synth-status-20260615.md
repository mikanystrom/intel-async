# FP Pipeline Synthesis Status Report — 2026-06-15

Verification of Month 1 milestone from `chp3-toolchain-direction.tex`:
"Existing FP pipeline designs (already generic) elaborate and begin
synthesizing."

## Summary

| Stage | Pass | Fail | Total |
|-------|------|------|-------|
| Parse | 46 | 2 | 48 |
| Elaborate | 0 | 46 | 46 |
| Synthesize | 0 | 0 | — |

**No FP design elaborates.** Synthesis was never reached.

## Blocking Issues

Three missing elaborator features block the entire FP library:

### 1. `generic-interface-name` — unbound variable (30 files)

The elaborator cannot process generic interface/module declarations.
Every file that defines a generic (parameterized) interface hits this
immediately. This is the primary blocker — the FP library is built
entirely on generics (`FPTypes(E, M)`, `FPAddPipeline(P)`, etc.).

**Affected:** fplib/FPTypes, all fp-add-pipeline stages (7),
fp-add/FPAddGeneric, fp-mul/FPMulIntf, all fp-mul-pipeline stages (6),
fp-convert/FPConvert + FPConvertImpl, all fp-fma-pipeline stages (8).

### 2. `instantiated-type?` — unbound variable (16 files)

The elaborator cannot process generic instantiations
(`interface-inst` nodes like `SP = FPTypes(8, 23)`).

**Affected:** fp-instances (all 7), fp-convert (8 conversion files),
fp-add-pipeline/FPAddPipelineSP.

### 3. `interface-name` — unbound variable (3 files)

The elaborator cannot extract the name from plain interface
declarations in certain import contexts.

**Affected:** fp-add-sim/FPAddSim, FPSink, FPStim.

### Parser bugs (2 files)

- `fp-add/FPAddIntf.cast3` — line 119:13: syntax error near
  `[reserved word: else]`
- `fp-fma-pipeline/FPFMAAlign.cast3` — line 70:17: syntax error
  near `[reserved word: else]`

Both files use `else` in a conditional expression context the
parser does not yet support.

## Per-Directory Results

### fplib/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| FPTypes.cast3 | ok | FAIL: generic-interface-name | — |

### fp-add/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| FPAddGeneric.cast3 | ok | FAIL: generic-interface-name | — |
| FPAddIntf.cast3 | FAIL: syntax error (`else`) | — | — |

### fp-add-pipeline/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| FPPipelineTypes.cast3 | ok | FAIL: generic-interface-name | — |
| FPUnpack.cast3 | ok | FAIL: generic-interface-name | — |
| FPAlign.cast3 | ok | FAIL: generic-interface-name | — |
| FPAddMantissa.cast3 | ok | FAIL: generic-interface-name | — |
| FPNormalize.cast3 | ok | FAIL: generic-interface-name | — |
| FPRound.cast3 | ok | FAIL: generic-interface-name | — |
| FPPack.cast3 | ok | FAIL: generic-interface-name | — |
| FPAddPipeline.cast3 | ok | FAIL: generic-interface-name | — |
| FPAddPipelineSP.cast3 | ok | FAIL: instantiated-type? | — |

### fp-add-sim/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| FPAddSP.cast3 | ok | FAIL: instantiated-type? | — |
| FPStim.cast3 | ok | FAIL: interface-name | — |
| FPSink.cast3 | ok | FAIL: interface-name | — |
| FPAddSim.cast3 | ok | FAIL: interface-name | — |

### fp-mul/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| FPMulIntf.cast3 | ok | FAIL: generic-interface-name | — |

### fp-mul-pipeline/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| FPMulUnpack.cast3 | ok | FAIL: generic-interface-name | — |
| FPMulMultiply.cast3 | ok | FAIL: generic-interface-name | — |
| FPMulNormalize.cast3 | ok | FAIL: generic-interface-name | — |
| FPMulRound.cast3 | ok | FAIL: generic-interface-name | — |
| FPMulPack.cast3 | ok | FAIL: generic-interface-name | — |
| FPMulPipeline.cast3 | ok | FAIL: generic-interface-name | — |

### fp-instances/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| SP.cast3 | ok | FAIL: instantiated-type? | — |
| HP.cast3 | ok | FAIL: instantiated-type? | — |
| DP.cast3 | ok | FAIL: instantiated-type? | — |
| FPAddSP.cast3 | ok | FAIL: instantiated-type? | — |
| FPAddHP.cast3 | ok | FAIL: instantiated-type? | — |
| FPAddDP.cast3 | ok | FAIL: instantiated-type? | — |
| FPAddBF16.cast3 | ok | FAIL: instantiated-type? | — |

### fp-convert/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| FPConvert.cast3 | ok | FAIL: generic-interface-name | — |
| FPConvertImpl.cast3 | ok | FAIL: generic-interface-name | — |
| SingleToHalf.cast3 | ok | FAIL: instantiated-type? | — |
| SingleToHalfImpl.cast3 | ok | FAIL: instantiated-type? | — |
| HalfToSingle.cast3 | ok | FAIL: instantiated-type? | — |
| HalfToSingleImpl.cast3 | ok | FAIL: instantiated-type? | — |
| SingleToDouble.cast3 | ok | FAIL: instantiated-type? | — |
| SingleToDoubleImpl.cast3 | ok | FAIL: instantiated-type? | — |
| DoubleToSingle.cast3 | ok | FAIL: instantiated-type? | — |
| DoubleToSingleImpl.cast3 | ok | FAIL: instantiated-type? | — |

### fp-fma-pipeline/

| File | Parse | Elaborate | Synth |
|------|-------|-----------|-------|
| FPFMATypes.cast3 | ok | FAIL: generic-interface-name | — |
| FPFMAUnpack.cast3 | ok | FAIL: generic-interface-name | — |
| FPFMAAlign.cast3 | FAIL: syntax error (`else`) | — | — |
| FPFMAMultiply.cast3 | ok | FAIL: generic-interface-name | — |
| FPFMAAdd.cast3 | ok | FAIL: generic-interface-name | — |
| FPFMANormalize.cast3 | ok | FAIL: generic-interface-name | — |
| FPFMARound.cast3 | ok | FAIL: generic-interface-name | — |
| FPFMAPack.cast3 | ok | FAIL: generic-interface-name | — |
| FPFMAPipeline.cast3 | ok | FAIL: generic-interface-name | — |

## Assessment

The FP pipeline designs are **not ready to elaborate or synthesize**.
The entire FP library depends on generics (parameterized interfaces
and modules), and the elaborator does not yet support them. This is
the critical-path item for the Month 1 milestone.

### Required work (in dependency order)

1. **Implement generic interface/module elaboration** — define
   `generic-interface-name` and related accessors; handle
   `(interface Name (params ...) body...)` declarations.
2. **Implement generic instantiation** — define `instantiated-type?`
   and handle `(interface-inst Name (args...))` nodes.
3. **Fix parser `else` handling** — 2 files use `else` in a context
   the parser rejects.
4. **Synthesis pass** — once elaboration works, test `--emit-sv`.
