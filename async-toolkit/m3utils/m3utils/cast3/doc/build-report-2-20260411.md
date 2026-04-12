# Front-End Build Report 2 — 2026-04-11

**Commit**: `9dafacae7` (housekeeping — recovery audit, .top setup)
**Branch**: `cast3-agent-c`
**Previous report**: `build-report-20260411.md` (commit `158fc415c`)

---

## Build Steps

| Step | Result | Time | Warnings | vs. Previous |
|------|--------|------|----------|-------------|
| Parser build | PASS | 59s | 3 (same) | No change |
| Elaborator load | PASS | <1s | 0 | Improved (extra-paren warning gone) |
| Interpreter load | PASS | <1s | 0 | No change |
| Lean build (82/82) | PASS | 4s | 7 sorry (MipsPipelineRefinement) | No change |
| Regression gate | PASS | 11s | 0 | Improvements (see below) |

## Regression Gate

```
| Category             | Baseline |  Previous | Current | Delta |
| Parser positive      |      106 |       107 |     109 | +2    |
| Ops parser           |       20 |        20 |      27 | +7    |
| MiniMIPS hex         |        7 |         7 |       7 | 0     |
| Design parse         |       47 |        50 |      51 | +1    |
```

All improvements, zero regressions.

Changes since previous report:
- Parser positive +2: new strap tests (`strap_basic`, `strap_bad_output`) now pass
- Ops parser +7: all 7 stale expected files were updated (ops_and, ops_band, ops_bnot, ops_bor, ops_bxor, ops_not, ops_or)
- Design parse +1: new `adder/ripple_carry.cast3` passes

## End-to-End Pipeline (Parse + Elaborate)

| Design | Parse | Elaborate | vs. Previous |
|--------|-------|-----------|-------------|
| uart/uart_tx.cast3 | PASS | PASS | Same |
| gcd/gcd.cast3 | PASS | PASS | Same |
| buf_pipeline/buf_pipeline.cast3 | PASS | PASS | Same |
| bundler/test_bundler.cast3 | PASS | PASS | Same |
| adder/ripple_carry.cast3 | PASS | PASS | New (strap demo) |
| minimips/mips_seq.cast3 | PASS | PASS | Same |
| sha256/sha256_top.cast3 | PASS | PASS | Same |
| counter/levels/counter_math.cast3 | PASS | — | New (substitute) |
| counter/levels/counter_bits.cast3 | PASS | — | New (substitute) |
| counter/abstractions/counter_abs.cast3 | PASS | — | New (substitute) |

Note: `counter/counter.cast3` does not exist. Counter files live
under `counter/levels/` and `counter/abstractions/`. All 3 parse.

## MiniMIPS Hex Tests

| Test | Output | vs. Previous |
|------|--------|-------------|
| trivial | `42[exit]` | Same |
| arith | `1574422015151[exit]` | Same |
| branch | `102099[exit]` | Same |
| loop | `15[exit]` | Same |
| jal | `7[exit]` | Same |
| memory | `42100[exit]` | Same |
| count10 | `0123456789[exit]` | Same |

7/7 pass. Total time: 8s (was 7s — within noise).

## Lean Library

82/82 modules built. 0 errors. 7 sorry warnings (all
MipsPipelineRefinement.lean). Same as previous report.

## Diff vs. Previous Report

| Metric | Previous (158fc415c) | Current (9dafacae7) | Delta |
|--------|---------------------|---------------------|-------|
| Parser positive | 107 | 109 | +2 |
| Ops parser | 20 | 27 | +7 |
| Design parse | 50 | 51 | +1 |
| MiniMIPS hex | 7 | 7 | 0 |
| Lean modules | 82 | 82 | 0 |
| Lean sorry warnings | 7 | 7 | 0 |
| E2E designs tested | 6 | 10 | +4 |

**Summary**: No regressions. 10 improvements across parser
positive tests (+2), ops tests (+7), and design parsing (+1).
The strap keyword and ops-tag fixes from Agents A and B are
reflected in the improved counts. All MIPS tests stable.
Lean library unchanged.

## Known Issues (carried forward)

1. Pipeline interpreter timeout (>120s for count10 pipeline) —
   alist performance, deferred.
2. Interpreter test harness (30/31 fail) — mscheme banner leak,
   `run-interp-tests.sh` needs output filtering fix.
3. MipsPipelineRefinement.lean — 8 sorry markers, requires
   Burch-Dill flushing proof (days of effort).
4. Compiled C hex programs (sort, count10k) — timeout due to
   interpreter throughput (~20 instr/s).
