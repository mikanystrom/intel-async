# Front-End Build Report — 2026-04-11

**Commit**: `158fc415c` (Merge cast3dev/cast3-agent-a into csp-decomposition)
**Branch**: `cast3-agent-c`
**Purpose**: Verify toolchain consistency after Agent B's port-keyword integration

---

## Build Steps

| Step | Result | Time | Warnings |
|------|--------|------|----------|
| Parser build (`cm3 -override`) | PASS | 57s | 3 (1 unused `ExpandPorts`, 2 pre-existing exception) |
| Elaborator load (mscheme) | PASS | <1s | 1 (extra `)` at elaborate.scm:2067, pre-existing) |
| Interpreter load (mscheme) | PASS | 1s | 0 |
| Regression gate | PASS | 9s | 0 |

**Parser build note**: Requires `.top` file in `cast3/parse/src/`
(copied from repo root). Without it, `cm3 -override` fails with
"unable to open .top for reading." The `ExpandPorts` function is
now unused after port-keyword integration replaced it with
`ExpandPortGroup`; harmless warning.

**Elaborator warning**: Extra `)` at `elaborate.scm:2067`. This
is a pre-existing issue in the Scheme source — mscheme tolerates
it but warns. Not related to port-keyword changes.

## Regression Gate

```
| Category             | Baseline |  Current | Status |
| Parser positive      |      106 |      107 | OK (improvement) |
| Ops parser           |       20 |       20 | OK |
| MiniMIPS hex         |        7 |        7 | OK |
| Design parse         |       47 |       50 | OK (improvement) |
```

Improvements:
- `port_array.cast3` now passes (port-array syntax in grammar)
- 3 bundler designs now parse (port-array syntax in grammar)

No regressions.

## End-to-End Pipeline (Parse + Elaborate)

| Design | Parse | Elaborate |
|--------|-------|-----------|
| `uart/uart_tx.cast3` | PASS | PASS |
| `gcd/gcd.cast3` | PASS | PASS |
| `minimips/mips_seq.cast3` | PASS | PASS |
| `minimips/pipeline/minimips_pipeline_top.cast3` | PASS | PASS |
| `bundler/test_bundler.cast3` | PASS | PASS |
| `bundler/word_to_chunks.cast3` | PASS | PASS |

All 6 representative designs parse and elaborate without error.

## MiniMIPS Hex Tests

| Test | Output | Status |
|------|--------|--------|
| trivial | `42[exit]` | PASS |
| arith | `1574422015151[exit]` | PASS |
| branch | `102099[exit]` | PASS |
| loop | `15[exit]` | PASS |
| jal | `7[exit]` | PASS |
| memory | `42100[exit]` | PASS |
| count10 | `0123456789[exit]` | PASS |

7/7 pass. Total time: 7s.

## Known Issues (pre-existing, not caused by port keyword)

1. **Ops parser tests**: 7/27 fail due to stale expected files
   (parser emits `&&`/`||` but expected files say `and`/`or`).
2. **Interpreter tests**: 30/31 fail due to mscheme banner text
   leaking into output comparison in `run-interp-tests.sh`.
3. **Pipeline test**: Times out at 120s (alist interpreter perf).
4. **Elaborate.scm extra paren**: Warning at line 2067.

## Summary

The front-end toolchain is consistent after Agent B's
port-keyword integration. Parser builds clean (3 harmless
warnings), elaborator loads, interpreter loads, regression gate
passes with improvements, all representative designs parse and
elaborate, all 7 MiniMIPS hex tests pass. No fixes were needed.
