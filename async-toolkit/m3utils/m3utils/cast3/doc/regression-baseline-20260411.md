# Regression Baseline — 2026-04-11

**Commit**: `6ec2abb5d` (Merge cast3dev/cast3-agent-c into csp-decomposition)
**Branch**: `cast3-agent-c`
**Parser binary**: `cast3/parse/ARM64_DARWIN/cast3fe`
**Platform**: ARM64_DARWIN

## Test Runner Scripts

```
cast3/scripts/run-interp-tests.sh   — interpreter tests (cast3/tests/interp/)
cast3/scripts/run-interp.sh         — single-file interpreter driver
cast3/scripts/run-minimips-test.sh   — MiniMIPS hex test runner
cast3/scripts/run-pipeline-test.sh   — 7-process pipeline runner
cast3/scripts/run-harness-test.sh    — multi-process harness runner
cast3/scripts/verify-design.sh       — single-design verification
cast3/scripts/dag-scheduler.sh       — DAG-driven agent scheduler (not a test)
cast3/scripts/tmux-agents.sh         — tmux agent launcher (not a test)
```

## Parser Tests (`cast3/tests/`)

240 `.cast3` files in `cast3/tests/` (not counting subdirectories).

### Positive tests (parser output matches expected sexp)

| Metric | Count |
|--------|-------|
| Total `.expected.sexp` | 107 |
| Pass | 106 |
| Fail | 1 |
| Time | 2s |

**Failed**: `port_array.cast3` — depends on port-array grammar
rule (`T_IDENT '[' range ']'` in `port_decl`) not present in
current parser binary. The `.expected.sexp` was committed but
the grammar change was not merged into `csp-decomposition`.
Pre-existing; not a regression.

### Negative tests (parser should reject, or elaborator should reject)

| Metric | Count |
|--------|-------|
| Total `.expected-error` | 66 |
| Parser correctly rejects | 5 |
| Parser accepts (semantic errors for elaborator) | 61 |

The 5 parser-rejected tests:
- `bad_direction.cast3`
- `bidir_port.cast3`
- `cast_err_bidir_port.cast3`
- `missing_end.cast3`
- `missing_semi.cast3`

The 61 tests that parse successfully are semantic errors (type
mismatches, undeclared names, port violations, etc.) intended for
elaborator checking. The parser is correct to accept them.

## Ops Tests (`cast3/tests/ops/`)

27 `.cast3` files, each with `.expected.sexp`.

| Metric | Count |
|--------|-------|
| Total | 27 |
| Pass | 20 |
| Fail | 7 |
| Time | <1s |

**Failed** (sexp tag mismatch — parser emits `&&` / `||` / `!`
but expected files use `and` / `or` / `not`):
- `ops_and.cast3` (`&&` vs `and`)
- `ops_band.cast3` (`&` tag)
- `ops_bnot.cast3` (`~` tag)
- `ops_bor.cast3` (`|` tag)
- `ops_bxor.cast3` (`^` tag)
- `ops_not.cast3` (`!` tag)
- `ops_or.cast3` (`||` vs `or`)

Pre-existing tag mismatch between parser emission and expected
files. Not a regression — the expected files are stale.

## Interpreter Tests (`cast3/tests/interp/`)

31 `.cast3` files, run via `run-interp-tests.sh`.

| Metric | Count |
|--------|-------|
| Total | 31 |
| Pass | 1 |
| Fail | 30 |
| Time | 5s |

**Passing**: `interp_assign.cast3`

**Failed**: All 30 other tests. Failure mode: the interpreter
startup banner leaks partial text into the output comparison
(e.g., `> terpArith` appears as a spurious line). This is a
pre-existing issue with mscheme display output in the
`run-interp-tests.sh` harness, not a test content problem.

## MiniMIPS Hex Tests (`cast3/tests/interp/hex/`)

13 `.hex` files total. 7 are hand-written tests, 6 are compiled
C programs or data segments.

| Test | Status | Notes |
|------|--------|-------|
| trivial | PASS | output: `42[exit]` |
| arith | PASS | output: `1574422015151[exit]` |
| branch | PASS | output: `102099[exit]` |
| loop | PASS | output: `15[exit]` |
| jal | PASS | output: `7[exit]` |
| memory | PASS | output: `42100[exit]` |
| count10 | PASS | output: `0123456789[exit]` |
| count10k | SKIP | timeout (>5min, alist perf) |
| sort | SKIP | timeout (>5min, alist perf) |
| count100k | SKIP | not attempted |

Total time for 7 passing tests: 7s.

## Design Files (`cast3/designs/`)

50 non-symlink `.cast3` files, parsed with `cast3fe`.

| Metric | Count |
|--------|-------|
| Total (non-symlink) | 50 |
| Pass | 47 |
| Fail | 3 |
| Time | <1s |

**Failed** (depend on port-array grammar rule):
- `bundler/chunks_to_word.cast3`
- `bundler/test_bundler.cast3`
- `bundler/word_to_chunks.cast3`

Pre-existing; port-array syntax not in current parser binary.

## Pipeline Test

`run-pipeline-test.sh count10`: **TIMEOUT** at 120s. The
7-process pipeline interpreter is too slow for end-to-end
completion within the timeout. Not a regression — known
performance limitation of alist-backed interpreter.

## Harness Test

`run-harness-test.sh trivial`: **PASS**. Runs to completion
(CPU + Loader + Sink). Output `3735928559` (= 0xDEADBEEF halt
sentinel). Loader blocks on recv after CPU stops — expected
deadlock at termination.

## Summary Table

| Category | Total | Pass | Fail | Skip | Notes |
|----------|-------|------|------|------|-------|
| Parser positive | 107 | 106 | 1 | 0 | port_array (grammar gap) |
| Parser negative | 66 | 5 | 61 | 0 | 61 are semantic, not parser |
| Ops parser | 27 | 20 | 7 | 0 | stale expected files |
| Interpreter | 31 | 1 | 30 | 0 | banner leak in harness |
| MiniMIPS hex | 7 | 7 | 0 | 3 | 3 slow programs skipped |
| Design parse | 50 | 47 | 3 | 0 | bundler (grammar gap) |
| Pipeline | 1 | 0 | 0 | 1 | timeout |
| Harness | 1 | 1 | 0 | 0 | |

**Baseline pass counts for regression gate:**
- Parser positive: 106
- Ops parser: 20
- MiniMIPS hex: 7
- Design parse: 47
- Harness: 1

These are the numbers that must not decrease after Agent B's
port-keyword merge. The interpreter tests (1/31) and the 7 ops
failures are pre-existing issues that should ideally improve but
are not gated.
