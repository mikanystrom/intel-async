# FP Adder Pipeline Synthesis Report

**Date**: 2026-04-14
**Author**: Agent D

## Sequential FP Adder — Marked-Graph Results

Source: `designs/fp/fp_add.cast3` (290 lines CHP)

### Marked-Graph Analysis

| Metric | Value |
|--------|-------|
| Places | 43 |
| Transitions | 19 |
| Arcs | 86 |
| Liveness | LIVE |

### Schedule vs Clock Period

| Target Clock | Retimed Cycles | SV Style | SV Lines | States |
|-------------|---------------|----------|----------|--------|
| — (FSM) | 7 | Per-statement FSM | 298 | 7 |
| T=3ns | 5 | FSM (multi-cycle) | 298 | 7 |
| T=5ns | 3 | FSM (multi-cycle) | 298 | 7 |
| T=10ns | 2 | FSM (multi-cycle) | 298 | 7 |
| T=20ns | **1** | **Combinational** | **36** | **0** |

### The T=20ns Combinational Output

```systemverilog
always_comb begin
  A_ready = Result_ready & Flags_ready;
  B_ready = Result_ready & Flags_ready;
  Mode_ready = Result_ready & Flags_ready;
  Result_valid = A_valid & B_valid & Mode_valid;
  Flags_valid = A_valid & B_valid & Mode_valid;
  Result_data = ...;  // full fadd computation
  Flags_data = ...;   // exception flags
end
```

36 lines. No FSM, no registers. All 19 transitions (3 receives,
2 sends, 14 assignments + selections) in one combinational cycle.

## 6-Stage Pipelined FP Adder — Status

Source: `designs/fp/pipeline/` (8 files)

### Elaboration: BLOCKED

The pipeline stages import `FPPipelineTypes` which defines record
types (stage_data, etc.). The elaborator's `build-interface-record`
fails on the record type definitions in the imported file. This is
a pre-existing elaboration limitation (record types in imported
interfaces), not a marked-graph issue.

### What WOULD Happen (Analysis)

If elaboration worked, each stage would produce:

| Stage | Receives | Sends | Expected MG Cycles |
|-------|----------|-------|-------------------|
| FPUnpack | 2 (A, B) | 1 (stage_data) | 1 (independent recvs) |
| FPAlign | 1 | 1 | 1 |
| FPAddMantissa | 1 | 1 | 1 |
| FPNormalize | 1 | 1 | 1 |
| FPRound | 2 (data, mode) | 1 | 1 (independent recvs) |
| FPPack | 1 | 2 (result, flags) | 1 |

Each stage would be 1-cycle combinational at T≥5ns (each is
simple recv→compute→send). The 6-stage pipeline would achieve
1 result per cycle throughput with 6 cycles of latency.

### Blocker

Issue: `build-interface-record` in `elaborate.scm` cannot handle
record-type declarations in imported interfaces. The record
`stage_data` has 12 fields (sign_a, exp_a, mant_a, ...) which
causes the interface builder to crash.

Fix needed: extend `build-interface-record` to handle `record-type`
declarations with `record ... end` syntax in imported files.

## Key Findings

1. **The sequential FP adder works end-to-end** through the
   marked-graph pipeline at all clock targets.

2. **The retiming trade-space is correct**: T=20ns → 1 cycle
   (combinational), T=10ns → 2 cycles, T=5ns → 3 cycles.
   The marked graph correctly identifies the minimum cycle
   count for each target.

3. **The 1-cycle combinational emitter works** on a real 290-line
   design: 36 lines of SV vs 298 lines for the FSM version.
   That's an 8× reduction in SV module size.

4. **The pipeline elaboration is blocked** on record-type handling
   in imported interfaces. This is issue #48 (new).

## Comparison: Sequential vs Pipeline (projected)

| Metric | Sequential (T=5ns) | Pipeline (projected) |
|--------|-------------------|---------------------|
| Latency | 3 cycles | 6 cycles |
| Throughput | 1/3 results/cycle | 1 result/cycle |
| SV modules | 1 | 7 (6 stages + top) |
| Total SV lines | 298 | ~250 (6 × ~36 + wiring) |
