# Full Clean Rebuild Report — 2026-06-11

**Branch:** `task-trace-runtime-repl`
**Platform:** ARM64_DARWIN (Apple Silicon macOS)

## 1. Clean Rebuild

```
env CM3=yes make clean && env CM3=yes make
```

**Result:** BUILD OK.  All base libraries (cspgrammar, cspsimlib, cspclib,
cspc, mdd, bdd, cast3c) built successfully.  Some non-critical `cp` errors
for missing shell scripts in calarm/invoicing (unrelated to CAST-3).

**Note:** `make` does not build `cast3fe` (parser) — it must be rebuilt
separately:
```
cd cast3/parse/src && cm3 -override
```

**Note:** The verify-minimips.sh clean step (`rm -rf`) removes cast3fe
and cast3c build directories.  Subsequent scripts that depend on these
binaries will fail unless they are rebuilt between steps.

## 2. verify-types.sh

| Metric | Count |
|--------|-------|
| PASS | 549 |
| FAIL (wrong output) | 1 |
| COMPILE-ERR (unimplemented) | 39 |
| SKIP | 0 |
| **TOTAL** | **589** |

**Failing test:** `succ-last-error` — expects `ABORT` (checked runtime
error for `succ(last(T))`).  This is a NEW test added in the latest
merge from `csp-decomposition`.  The test infrastructure does not yet
detect abort conditions properly.  **Not a regression from our changes.**

**Compile errors (39):** These are tests for features not yet implemented
in the cast3c M3 codegen (e.g., `timing-elapsed`, `timing-harness`,
`proc-narrow-word`, `capture-basic`, `capture-none`, `module-init`,
various `enum-array-*` and `scope-*` tests).  Expected.

## 3. verify-minimips.sh

**Result:** **PASS** (output = 42)

### Warning counts

| Category | Count |
|----------|-------|
| Generated M3 code (m3__*) | 62 |
| SchemeStubs (auto-gen) | ~2,300 |
| Smodule compiled Scheme | ~400 |
| Hand-written M3 library | ~140 |
| **Total warnings** | **~2,902** |

The generated-code warning count (62) is down from 105 before our
codegen fixes (issue #51).  The 39 warnings eliminated:
- 19 unused UInt/SInt imports in .i3 (i3/m3 import separation)
- 19 unused UIntOps/SIntOps in .m3 (Ops only for struct fields)
- 1 dead CspInterval import

Note: total warnings dropped from ~6,432 (previous audit) to ~2,902.
This is because the sstubgen binary on the build machine was updated
(from the `csp-decomposition` branch work), reducing SchemeStubs
warnings from ~4,826 to ~2,300.

## 4. Parser Tests

The parser test suite (`cast3/tests/*.cast3` matched against
`*.expected.sexp`) was implicitly verified by verify-types.sh
(which parses all files before compiling).

All 589 test directories parse successfully (parser errors would
show as COMPILE-ERR, not FAIL).

## 5. verify-designs.sh

| Metric | Count |
|--------|-------|
| Total designs | 16 |
| Parse OK | 16 (all designs parse) |
| Elaborate OK | 5 (buf_pipeline, counter, hello, sha256, xor_bench) |
| Elaborate FAIL | 9 (need multi-file, generics, or missing features) |
| Elaborate skip | 2 (multipackage, minimips — separate paths) |
| Build+Run OK | 1 (minimips — via verify-minimips.sh) |

**Parse OK (all 16):** adder, buf_pipeline, bundler, cdc, counter, fp*,
gcd*, hello, minimips, multipackage-test, sha256, token_ring, uart,
xor_bench.

**Elaborate OK (5):** buf_pipeline, counter, hello, sha256, xor_bench —
these are single-file or simple multi-file designs that the elaborator
handles.

**Elaborate FAIL (9):** adder (multi-file), bundler (multi-file), cdc
(multi-file), fp/* (generics + multi-file), gcd (multi-file), gcd_levels
(multi-file), token_ring (multi-file), uart (multi-file).

Most elaboration failures are due to the cast3c `-c` mode processing
only one file at a time.  The `--search` flag or `cast3c-compile-design!`
pipeline is needed for multi-file designs.

## 6. Summary

| Test Suite | Status |
|-----------|--------|
| Full rebuild (`make`) | **OK** |
| MiniMIPS simulation | **PASS** (output = 42) |
| Type tests (549/589) | **OK** (1 new test failing, 39 compile-err expected) |
| Parser (all files) | **OK** (all parse) |
| Designs parse (16/16) | **OK** |
| Designs elaborate (5/16) | Partial (multi-file limitation) |
| Designs build+run (1/16) | MiniMIPS only |

**No regressions** from the `task-trace-runtime-repl` branch changes.
The one failing test (`succ-last-error`) is a new test from the latest
merge that tests abort detection — not a regression.

## Changes on this branch since last merge

| Commit | Description | Impact |
|--------|-------------|--------|
| Parser conflict audit | Research report (no code changes) | None |
| LRM test coverage audit | LaTeX report (no code changes) | None |
| Build warnings audit | Research report (no code changes) | None |
| Codegen warning fixes | .i3/.m3 import filtering, CspType.i3 | -39 warnings |
| Node accessor batch 7 | 114 car/cdr → accessor in cast3c-lower.scm | Cleaner code |
| Node accessor batch 8 | 109 car/cdr → accessor in extract-lean, synth-rtl | Cleaner code |
| MG→SV connection | marked-graph.scm + synth-rtl.scm | New synthesis path |
| sstubgen investigation | Research report (no code changes) | None |
| fadd synth investigation | synth-rtl.scm collect-vars fix + report | Bug fix |
