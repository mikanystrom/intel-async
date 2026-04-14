# Performance Baseline

**Date**: April 14, 2026
**Author**: Agent D
**Machine**: Apple M4 Pro, 24 GB RAM, macOS Darwin 25.4.0
**Tools**: CM3 (ARM64_DARWIN), mscheme, Lean 4.16.0, Verilator 5.028

## Summary

| Category | Items | Total Time |
|----------|-------|------------|
| Parser build | 1 | 2.8s |
| Parse all tests (277 files) | 277 | 1.7s |
| Parse all designs (100 files) | 100 | 0.7s |
| Elaboration (8 designs) | 8 | 2.3s |
| Interpreter (7 hex tests) | 7 | 7.9s |
| Lean build (clean, 96 files) | 96 | 2.6s |
| Synthesis (6 designs) | 6 | 1.5s |
| Verilator lint (143 SV files) | 143 | 10.0s |
| Full regression suite | 247 pass | 9.6s |

## 1. Parser Build

```
cd cast3/parse/src && cm3 -override
```

| Operation | Real | User | Sys |
|-----------|------|------|-----|
| Parser build (incremental, 1 file changed) | 2.75s | 2.09s | 0.37s |

Note: This is an incremental build with one source file dirty.
A clean build would take longer (full lex/yacc + compile + link).

## 2. Parse Timing

| Corpus | Files | Real |
|--------|-------|------|
| All test files (`cast3/tests/*.cast3`) | 277 | 1.71s |
| All design files (`cast3/designs/**/*.cast3`) | 100 | 0.74s |

Per-file parse time: ~6ms average.

## 3. Elaboration

```
mscheme -e '(load "types.scm") (load "env.scm") (load "generics.scm")
            (load "elaborate.scm") (elaborate-from-file "..." "/dev/null")'
```

| Design | Lines | Real | User | Notes |
|--------|-------|------|------|-------|
| Buffer (buf_pipeline) | ~30 | 0.12s | 0.08s | Single process |
| Counter (level1) | ~40 | 0.06s | 0.05s | Single process |
| GCD | ~50 | 0.08s | 0.07s | Two nested loops |
| CDC FIFO | ~93 | 0.09s | 0.08s | Gray-code pointers |
| FP adder (sequential) | ~290 | 0.28s | 0.27s | Large expressions |
| FP multiply (sequential) | ~200 | 0.24s | 0.23s | Blocked at parse (xor) |
| SHA-256 top | ~180 | 0.77s | 0.33s | Multi-process |
| MIPS sequential | ~600 | 0.65s | 0.62s | Largest single-file design |

Multi-file elaboration:

| Design | Files | Processes | Real |
|--------|-------|-----------|------|
| MIPS pipeline (8-file) | 8 | 15 | 0.57s |

Elaboration scales roughly linearly with design size.
The 0.05s baseline is mscheme startup + module loading.

## 4. Interpreter (MiniMIPS)

```
bash cast3/scripts/run-minimips-test.sh <test>
```

Times include parse + elaborate + interpret (end-to-end).

| Test | Instructions | Real | User | Notes |
|------|-------------|------|------|-------|
| trivial.hex | ~5 | 0.76s | 0.65s | Store + exit |
| jal.hex | ~10 | 0.83s | 0.75s | Jump and link |
| arith.hex | ~20 | 1.20s | 1.11s | ADD/SUB/AND/OR |
| branch.hex | ~15 | 0.94s | 0.87s | BEQ/BNE |
| memory.hex | ~15 | 0.89s | 0.80s | LW/SW |
| loop.hex | ~50 | 1.24s | 1.14s | Counted loop |
| count10.hex | ~100 | 2.08s | 1.97s | Count to 10 |
| sort.hex | ~5000+ | 25m 8s | 1492s | Bubble sort, CPU-bound |
| count10k.hex | ~50000+ | 24m 19s | 1454s | Count to 10000, CPU-bound |

Interpretation overhead: ~0.65s baseline (parse + elaborate + mscheme startup).
Per-instruction cost: ~10ms for simple instructions.
Large programs (sort, count10k) take 25 minutes — the interpreter is
not optimized for tight loops with thousands of iterations.

## 5. Lean Build

```
cd cast3/formal && lake build
```

| Build Type | Targets | Files | Real |
|------------|---------|-------|------|
| Clean build | 5 libs | 96 .lean | 2.65s |
| Cached (no changes) | 5 libs | 96 .lean | 1.17s |

Lean build targets: Cast3, Cast3Examples, Cast3RTLExamples, Cast3Generated, Cast3Proofs.

Sorry count: 6 warnings (FPAdd, FPMul pipeline placeholders).

## 6. Marked-Graph Analysis + Synthesis

```
mscheme -e '(load "types.scm") ... (load "marked-graph.scm") (load "synth-rtl.scm")
            (synth-from-elaborated flat output-dir)'
```

Times include elaboration + MG build + schedule + SV emission.

| Design | MG Cycles | Real | User | Notes |
|--------|----------|------|------|-------|
| Buffer | 1 | 0.18s | 0.12s | Combinational |
| Counter | 1 | 0.09s | 0.07s | Single FSM |
| GCD | 2+ | 0.12s | 0.11s | Loop + guard |
| CDC FIFO | 2+ | 0.13s | 0.12s | Multi-domain |
| FP adder | 1 (T=20) | 0.31s | 0.30s | Large combinational |
| MIPS sequential | 2+ | 0.68s | 0.66s | Multi-cycle FSM |

Synthesis overhead above elaboration: ~0.05s (MG build + schedule + SV emit).

## 7. Verilator Lint

```
for f in cast3/tests/synth/*.sv; do verilator --lint-only "$f"; done
```

| Corpus | Files | Pass | Fail | Real |
|--------|-------|------|------|------|
| All generated SV | 143 | 58 | 85 | 10.0s |

Per-file Verilator lint: ~70ms average.
85 failures are from the older per-statement emitter (known issues:
duplicate registers, missing defaults, width mismatches).

## 8. Full Regression Suite

```
bash cast3/scripts/run-all-tests.sh
```

| Suite | Pass | Fail | Skip | Time |
|-------|------|------|------|------|
| parser_positive | 113 | 1 | 0 | 3s |
| parser_error | 7 | 0 | 70 | 1s |
| ops | 27 | 0 | 0 | 1s |
| mips_hex | 7 | 0 | 0 | 10s |
| design_parse | 90 | 2 | 0 | 1s |
| multifile | 2 | 0 | 5 | 1s |
| lean_build | 1 | 0 | 0 | 4s |
| **TOTAL** | **247** | **3** | **75** | **21s** |

Wall-clock time: 9.6s (parallel execution).
CPU time: 25.8s (18.7s user + 7.1s sys).

Known failures (pre-existing, not regressions):
- parser_positive: `wchb_prs`
- design_parse: `fp/fp_mul_test.cast3`, `uart/uart_types.cast3`

## Bottlenecks and Observations

1. **mscheme startup dominates small designs**: The 0.05s module-loading
   overhead is significant when the actual work takes <0.01s (counter, buffer).

2. **Interpreter is slow on large programs**: The CHP interpreter does
   not optimize tight loops. count10k (~50k instructions) exceeds 60s.
   This is expected — the interpreter is for functional verification of
   small test vectors, not performance simulation.

3. **Verilator lint is I/O-bound**: 143 files in 10s = 70ms/file, mostly
   process spawn overhead. Could be parallelized.

4. **Lean build is fast**: 96 files in 2.6s (clean) demonstrates that
   the proof infrastructure is lightweight.

5. **Elaboration scales linearly**: MIPS seq (600 lines, 0.65s) is ~10x
   buffer (30 lines, 0.06s after startup subtraction).

6. **Synthesis adds minimal overhead**: The marked-graph build, schedule,
   and SV emission add ~0.05s above elaboration for all tested designs.

## How to Use This Baseline

To detect regressions, compare against these numbers with a 2x tolerance:

| Operation | Baseline | Regression Threshold |
|-----------|----------|---------------------|
| Parser build | 2.8s | >6s |
| Elaborate buffer | 0.12s | >0.25s |
| Elaborate MIPS seq | 0.65s | >1.3s |
| Interpret trivial.hex | 0.76s | >1.5s |
| Lean clean build | 2.6s | >5.2s |
| Synth buffer | 0.18s | >0.36s |
| Full regression | 9.6s | >20s |
