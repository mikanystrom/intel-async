# CAST-3 Pipeline Performance Comparison — 2026-04-24

## Platform

Apple M3, single-threaded, ARM64_DARWIN, CM3 C backend.

## Benchmarks

| Benchmark | MIPS Instructions | Description |
|-----------|-------------------|-------------|
| count10k | ~90K | Tight loop counting to 10,000 |
| count100k | ~900K | Tight loop counting to 100,000 |

Source: `csp/mips/tests/count10k.c` — C-compiled via MIPS cross-compiler.

## Results (simulation time only, median of 3 runs)

### count10k

| Implementation | Events | Sim Time | Events/sec | IPS |
|----------------|--------|----------|------------|-----|
| Original FCSP pipeline (7-proc) | 3,421,387 | 0.43s | 7.96M | 209K |
| **Cast3c pipeline (9-proc)** | **5,042,087** | **0.72s** | **7.00M** | **125K** |
| Cast3c sequential (MipsSeq, 1-proc) | 450,189 | 0.09s | 5.00M | 1.00M |

### count100k

| Implementation | Events | Sim Time | Events/sec | IPS |
|----------------|--------|----------|------------|-----|
| Original FCSP pipeline (7-proc) | 34,201,501 | 4.26s | 8.03M | 211K |
| **Cast3c pipeline (9-proc)** | **50,402,255** | **7.29s** | **6.91M** | **123K** |
| Cast3c sequential (MipsSeq, 1-proc) | 4,500,204 | 0.92s | 4.89M | 978K |

## Analysis

### Cast3c Pipeline vs Original FCSP Pipeline

| Metric | Original (7-proc) | Cast3c (9-proc) | Ratio |
|--------|-------------------|-----------------|-------|
| Events (count10k) | 3.42M | 5.04M | 1.47x more |
| Time (count10k) | 0.43s | 0.72s | 1.67x slower |
| Events/sec | 7.96M | 7.00M | 0.88x |
| Events/instruction | 38.0 | 56.0 | 1.47x more |

The cast3c pipeline uses **47% more events** per MIPS instruction
(56 vs 38). This comes from:

1. **9 processes vs 7**: The cast3c pipeline adds Loader and
   ResultSink as separate processes. The original FCSP pipeline
   has Fetch load instructions directly from a file at startup
   (zero-event overhead for instruction fetch after initialization).

2. **Initial token overhead**: The cast3c Writeback sends 6
   initial tokens (wb_taken, wb_target, wb_halt, rf_wr_en,
   rf_wr_idx, rf_wr_val) to bootstrap the pipeline, adding
   events per instruction cycle.

3. **Channel protocol differences**: Cast3c uses typed channels
   (UInt32Chan, UInt1Chan) with explicit width conversions;
   the original uses raw Word.T channels.

### Scheduler Throughput

Both implementations achieve ~7-8M events/sec, confirming that
the scheduler (CspCompiledScheduler1) is the bottleneck, not
the process logic.

### Sequential Model

The cast3c sequential model (MipsSeq) achieves:
- **5x fewer events** than the original pipeline (450K vs 3.42M)
- **4.8x faster** wall-clock time (0.09s vs 0.43s)
- **~1M IPS** vs ~210K IPS

This is because the sequential model has zero inter-process channel
overhead — all pipeline stages execute in a single loop iteration.

### Comparison to Paper (minimips.tex Table 2)

| Metric | Paper | Our Original | Match? |
|--------|-------|-------------|--------|
| count10k events | 3.42M | 3,421,387 | ✓ exact |
| count10k time | 0.41s | 0.43s | ~5% slower |
| count100k events | 34.2M | 34,201,501 | ✓ exact |
| count100k time | 4.15s | 4.26s | ~3% slower |
| Events/sec | 8.3M | 7.96M | ~4% slower |

Small slowdown likely from different OS/chip revision.
