# Triage: Test Infrastructure Assessment

Date: 2026-05-16

## Architecture

Two-layer system:

1. **`cast3/tests/types/run-one-test.sh`** — single-test runner (parallel-safe)
2. **`cast3/scripts/verify-types.sh`** — batch orchestrator

**verify-minimips.sh** is a separate integration test: full clean rebuild
of CSP+cast3 toolchain, then builds/runs MiniMIPS, checks output = 42.

## Test Directory Structure

Each test in `cast3/tests/types/<name>/`:

| File | Purpose |
|------|---------|
| `src/*.cast3` | Source files |
| `src/m3makefile` | Build script (uses cast3_process, cast3_simulation) |
| `src/m3overrides` | Includes top-level overrides |
| `expected` | Expected outcome text, or `ABORT`, or `COMPILE-ERROR` |
| `.result` | Written by run-one-test.sh (transient) |

## Test Categorization

| Category | Meaning |
|----------|---------|
| PASS | Output matches expected (or build fails when COMPILE-ERROR expected) |
| FAIL wrong-output | Build+run succeeded, output differs from expected |
| FAIL build-error | Build fails, expected was NOT COMPILE-ERROR |
| FAIL should-abort | Run exits 0 but expected ABORT |
| FAIL no-binary | Build reports success but no executable produced |
| COMPILE-ERR (summary) | Build failures for tests expecting pass — unimplemented features |
| SKIP | No `expected` file present |

Output is cleaned by stripping CSP sim prefix `<time>: <name>: ` before
comparison with expected file.

## Running Tests

```sh
# Individual:
export M3UTILS=... TARGET=ARM64_DARWIN
sh cast3/tests/types/run-one-test.sh /path/to/test-dir

# Full suite:
export CM3_BIN=/Users/mika/cm3/install/bin/cm3
bash cast3/scripts/verify-types.sh --no-clean       # skip rebuild
bash cast3/scripts/verify-types.sh --verbose        # per-test output
bash cast3/scripts/verify-types.sh --fail-list      # failing names
bash cast3/scripts/verify-types.sh -j 8            # parallelism
```

## Suite Runtime

579 tests, 4 parallel jobs (default): ~3.5 minutes wall-clock.

Typical results: PASS 410, FAIL 22, COMPILE-ERR 147, SKIP 0.

## Infrastructure Issues

1. **No timeout on test execution.** A hung test blocks the parallel
   slot indefinitely. verify-minimips.sh uses `gtimeout 30` but
   run-one-test.sh does not.

2. **Stale cache sensitivity.** /tmp/cast3-elab-*.sexp files can cause
   spurious failures if not cleaned between parser changes.

3. **COMPILE-ERR doesn't fail CI.** Exit code 0 when only COMPILE-ERR
   and PASS results — 147 broken tests don't trigger alerts.

4. **Hardcoded fallback.** run-one-test.sh defaults cm3 to
   `/Users/mika/cm3/install/bin/cm3` — single-machine assumption.
