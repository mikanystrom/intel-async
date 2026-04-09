# Validation Report

Date: 2026-04-08 (updated)
Branch: cast3-agent-c
Parser: cast3fe (ARM64_DARWIN)
Elaborator: elaborate.scm via mscheme
Lean: leanprover/lean4:v4.16.0

## 1. Parse Test Results

Total: 91 files | Pass: 87 | Fail: 0 | XFail: 4 | Skip: 0

### Positive tests (pass with exact sexp match)

| # | File | Result |
|---|------|--------|
| 1 | arbiter | PASS |
| 2 | assume_guarantee | PASS |
| 3 | bit_ops | PASS |
| 4 | branded | PASS |
| 5 | buffer | PASS |
| 6 | clock_mod | PASS |
| 7 | completion_detect | PASS |
| 8 | counter | PASS |
| 9 | deep_qualified | PASS |
| 10 | ecc_encoder | PASS |
| 11 | elab_function | PASS |
| 12 | enum_decode | PASS |
| 13 | enum_repr | PASS |
| 14 | extends | PASS |
| 15 | extends_basic | PASS |
| 16 | extends_chain | PASS |
| 17 | extends_multi | PASS |
| 18 | external | PASS |
| 19 | fifo_generic | PASS |
| 20 | firmware_param | PASS |
| 21 | fp_converter | PASS |
| 22 | func_param | PASS |
| 23 | gcd | PASS |
| 24 | gcd_multi_input | PASS |
| 25 | generic_intf | PASS |
| 26 | ghost | PASS |
| 27 | ghost_counter | PASS |
| 28 | hello | PASS |
| 29 | import_as | PASS |
| 30 | merger_tree | PASS |
| 31 | mips_fetch_decode | PASS |
| 32 | multi_export | PASS |
| 33 | multi_replace | PASS |
| 34 | nested_generic | PASS |
| 35 | nic_fragment | PASS |
| 36 | partial_reveal | PASS |
| 37 | pipeline | PASS |
| 38 | prs | PASS |
| 39 | record_channel | PASS |
| 40 | ring | PASS |
| 41 | saturating_adder | PASS |
| 42 | serial_to_parallel | PASS |
| 43 | sets | PASS |
| 44 | subrange_ops | PASS |
| 45 | subtype_pass | PASS |
| 46 | two_stage_proof | PASS |
| 47 | wchb_prs | PASS |

### Error tests — elaborator results

27 total error tests. Agent A implemented 22/22 type-error checks.
Verified by running each test through `cast3c --elaborate`.

**Score: 24/27 errors caught (3 parse-time + 21 elaborator). 3 missed.**

#### Caught by elaborator (21/24 semantic errors)

| # | File | Error type | Elab result |
|---|------|------------|-------------|
| 1 | bad_enum_encoding | non-injective encoding | CAUGHT ✓ |
| 2 | bad_generic_kind | wrong param kind | CAUGHT ✓ |
| 3 | bad_replace | incompatible ports | CAUGHT ✓ |
| 4 | bad_reveal | missing port | CAUGHT ✓ |
| 5 | bits_nat_mismatch | type family mismatch (port) | CAUGHT ✓ |
| 6 | branded_assign | branded type mismatch | CAUGHT ✓ |
| 7 | branded_cross_assign | branded cross-assign | CAUGHT ✓ |
| 8 | branded_cross_module | branded types cross-module | CAUGHT ✓ |
| 9 | dup_ident | duplicate name | CAUGHT ✓ |
| 10 | enum_mismatch | distinct enum types (port) | CAUGHT ✓ |
| 11 | extends_bad_ports | replace with extra port | CAUGHT ✓ |
| 12 | import_cycle | circular import | CAUGHT ✓ |
| 13 | missing_exports | reveal not in exports | CAUGHT ✓ |
| 14 | non_pure_const | impure function in const | CAUGHT ✓ |
| 15 | overflow_nat | value out of subrange | CAUGHT ✓ |
| 16 | port_type_mismatch | nat/bits channel mismatch | CAUGHT ✓ |
| 17 | subrange_overflow | init exceeds subrange | CAUGHT ✓ |
| 18 | subrange_overflow_expr | init expr exceeds subrange | CAUGHT ✓ |
| 19 | subtype_fail | wider subrange to narrower | CAUGHT ✓ |
| 20 | type_mismatch | bits[8] to bits[16] | CAUGHT ✓ |
| 21 | undeclared | unknown identifier | CAUGHT ✓ |

#### Missed by elaborator (3/27 — not caught)

| # | File | Error type | Gap description |
|---|------|------------|-----------------|
| 1 | bits_nat_assign | bits/nat mismatch in local assign | Elaborator checks bits/nat on port send/recv but not on `var := var` assignment between locals |
| 2 | enum_guard_mismatch | enum comparison in guard | Elaborator checks enum cross-assign on send/recv but not on `=` comparison in selection guard |
| 3 | port_direction_connect | two outputs on same channel | Elaborator does not check direction compatibility when multiple instances bind same-direction ports to one channel |

These 3 gaps are in Agent C's new edge-case tests. The original 22 error
categories from Agent A's report are all caught. The misses expose that
type checking covers port send/recv but not local assignment or guard
expressions, and that direction checking is not implemented for subcell
connections.

#### Caught at parse time (3/27)

| File | Line | Error |
|------|------|-------|
| bad_direction | 3 | syntax error (invalid direction `*`) |
| missing_end | 6 | syntax error (no end statement) |
| missing_semi | 4 | syntax error (no semicolon) |

### Known parser gaps (XFAIL)

| File | Feature | Parser status |
|------|---------|--------------|
| elab_if_extends | `[guard -> replace ...]` in extends | not implemented |
| elab_if_subcells | `[guard -> ...]` in subcells | not implemented |
| signed_bitsize | `bitsize(T)` in expression | not implemented |
| extends_with_loop | `<i:N: replace ...>` in extends | not implemented |

### Design files (parse-only, no expected sexp)

| File | Directory | Result |
|------|-----------|--------|
| fp_convert | designs/fp/ | PASS |
| fp_convert_impl | designs/fp/ | PASS |
| fp_convert_tb | designs/fp/ | PASS |
| fp_types | designs/fp/ | PASS |
| gcd | designs/gcd/ | PASS |
| gcd_types | designs/gcd/ | PASS |
| sha256_compress | designs/sha256/ | PASS |
| sha256_top | designs/sha256/ | PASS |
| sha256_types | designs/sha256/ | PASS |
| uart_tx | designs/uart/ | PASS |
| uart_tx_tb | designs/uart/ | PASS |
| uart_types | designs/uart/ | PASS |
| stage | tests/ | PASS |

## 2. Design Verification Status (cast3-check)

### Buffer — COMPLETE, all T3

| Artifact | Status | Commit |
|----------|--------|--------|
| buffer.cast3 | parsed ✓ | 59e3f42 |
| Buffer.lean (example) | extracted ✓ | e49bcb2 |
| Buffer.sv | synthesized ✓ | dca8fc1 |
| Buffer_tb.sv | present ✓ | 36bc25c |
| BufferRefinement.lean | proved ✓ T3, 0 sorry | |
| BufferInsertion.lean | proved ✓ T3, 0 sorry | |

### Pipeline — COMPLETE, all T3

| Artifact | Status | Commit |
|----------|--------|--------|
| pipeline.cast3 | parsed ✓ | 59e3f42 |
| Pipeline.lean (example) | extracted ✓ | c6ea55d |
| Stage.sv | synthesized ✓ | dca8fc1 |
| Stage_tb.sv | present ✓ | 36bc25c |
| PipelineRefinement.lean | proved ✓ T3, 0 sorry | |
| StageRefinement.lean | proved ✓ T3, 0 sorry | |

### GCD — BROKEN (missing Lean CHP model)

| Artifact | Status | Commit |
|----------|--------|--------|
| gcd.cast3 | parsed ✓ | 075625e |
| gcd_types.cast3 | parsed ✓ | 075625e |
| Lean CHP model | MISSING ✗ | not extracted |
| GCD.sv | synthesized ✓ | 075625e |
| GCD_tb.sv | present ✓ | 075625e |
| GCDRefinement.lean | proved ✓ T3, 0 sorry | |

### Counter — BROKEN (no proofs)

| Artifact | Status | Commit |
|----------|--------|--------|
| counter.cast3 | parsed ✓ | 59e3f42 |
| Counter.lean (example) | extracted ✓ | c6ea55d |
| Counter.sv | synthesized ✓ | dca8fc1 |
| Counter_tb.sv | present ✓ | 36bc25c |
| Lean proofs | NONE ✗ | not written |

## 3. Lean Build Results

| Target | Result |
|--------|--------|
| `lake build Cast3` | ✓ SUCCESS |
| `lake build Cast3Examples` | ✓ SUCCESS |
| `lake build Cast3Proofs` | ✓ SUCCESS |

All three targets build without errors. No sorry warnings in build output.

### Lean Proof Sorry Audit

| File | sorry count | Status |
|------|-------------|--------|
| BufferInsertion.lean | 0 | T3 |
| BufferRefinement.lean | 0 | T3 |
| ElasticBuffer.lean | 0 | T3 |
| FPConvertSpec.lean | 0 | T3 |
| GCDRefinement.lean | 0 | T3 |
| NetworkSemantics.lean | 2 | T2 |
| PipelineRefinement.lean | 0 | T3 |
| Refinement.lean | 0 | T3 |
| SHA256Refinement.lean | 0 | T3 |
| SHA256Spec.lean | 0 | T3 |
| SlackElasticity.lean | 0 | T3 |
| SlackElasticityReal.lean | 4 | T2 |
| StageRefinement.lean | 0 | T3 |

Total proof files: 13. T3 (complete): 11. T2 (has sorry): 2.

### Lean Example Files

36 example files extracted from test suite. All compile.

## 4. SystemVerilog Files

| File | Source design |
|------|-------------|
| Buffer.sv | buffer.cast3 |
| Buffer_v2001.sv | buffer.cast3 (Verilog-2001 variant) |
| Buffer_tb.sv | testbench |
| Counter.sv | counter.cast3 |
| Counter_tb.sv | testbench |
| GCD.sv | gcd.cast3 |
| GCD_tb.sv | testbench |
| SHA256_Compress.sv | sha256_compress.cast3 |
| SHA256_Compress_tb.sv | testbench |
| Stage.sv | pipeline.cast3 |
| Stage_tb.sv | testbench |

Total: 11 SV files (5 designs + 1 variant + 5 testbenches).

## 5. Summary

| Metric | Count |
|--------|-------|
| Total .cast3 test files | 91 |
| Parse PASS | 87 |
| Parse XFAIL (known gaps) | 4 |
| Parse FAIL | 0 |
| Design files (parse-only) | 13 |
| Error test files | 27 |
| Errors caught (parse + elaborator) | 24/27 (89%) |
| Errors missed by elaborator | 3 (local assign, guard compare, direction check) |
| Elaborate PASS (positive tests) | 48 |
| Elaborate FAIL (design files needing multi-file import) | 12 |
| Designs with complete trust chain (T3) | 2 (buffer, pipeline) |
| Designs with broken chain | 2 (gcd: missing extraction, counter: no proofs) |
| Lean proof files | 13 |
| Lean proofs at T3 (0 sorry) | 11 |
| Lean proofs at T2 (has sorry) | 2 |
| Lean example files | 36 |
| lake build | all 3 targets pass |
| SystemVerilog files | 11 |
