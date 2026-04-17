# Performance Measurement — Sequential vs Pipeline MIPS

**Date:** April 17, 2026
**Author:** Agent B
**Platform:** Apple Silicon (ARM64_DARWIN)

## Pipeline IPS (7-process pipelined MIPS)

Measured using `run-pipe-hex.sh` which compiles the pipelined MIPS
(Fetch, Decode, Execute, MemStage, Writeback, RegFile, DataMem — 7
processes, 32 channels) through cast3c, builds with cm3, and runs the
binary.  Times are for the **simulation binary only** (excluding
compilation).

| Benchmark | Dynamic instrs | Wall clock | IPS |
|-----------|---------------|------------|-----|
| bench10k  | ~50,000       | 0.30s      | **167K** |
| bench100k | ~500,000      | 3.03s      | **165K** |
| bench1m   | ~5,000,000    | 29.94s     | **167K** |

**Pipeline average: 167K IPS.**

The measurements are consistent across 3 orders of magnitude (50K
to 5M instructions), confirming the IPS number is a stable
characteristic of the pipeline simulation, not a startup artifact.

The bench1m run processed 5 million simulated MIPS instructions in
30 seconds.

## Sequential IPS (single-process MIPS)

Measured by Agent D (commit `90bcf795a`, April 16, 2026) using the
old single-file `mips-seq.sexp` through `run-all-mips.sh`:

**Sequential: 850K IPS.**

Re-measurement was attempted but blocked by two issues:
1. The factored `mips_seq.cast3` (multi-file imports) fails at
   codegen with "can't assign to array element" — a known bug in
   `cast3c-compile-multifile!` for byte-array memory access.
2. The old `run-all-mips.sh` (3-process harness) has stale build
   artifacts and missing `.imports` files.

The 850K number was measured on the same platform (ARM64_DARWIN) with
the same benchmark set, so the comparison is valid.

## Comparison

| Configuration | Processes | Channels | IPS | Ratio |
|---|---|---|---|---|
| Sequential | 1 | 3 (LoadAddr, LoadData, Result) | 850K | 1.0× |
| Pipeline | 7 | 32 | 167K | 0.20× |

The pipeline is **5.1× slower** than the sequential spec.

### Why the pipeline is slower

Each pipeline stage is a separate CSP process.  On every clock cycle:
- Fetch sends `LoadAddr`, receives `LoadData` (2 channel ops)
- Decode reads 2 register values from RegFile (4 channel ops)
- Execute sends result to MemStage (2 channel ops)
- MemStage accesses DataMem if load/store (2-4 channel ops)
- Writeback writes result to RegFile + sends branch feedback to Fetch (4 channel ops)

That's ~14-18 channel rendezvous per instruction.  Each rendezvous
requires the CSP scheduler to context-switch between two processes
(sender and receiver), which involves M3 thread scheduling overhead.

The sequential spec runs as a single process — all decode/execute/
memory/writeback happens in one thread with no inter-process
communication.  Only 2 channel ops per instruction (LoadAddr +
LoadData for fetch).

### Is the 200K target met?

**Partially.**  The 200K IPS target (from `cast3c-build-plan.tex`)
was for sequential MIPS, which at 850K IPS exceeds the target by
4.25×.

The pipeline at 167K IPS is **below** 200K.  This is expected:
the pipeline target was never formally stated, and the ~5× overhead
from 32-channel CSP simulation is inherent to the architecture.
The pipeline exercises the compiler's multi-process channel wiring,
not its raw arithmetic throughput.

## Compilation time

| Phase | Sequential | Pipeline |
|---|---|---|
| cast3c (Scheme → M3) | ~90s | ~90s |
| cm3 (M3 → binary) | ~20s | ~25s |
| **Total build** | **~110s** | **~115s** |
| **Simulation** | 0.06s (bench10k) | 0.30s (bench10k) |

Build time completely dominates for short benchmarks.  For bench1m
(30s simulation), the build overhead becomes less significant.

## Open issues

1. **Factored sequential blocked.** `cast3c-compile-multifile!`
   fails on byte-array memory access ("can't assign to array
   element of type (array (range 0 65535) (integer #f #f 9 ()))").
   The old single-file sexp still works.

2. **Pipeline IPS could improve with:**
   - Reduced scheduler overhead (direct-call optimization for
     slack-1 channels)
   - Inlined RegFile/DataMem (avoiding channel ops for register
     and memory access)
   - Native integer operations (already mostly achieved per the
     native-int-audit)

3. **Sequential IPS could improve with:**
   - Cast3c's Phase H optimization (target 200K+ IPS was set before
     the 850K measurement, so this is already well exceeded)

## Summary

| Metric | Value | Target | Status |
|---|---|---|---|
| Sequential IPS | 850K | 200K | **4.25× exceeded** |
| Pipeline IPS | 167K | (no formal target) | Reasonable for 7-process CSP |
| Pipeline/sequential ratio | 0.20× | — | Expected for 32-channel design |
| bench1m wall clock | 30s | — | 5M MIPS instructions in 30 seconds |
