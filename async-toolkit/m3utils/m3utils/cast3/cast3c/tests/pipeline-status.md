# MIPS Pipeline Compile Status

**Date:** April 15, 2026
**Agent:** D

## Compile Pipeline: PASS

The 7-process pipelined MIPS compiles successfully through cast3c
and builds with cm3:

| Stage | Status | Processes |
|-------|--------|-----------|
| Parse (8 files) | PASS* | *with `-nat`/`-word` fix |
| Merge into flat-design | PASS | 18 types, 10 funcs, 42 consts, 8 processes |
| Topology extraction | PASS | 32 channels, 7 instances |
| cast3c compilation | PASS | All 7 stages generate M3 |
| cm3 build | PASS | 2.5MB simulation binary |

## Generated Files

7 process modules + topology module:
- m3__Fetch.m3
- m3__Decode.m3
- m3__Execute.m3
- m3__MemStage.m3
- m3__Writeback.m3
- m3__RegFile.m3
- m3__DataMem.m3
- MiniMipsPipeline.m3 (topology wiring with 32 channels)

## Runtime: BLOCKED

The binary runs but crashes with "array subscript out of range"
in Fetch.m3:293 — `imem[pc >> 2]`. The pc type is `word` (bits[32]),
so `pc >> 2` has range 0..2^30, but imem is only `array[0..4095]`.
cspc's interval arithmetic correctly infers this is out of range.

**Fix needed:** Either mask the index (`imem[(pc >> 2) & 0xFFF]`) or
declare pc with a narrower type in Fetch.  The original csp/mips/
design may have this mask; the cast3 port dropped it.

## Topology Fixes

Added support for `new-instance` S-expression format in
cast3c-extract-topology:
- `(instance "name" type (actuals ...) (bindings ...))` — original
- `(new-instance "name" type (bindings ...))` — CAST-3 parser format

The bindings clause is at different positions in each format.

## IPS Measurement: NOT MEASURED

Cannot measure IPS until the array bounds issue is fixed.  The
pipeline would need either:
1. Source-level fix to mask instruction memory index
2. Runtime: disable the array bounds check (via `-X RTBOUNDS=FALSE`
   or similar cm3 option)

## Comparison Target

Sequential MIPS: **850K IPS** (4× over 200K target).
Pipeline MIPS: untested due to runtime crash.
