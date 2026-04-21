# Design Pipeline Test — April 20, 2026

Test all non-MIPS designs through parse → elaborate.

## Summary

| Stage | Pass | Fail | Total |
|-------|------|------|-------|
| Parse | 39 | 21 | 60 |
| Elaborate (of parsed) | 15 + 8 empty | 16 | 39 |

## Parse Results

### Passed (39/60)

All type-only interfaces, instantiation files, test harnesses, and
many implementation modules parse successfully.

### Failed (21/60)

All failures are the expression-after-operator parser bug
(documented in cast3/tests/ch11-process/CONTRADICTIONS.md):

| File | Error | Cause |
|------|-------|-------|
| fp/FPAdd.cast3 | `[` | guard expression |
| fp/FPAddGeneric.cast3 | `[` | guard expression |
| fp/FPAddIntf.cast3 | `end` | cascading from expression |
| fp/FPConvert.cast3 | `:` | expression in type |
| fp/FPConvertImpl.cast3 | `:` | expression |
| fp/FPFMA.cast3 | `->` | guard arrow after expression |
| fp/FPMul.cast3 | `var` | cascading |
| fp/FPMulIntf.cast3 | `#[` | simple-if expression |
| fp/pipeline/FPAlign.cast3 | `end` | cascading |
| fp/pipeline/FPFMAAlign.cast3 | `]` | expression |
| fp/pipeline/FPFMAMultiply.cast3 | `end` | cascading |
| fp/pipeline/FPFMAPack.cast3 | `end` | cascading |
| fp/pipeline/FPFMAUnpack.cast3 | `end` | cascading |
| fp/pipeline/FPMulMultiply.cast3 | `end` | cascading |
| fp/pipeline/FPMulPack.cast3 | `end` | cascading |
| fp/pipeline/FPMulUnpack.cast3 | `end` | cascading |
| fp/pipeline/FPNormalize.cast3 | `end` | cascading |
| fp/pipeline/FPPack.cast3 | `end` | cascading |
| fp/pipeline/FPUnpack.cast3 | `end` | cascading |
| sha256/SHA256Top.cast3 | `}` | expression |
| bundler/WordChunksAbstraction.cast3 | `abstraction` | removed feature |

## Elaboration Results

### Successfully Elaborated with Processes (15/39)

| Design | Processes | Notes |
|--------|-----------|-------|
| fp/FPConvertTb.cast3 | 1 | Test harness |
| fp/pipeline/FPFMAAdd.cast3 | 1 | Pipeline stage |
| fp/pipeline/FPFMANormalize.cast3 | 1 | Pipeline stage |
| fp/pipeline/FPFMARound.cast3 | 1 | Pipeline stage |
| fp/pipeline/FPMulNormalize.cast3 | 1 | Pipeline stage |
| fp/pipeline/FPMulRound.cast3 | 1 | Pipeline stage |
| fp/pipeline/FPRound.cast3 | 1 | Pipeline stage |
| uart/UartTxTb.cast3 | 1 | Test harness |
| sha256/SHA256Compress.cast3 | 1 | Core compression |
| counter/levels/CounterImpl.cast3 | 1 | Implementation |
| counter/levels/CounterSpec.cast3 | 1 | Specification |
| gcd_levels/GcdBits.cast3 | 1 | Bit-level GCD |
| gcd_levels/GcdMath.cast3 | 1 | Math-level GCD |
| bundler/ChunksToWord.cast3 | 1 | Chunk assembly |
| bundler/WordToChunks.cast3 | 1 | Word splitting |
| cdc/CDCFifo.cast3 | 1 | CDC FIFO |

### Elaborated as Empty (no processes — interface-only files) (8/39)

FPTypes, HP/DP/SP=FPTypes, FPPipelineTypes, FPFMATypes,
UartTypes, SHA256Types

### Elaboration Failures (16/39)

| Design | Error | Category |
|--------|-------|----------|
| fp/FPAddTest.cast3 | parse failed for imported file | Multi-file import: FPAddGeneric fails to parse |
| fp/FPFMATest.cast3 | sending int on port bits[32] would truncate | Type mismatch: int literal vs bits |
| fp/FPMulTest.cast3 | sending int on port bits[32] would truncate | Type mismatch: int literal vs bits |
| fp/pipeline/FPAddMantissa.cast3 | undeclared identifier 'g_a_ge_b' | Name resolution: shorthand not in scope |
| fp/pipeline/FPAddPipeline.cast3 | undeclared channel 'Out' in send | Port binding: subcells port not resolved |
| fp/pipeline/FPFMAPipeline.cast3 | undeclared channel 'Out' in send | Port binding: subcells port not resolved |
| fp/pipeline/FPMulPipeline.cast3 | undeclared channel 'Out' in send | Port binding: subcells port not resolved |
| uart/UartTx.cast3 | sending int on port bits[1] would truncate | Type mismatch: int literal vs bits[1] |
| bundler/BundlerTest.cast3 | undeclared channel 'Out' in send | Port binding: subcells port not resolved |
| adder/BitSlice.cast3 | value type int not compatible with port bool | Type mismatch: int vs bool |
| buf_pipeline/BufPipeline.cast3 | (empty — 0 processes) | Subcells-only, no CHP |

### Error Categories

1. **Expression parser bug** (21 parse failures): Expressions
   after `:=`, `!`, in guards, etc. are limited to primary/postfix.
   Blocks the majority of implementation modules.

2. **Type mismatch — int literal vs bits** (4 elab failures):
   The type checker rejects sending integer literals on `bits[W]`
   ports.  The manual says integer types are mutually assignable
   (§4.4), so this may be an over-strict type check.

3. **Port binding — subcells port not resolved** (4 elab failures):
   Pipeline modules that use subcells can't find their output port
   `Out` — the port is in the interface's process type but the
   elaborator doesn't bring it into scope inside subcells blocks.

4. **Multi-file import — imported file fails to parse** (1):
   FPAddTest imports FPAddGeneric which fails to parse due to the
   expression bug.

5. **Name resolution** (1): FPAddMantissa references `g_a_ge_b`
   which appears to be a shorthand name not in the current scope.

## Pipeline Readiness by Design

| Design | Parse | Elab | Ready |
|--------|-------|------|-------|
| Counter | ✓ | ✓ (2 processes) | **YES** |
| GCD | ✓ | ✓ (2 processes) | **YES** |
| CDC FIFO | ✓ | ✓ (1 process) | **YES** |
| SHA-256 Compress | ✓ | ✓ (1 process) | **YES** |
| Bundler (chunks) | ✓ | ✓ (2 processes) | **YES** |
| FP pipeline stages | ✓ | ✓ (7 processes) | **YES** |
| UART Tx | ✓ | type error | needs fix |
| FP top-level | parse fail | — | needs parser fix |
| FP pipelines | parse/elab fail | — | needs parser + port fix |
| SHA-256 Top | parse fail | — | needs parser fix |
| Bundler Test | ✓ | port error | needs fix |
