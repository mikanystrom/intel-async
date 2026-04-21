# Design Pipeline Audit: Non-MIPS Designs

Date: April 20, 2026. Agent: B.

## Pipeline: parse → elaborate → adapter → cspc

### Floating Point (cast3/designs/fp/)

| File | Parse | Elaborate | Adapter | Note |
|------|-------|-----------|---------|------|
| FPTypes | OK | OK (0 proc) | — | Types-only interface |
| FPAdd | **FAIL** | — | — | `=` in CHP var-decl-init |
| FPMul | **FAIL** | — | — | Same |
| FPConvert | **FAIL** | — | — | Same |
| FPFMA | **FAIL** | — | — | Same |

All FP process files fail to parse: CHP var-decl-init uses
`=` instead of `:=`. The type-only interfaces parse fine.

### UART (cast3/designs/uart/)

| File | Parse | Elaborate | Adapter | Note |
|------|-------|-----------|---------|------|
| UartTypes | OK | OK (0 proc) | — | Types-only |
| UartTx | **FAIL** | — | — | `=` in CHP var-decl-init |

### SHA-256 (cast3/designs/sha256/)

| File | Parse | Elaborate | Adapter | Note |
|------|-------|-----------|---------|------|
| SHA256Types | OK | OK (0 proc) | — | Types-only |
| SHA256Top | **FAIL** | — | — | `=` in CHP var-decl-init |

### Counter (cast3/designs/counter/)

| File | Parse | Elaborate | Adapter | Note |
|------|-------|-----------|---------|------|
| CounterSpec | OK | OK (1 proc) | OK (1 cell) | Simple counter |
| CounterImpl | OK | OK (1 proc) | OK (1 cell) | Implementation |
| CounterAbs | **FAIL** | — | — | `abstraction` keyword |

### GCD (cast3/designs/gcd_levels/)

| File | Parse | Elaborate | Adapter | Note |
|------|-------|-----------|---------|------|
| GcdMath | OK | OK (1 proc) | OK (1 cell) | Math-level GCD |
| GcdBits | OK | OK (1 proc) | OK (1 cell) | Bits-level GCD |
| GcdAbs | **FAIL** | — | — | `abstraction` keyword |

### Bundler (cast3/designs/bundler/)

| File | Parse | Elaborate | Adapter | Note |
|------|-------|-----------|---------|------|
| WordToChunks | OK | OK (1 proc) | OK (1 cell) | Chunking |
| ChunksToWord | OK | OK (1 proc) | OK (1 cell) | Reassembly |
| WordChunksAbstraction | **FAIL** | — | — | `abstraction` keyword |

### CDC FIFO (cast3/designs/cdc/)

| File | Parse | Elaborate | Adapter | Note |
|------|-------|-----------|---------|------|
| CDCFifo | **FAIL** | — | — | `=` in CHP var-decl-init |

## Summary

| Status | Count | Files |
|--------|-------|-------|
| Full pipeline (parse+elab+adapt) | **9** | CounterSpec, CounterImpl, GcdMath, GcdBits, WordToChunks, ChunksToWord + 3 type-only |
| Parse fail: `=` vs `:=` | **7** | FPAdd, FPMul, FPConvert, FPFMA, UartTx, SHA256Top, CDCFifo |
| Parse fail: `abstraction` | **3** | CounterAbs, GcdAbs, WordChunksAbstraction |
| **Total files tested** | **19** | |

## Root Causes

### 1. CHP var-decl-init `=` vs `:=` (7 files)

The current parser grammar uses `T_ASSIGN` (`:=`) for CHP
variable initialization. These design files use `=`. This is
the same issue as the test files — the grammar was changed
but the design files weren't updated.

**Fix**: Change `=` to `:=` in CHP var declarations in all
7 design files.

### 2. `abstraction` keyword not in grammar (3 files)

The `abstraction` declaration (for multi-level refinement
with alpha/gamma functions) is not a production in the
current parser grammar. These files use it at module level.

**Fix**: Add `abstraction` production to the grammar, or
use a different syntax per the manual.

### 3. cspc compile! blocked (all files)

Even for files that pass through the adapter, cspc's
`compile!` fails at type analysis (channel width annotations
not produced by adapter). This was reported in
compile-path-audit-20260420.md.
