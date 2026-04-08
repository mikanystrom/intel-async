# Executive Summary — CAST-3 Project Status

Date: 2026-04-08
Source: validation-report.md, verification-status-2026-04-08.md

## What works

The parser handles the core CAST-3 language: 82 of 86 test files
pass (the 4 failures are known parser gaps with regression tests).
All 13 design files (GCD, SHA-256, FP converter, UART) parse
without errors.

The elaborator checks 7 of 19 semantic error categories: bits/nat
family mismatch, branded type distinction, enum cross-assignment,
subrange overflow, and subrange containment.  Basic extends/replace
works for single-file designs.

The Lean formalization compiles cleanly: `lake build` succeeds for
all three targets (Cast3, Cast3Examples, Cast3Proofs).  Thirty-six
example files are extracted from the test suite and all compile.

RTL synthesis produces SystemVerilog for 5 designs (Buffer,
Counter, Stage, GCD, SHA-256 Compress) with testbenches — 11 SV
files total.

## What is proved (T3, zero sorry)

Two designs have complete trust chains at T3 (mechanically
verified, zero sorry):

| Design | Proofs | Status |
|--------|--------|--------|
| Buffer | BufferRefinement, BufferInsertion | COMPLETE T3 |
| Pipeline | PipelineRefinement, StageRefinement | COMPLETE T3 |

Nine additional proof files are at T3: ElasticBuffer,
FPConvertSpec, GCDRefinement, Refinement, SHA256Refinement,
SHA256Spec, SlackElasticity.

Total: 11 of 13 proof files at T3.

## What is claimed but not fully proved (T2, has sorry)

| File | sorry count | Gap |
|------|-------------|-----|
| SlackElasticityReal.lean | 4 | General n-process case |
| NetworkSemantics.lean | 2 | Compositional framework |

These proofs compile and build without errors.  The sorry markers
represent stated-but-unproved lemmas.

## What doesn't work

**Multi-file import resolution.** The elaborator processes one
file at a time.  `import SHA256Types` does not find
`sha256_types.cast3`.  Every multi-file design is blocked: SHA-256
(3 files), FP converter (4 files), UART (3 files).  This is the
single biggest blocker.

**Twelve elaborator error checks are missing.** Duplicate
identifiers, undeclared names, import cycles, replacement port
compatibility, reveal validation, generic parameter kind checking,
encoding injectivity, impure-function-in-const, and channel/port
type checking in subcells — all parse correctly but produce no
error at elaboration time.

**Four parser gaps remain.** elab_if in extends/subcells,
bitsize/bytesize expressions, CHP elab loops, and elab_loop in
extends bodies.  Each has a regression test.

**GCD trust chain is broken.** The Lean CHP model has not been
extracted from gcd.cast3 (the designs/gcd/ version).
GCDRefinement.lean exists and is T3, but the chain from .cast3 to
Lean is incomplete.

**Counter has no proofs.** All artifacts exist (spec, Lean
extraction, SV, testbench) but no refinement proof has been
written.

## Numbers

| Metric | Value |
|--------|-------|
| Test files | 86 |
| Parse pass | 82 (0 fail, 4 xfail) |
| Design files | 13 (all parse) |
| Complete T3 trust chains | 2 (buffer, pipeline) |
| Broken trust chains | 2 (gcd, counter) |
| Lean proof files | 13 |
| Lean proofs at T3 | 11 |
| Lean proofs at T2 | 2 (6 sorry total) |
| Lean example files | 36 (all compile) |
| SystemVerilog files | 11 |
| Elaborator error coverage | 7/19 categories (37%) |
| Documentation pages | ~4500 lines LaTeX (manual + tutorial + comparison + examples) |
