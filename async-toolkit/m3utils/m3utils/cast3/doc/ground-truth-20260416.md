# Ground Truth Survey — April 16, 2026

Agent: A.
Commit: HEAD of cast3-agent-a after merging origin/csp-decomposition.

**Every number below was measured by a fresh test run on this commit.**
Stale findings from earlier reports are superseded.

## Summary Table

| Suite | Parse | Compile | Notes |
|-------|------:|--------:|-------|
| Manual walk (70) | **69** | **50** | 1 parse fail, 19 compile fail |
| Coverage (22) | **22** | **19** | 0 parse fail, 3 compile fail |
| Edge cases (21) | **19** | **19** | 2 parse fail (keyword-id, unicode-id) |
| Diff battery core (7) | 7 | 7 | 6 PASS + 1 PARTIAL (hello: print-only) |
| Diff battery FCSP (15) | 15 | 15 | 8 PASS + 7 PARTIAL (no port traffic) |
| Multifile parse (7) | **7** | — | All 7 multifile scenarios parse |
| cspc regression (13) | — | **13** | 13/13 PASS (byte-identical SHAs) |

## 1. Manual Walk — 69/70 parse, 50/69 compile

### Parse failure (1)

| Test | Error |
|------|-------|
| `e14-anon-array` | `line 7:48: syntax error near '{'` — anonymous array literal syntax not supported |

### Compile failures (19)

| Test | Failure stage | Error (first line) |
|------|---------------|-------------------|
| `b12-loop-par` | cast3c | counted loop not supported in cast3c |
| `e02-compare` | cast3c | `visit-expr: unknown keyword ne` (CHP-3 `#` mapped to `ne`, cspc expects `!=`) |
| `e03-bitwise` | cast3c | derive-type on `~` (unary NOT range analysis) |
| `e13-rep-abstract` | cast3c | `rep`/`abstract` type intrinsics not in cspc |
| `e17-short-circuit` | cast3c | `&&`/`||` in expression context |
| `e18-qualified-name` | cast3c | `(field-access ...)` not resolved by elaborator |
| `s01-interface` | cast3c | types-only interface (no process body) |
| `s04-subcells-channel` | cast3c | subcells without top-level process |
| `s06-prs-block` | cast3c | PRS block (not CHP) |
| `s07-import-simple` | cast3c | import not resolved (single-file mode) |
| `s08-import-as` | cast3c | import-as not resolved |
| `s09-import-from` | cast3c | from-import not resolved |
| `s10-generic-interface` | cast3c | generic-interface wrapper not materialized |
| `s11-generic-module` | cast3c | generic-module wrapper not materialized |
| `s12-generic-inst-inline` | cast3c | inline generic inst not supported |
| `s13-generic-inst-named` | cast3c | named generic inst not materialized |
| `s14-elab-loop` | cast3c | elaboration-time loop not expanded |
| `s15-elab-if` | cast3c | elaboration-time conditional not expanded |
| `t16-channel` | cast3c | channel-only design (no CHP) |

**Pattern:** 50 out of 69 single-process CHP tests compile. Failures
cluster in structural features (imports, generics, subcells, PRS) and
a few expression-level gaps (`ne`, `~` range, `rep`/`abstract`).

## 2. Coverage — 22/22 parse, 19/22 compile

| Feature | Parse | Compile |
|---------|-------|---------|
| f01-bits | PASS | PASS |
| f02-sbits | PASS | PASS |
| f03-nat-range | PASS | PASS |
| f04-int-range | PASS | PASS |
| f05-bool | PASS | PASS |
| f06-arith | PASS | PASS |
| f07-compare | PASS | PASS |
| f08-bitwise | PASS | PASS |
| f09-shifts | PASS | PASS |
| f10-bitrange | PASS | PASS |
| f11-det-sel-else | PASS | PASS |
| f12-nested-sel | PASS | PASS |
| f13-loop | PASS | PASS |
| f14-par | PASS | PASS |
| f15-multi-recv | PASS | PASS |
| f16-ghost | PASS | PASS |
| f17-pragma | PASS | PASS |
| f18-named-type | PASS | PASS |
| f19-enum | PASS | PASS |
| f20-proc-minus | PASS | **FAIL** — procedure `-` param direction |
| f21-proc-plus | PASS | **FAIL** — procedure `+` param direction |
| f22-proc-inout | PASS | **FAIL** — procedure `+-` param direction |

The 3 failures are procedure parameter direction markers (`-`, `+`,
`+-`) in the adapter.  Parser accepts them (grammar now supports
formal directions); the cast3c adapter doesn't handle the direction-
annotated formal format yet.

## 3. Edge Cases — 19/21 parse+compile, 2 parse fail

| Test | Parse | Compile | Notes |
|------|-------|---------|-------|
| 01–19 | PASS | PASS | bits[0], bits[64], bits[65], sbits overflow, nat subrange, empty body/loop, deep sel, many vars, arrays, records, enums, parallel shapes |
| 20-keyword-id | FAIL | — | `chp` used as identifier → syntax error |
| 21-unicode-id | FAIL | — | non-ASCII identifier → syntax error |

## 4. Diff Battery — 14 PASS, 8 PARTIAL, 0 FAIL

| Category | PASS | PARTIAL | FAIL |
|----------|-----:|--------:|-----:|
| Core (7) | 6 | 1 | 0 |
| FCSP-equiv (15) | 8 | 7 | 0 |
| **Total (22)** | **14** | **8** | **0** |

PARTIAL means compiler succeeded (M3 files generated) but the
interpreter produced no channel events.  These are tests that use
only `print()` or compute internally without external port traffic.
Not a compile-path regression.

## 5. Multifile — 7/7 parse

All 7 multifile test scenarios parse with cast3fe:

- adversarial, cycle_detection, from_import, qualified_access,
  shared_types, transitive_import, two_file_basic

Multi-file elaboration requires the full pipeline
(`run-full-pipeline.sh`), not single-file `elaborate.scm`.

## 6. FP Pipeline

| Stage | Status | Notes |
|-------|--------|-------|
| Parse | **OK** | `fp_add_pipeline.cast3` parses cleanly |
| Elaborate | PARTIAL | 1 process (FPAddPipeline) materialized; 7 import warnings (FPPipelineTypes, FPUnpack, FPAlign, FPAddMantissa, FPNormalize, FPRound, FPPack) — multi-file imports not resolved in single-file mode |
| cast3c | BLOCKED | needs resolved imports to compile |

## 7. MIPS Pipeline

| Stage | Status | Notes |
|-------|--------|-------|
| Parse | **OK** | `minimips_pipeline_top.cast3` parses cleanly |
| Elaborate | PARTIAL | 1 process (MiniMipsPipeline) materialized; 7 import warnings (Fetch, Decode, Execute, MemStage, Writeback, RegFile, DataMem) |
| cast3c | BLOCKED | needs resolved imports |

## 8. cspc Regression Baseline

13/13 PASS, 0 DIFF, 0 FAIL.  Byte-identical SHAs for all baselined
tests.  No Mode Isolation violations.

## What Changed Since Last Report

| Item | Previous report | Current ground truth |
|------|----------------|---------------------|
| Manual walk parse | 65/70 | **69/70** (+4) |
| Manual walk compile | 39/70 | **50/70** (+11) |
| Coverage pass | 17/22 | **19/22** (+2; f08-bitwise, f19-enum fixed) |
| Edge cases | 18 parse, 18 compile | **19/21 parse+compile** (+1) |
| Multifile parse | "7/7" (claimed) | **7/7** (verified) |
| Proc direction (f20-22) | parse fail | **parse OK, compile fail** (grammar fixed, adapter gap) |
| cspc regression | 6/6 | **13/13** (broader baseline) |

## Top Remaining Gaps (by impact)

1. **Multi-file import resolution in elaborator** — FP and MIPS
   pipeline designs parse but can't elaborate because the single-file
   `elaborate.scm` doesn't resolve imports from other files.  Blocker
   for all real designs.

2. **Generic instantiation materialization** — `interface X = G(args)
   end X.` records the alias but doesn't materialize the generic
   body as a concrete process.  Blocks parameterized designs.

3. **Procedure parameter direction in adapter** — the grammar now
   accepts `-`/`+`/`+-` on procedure formals but cast3c-compile-file!
   errors on the direction-annotated formal structure.

4. **`ne` operator mapping** — CHP-3 `#` parses as `ne` but cspc
   expects `!=`.  The adapter should map it.

5. **`rep`/`abstract` type intrinsics** — not implemented in cspc;
   needed for represented types.
