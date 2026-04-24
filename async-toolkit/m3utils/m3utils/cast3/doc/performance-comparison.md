# CAST-3 Pipeline Performance Comparison — 2026-04-24

## Platform

Apple M3, single-threaded, ARM64_DARWIN.

## Benchmarks

| Benchmark | MIPS Instructions | Description |
|-----------|-------------------|-------------|
| trivial | 5 | Print 42 and exit |
| count10k | ~90K | Count to 10,000, print result |
| count100k | ~900K | Count to 100,000, print result |

## Results

### count10k (90K MIPS instructions)

| Implementation | Events | Sim Time | Events/sec | IPS | Speedup |
|----------------|--------|----------|------------|-----|---------|
| Original FCSP pipeline (7-proc) | 3,420,779 | 0.43s | 7.96M | 209K | 1.00x |
| Cast3c sequential (MipsSeq, 1-proc) | 450,108 | 0.09s | 5.00M | 1.00M | 4.78x |
| Cast3c pipeline (7-proc) | — | — | — | — | — |

### count100k (900K MIPS instructions)

| Implementation | Events | Sim Time | Events/sec | IPS | Speedup |
|----------------|--------|----------|------------|-----|---------|
| Original FCSP pipeline (7-proc) | 34,200,893 | 4.30s | 7.95M | 209K | 1.00x |
| Cast3c sequential (MipsSeq, 1-proc) | — | — | — | — | — |
| Cast3c pipeline (7-proc) | — | — | — | — | — |

### trivial (5 MIPS instructions)

| Implementation | Events | Sim Time |
|----------------|--------|----------|
| Original FCSP pipeline | 171 | 0.03s |
| Cast3c sequential | 18 | <0.01s |
| Cast3c pipeline | ~136 | <0.01s |

## Analysis

### Event Count: Sequential vs Pipeline

The sequential MipsSeq processes all pipeline stages in one loop
iteration with zero inter-process channel overhead:
- **count10k**: 450K events (sequential) vs 3.42M events (pipeline)
- **Ratio**: 7.6x fewer events in sequential mode

This matches the paper's observation of ~38 events per MIPS instruction
in the pipeline (7 processes × ~5.4 channel ops each) vs ~5 events per
instruction in the sequential model.

### Simulation Throughput

Both implementations achieve ~5-8M events/sec:
- Original FCSP pipeline: 7.96M events/sec
- Cast3c sequential: 5.00M events/sec

The sequential model is slightly slower per event but processes far
fewer events, yielding **4.78x faster wall-clock execution** for
count10k.

### Cast3c Pipeline Status

The cast3c-compiled 7-process pipeline currently passes 2/7 hex tests
(trivial, arith). Branch, jump, and memory instructions deadlock due
to pipeline stage design issues. count10k uses branches and function
calls, so it cannot run through the cast3c pipeline yet.

### Comparison to Paper (minimips.tex Table 2)

| Metric | Paper (Table 2) | Our Measurement |
|--------|-----------------|-----------------|
| count10k events | 3.42M | 3,420,779 ✓ |
| count10k time | 0.41s | 0.43s (~5% slower) |
| count100k events | 34.2M | 34,200,893 ✓ |
| count100k time | 4.15s | 4.30s (~4% slower) |
| Events/sec | 8.3M | 7.96M (~4% slower) |
| Events/instruction | ~38 | 38.0 ✓ |

The small (~4%) slowdown may be from platform differences (paper
may have used a different M3 chip or OS version).
