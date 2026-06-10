# MiniMIPS Build Warnings Audit (Issue #51)

**Date:** 2026-06-10
**Build:** `verify-minimips.sh` full pipeline (clean build)
**Result:** PASS (output = 42)
**Platform:** ARM64_DARWIN

## Executive Summary

| Category | Warnings | % | Root causes |
|----------|----------|---|-------------|
| 1. SchemeStubs (sstubgen auto-gen) | 4,826 | 75.0% | 1 (sstubgen codegen) |
| 2. Smodule compiled Scheme (mscheme) | 846 | 13.2% | 1 (Smodule codegen) |
| 3. cspc pipeline M3 (passes/codegen/cspc) | 277 | 4.3% | 1 (Smodule codegen) |
| 4. Generated M3 code (m3__*) | 105 | 1.6% | 3 (cast3c codegen) |
| 5. M3 library source | 378 | 5.9% | ~15 (hand-written M3) |
| **Total** | **6,432** | **100%** | |

**Key finding:** 92.5% of all warnings (5,949) share a single root cause:
the `sstubgen` and `Smodule` code generators emit boilerplate imports and
variables that are unused in many generated procedures.  Fixing the two
code generators would eliminate nearly all warnings.

## Category 1: SchemeStubs Warnings (4,826)

### What are SchemeStubs?

The `sstubgen` tool generates Modula-3 glue code (`*SchemeStubs.m3`) that
exposes M3 interfaces to Scheme.  Each stubbed method/procedure gets a
wrapper with a standard boilerplate signature.

### Warning breakdown

| Warning type | Count | Root cause |
|---|---|---|
| `not used (interp)` | 1,633 | Every stub gets `interp: Scheme.T` param |
| `not used (excHandler)` | 1,000 | Every stub gets `excHandler` param |
| `potentially unhandled exception: Scheme.E` | 405 | Stubs that don't call Scheme ops |
| `exception is never raised: Scheme.E` | 356 | Stubs declared RAISES but don't raise |
| `not used (args)` | 302 | Stubs that don't use their args array |
| `not used (obj)` | 297 | Stubs for static methods |
| `not used (narrow)` | 297 | Stubs that don't narrow any object |
| `unreachable statement` | 79 | Dead code in generated dispatch |
| `not used (value)` | 79 | Unused value param |
| Other (`SchemeUtils`, etc.) | 378 | Unused module-level imports |

### Top files by warning count

| File | Warnings | Stubbed interface |
|------|----------|-------------------|
| CspTypeSchemeStubs.m3 | 468 | CspType (AST types) |
| CspStatementSchemeStubs.m3 | 421 | CspStatement (AST) |
| CspExpressionSchemeStubs.m3 | 415 | CspExpression (AST) |
| MpzSchemeStubs.m3 | 302 | Mpz (GMP integers) |
| CspAstSchemeStubs.m3 | 303 | CspAst (AST) |
| SchemeEnvironmentSchemeStubs.m3 | 183 | SchemeEnvironment |
| CspStructMemberSeqSchemeStubs.m3 | 101 | Sequence type |
| CspDeclaratorSeqSchemeStubs.m3 | 101 | Sequence type |
| CspStructDeclaratorSeqSchemeStubs.m3 | 101 | Sequence type |
| TextSeqSchemeStubs.m3 | 95 | TextSeq |
| RefSeqSchemeStubs.m3 | 95 | RefSeq |

### Source

**Code generator:** `~/cm3-git/m3-scheme/sstubgen/src/`

### Fix approach

**Difficulty: Medium** (requires modifying sstubgen in cm3 tree)

1. Only import modules that the stub body actually uses.
2. Mark unused parameters with `<*UNUSED*>` pragma.
3. Only declare `RAISES {Scheme.E}` when the body actually calls
   Scheme operations that can raise.
4. Eliminate dead dispatch branches.

**Impact: Eliminates 4,826 warnings (75% of total).**

## Category 2: Smodule Compiled Scheme (846)

### What are Smodule files?

The `Smodule("foo")` build directive compiles a Scheme source file
(`foo.scm`) to Modula-3 (`foo.m3`) using the mscheme compiler
(`debug_scompile.scm`).  These are the core cspc pipeline passes.

### Warning breakdown

| Warning type | Count | Root cause |
|---|---|---|
| `not used (interp)` | 44 | Standard compiled-Scheme boilerplate |
| `exception is never raised: Scheme.E` | 24 | Compiled closures that don't raise |
| `not used (self)` | 21 | Object methods not using self |
| `not used (SchemeRational)` et al. | 19×10 | Bulk import of mscheme modules |
| `not used (args)` | 16 | Compiled procedures not using args |
| `not used (SchemePair)` et al. | various | More bulk imports |

### Top files by warning count

| File | Warnings | Scheme source |
|------|----------|---------------|
| bigint.m3 | 51 | bigint.scm |
| CspWorker.m3 | 44 | CspWorker.scm |
| cspbuild.m3 | 42 | cspbuild.scm |
| higher_order.m3 | 36 | higher_order.scm |
| vars.m3 | 28 | vars.scm |
| visit.m3 | 25 | visit.scm |
| loops.m3 | 22 | loops.scm |
| symbolic.m3 | 21 | symbolic.scm |

### Source

**Code generator:** `~/cm3-git/m3-scheme/mscheme/src/debug_scompile.scm`

### Fix approach

**Difficulty: Hard** (requires modifying the mscheme compiler)

1. Emit `IMPORT` only for modules referenced in the compiled output.
2. Add `<*UNUSED*>` annotations to boilerplate parameters.
3. Track which compiled closures can actually raise `Scheme.E`.

**Impact: Eliminates ~846 warnings (13%).**

## Category 3: cspc Pipeline M3 (277)

These are the same Smodule-compiled files but specifically the core
cspc pipeline passes: `passes.m3`, `codegen_m3.m3`, `cspc.m3`, and
`CspcCompiled.m3`.

### Warning breakdown

| File | Count | Key warnings |
|------|-------|--------------|
| codegen_m3.m3 | 96 | 18× `not used (interp)`, 12× `not used (args)`, 9× `not used (a_0)`, 9× exception |
| cspc.m3 | 76 | 14× `not used (interp)`, 10× `not used (args)`, 6× `not used (self)` |
| CspcCompiled.m3 | 53 | All `not used` for module-level imports of compiled pipeline passes |
| passes.m3 | 52 | 10× `not used (args)`, bulk imports |

### Source

Same as Category 2 — the mscheme Smodule compiler.

### Fix approach

Same fix as Category 2.

**Impact: Included in Category 2 count.**

## Category 4: Generated M3 Code (m3__*) (105)

These are warnings in the M3 code generated by `cast3c` for the
MiniMIPS design.

### Warning breakdown

| Warning type | Count | Root cause | Fix location |
|---|---|---|---|
| Unused UInt*/SInt* type imports | 42 | codegen imports all possible integer types | `codegen-m3.scm: m3-emit-imports` |
| Unused struct_* functions | 44 | codegen emits pack/unpack/init/assign for every record even if not all are used | `codegen-m3.scm: m3-emit-record-ops` |
| `not used (frame)` | 7 | Process frame variable in processes with no local state | `codegen-m3.scm: m3-emit-process` |
| `not used (bindings)` | 5 | Bindings variable in processes with no dynamic bindings | `codegen-m3.scm: m3-emit-process` |
| `not used (m3__syscall_95_num)` | 1 | Syscall enum imported but unused in MipsSeq | `codegen-m3.scm: m3-emit-imports` |
| `Large parameter by value (65536)` | 1 | `m3__mem` (memory array) passed by value | `codegen-m3.scm: m3-emit-process-call` |
| Unused UInt*Ops imports | 5 | Ops modules imported alongside types | `codegen-m3.scm: m3-emit-imports` |

### Source

**Code generator:** `cast3/cast3c/src/codegen-m3.scm`

**Top 5 codegen functions producing warnings:**

1. `m3-emit-imports` — emits all UInt/SInt imports regardless of usage (47 warnings)
2. `m3-emit-record-ops` — emits pack/unpack/init/assign for every record type (44 warnings)
3. `m3-emit-process` — emits `frame` and `bindings` variables unconditionally (12 warnings)
4. `m3-emit-process-call` — passes large arrays by value (1 warning)
5. `m3-emit-enum-imports` — emits enum type imports even if unused (1 warning)

### Fix approach

**Difficulty: Easy to Medium**

1. **Track used types** during codegen; only emit `IMPORT UIntN` for
   widths actually used.  **Fix once → eliminates ~47 warnings.**
2. **Emit record ops only when used.**  Track which record operations
   (pack, unpack, initialize, assign) are actually called; suppress
   unused ones.  **Fix once → eliminates ~44 warnings.**
3. **Suppress `frame`/`bindings` for simple processes** that have no
   local state or dynamic bindings.  **Eliminates 12 warnings.**
4. **Pass large arrays by VAR.**  Change `m3__mem` to a VAR parameter.
   **Eliminates 1 warning.**

**Impact: Eliminates 105 warnings (all generated-code warnings).**

## Category 5: M3 Library Source (378)

These are warnings in hand-written M3 source code (not generated).

### Breakdown by file

| File | Warnings | Package | Issue |
|------|----------|---------|-------|
| CspWorker.m3 | 44 | cspsimlib | Unused imports, exception warnings |
| UInt*.i3 / SInt*.i3 | 88 | cast3c | Unused type module interface imports |
| CspSimUtils.m3 | 4 | cspsimlib | TextReader.NoMore exception |
| CspType.i3 | 1 | cspgrammar | `not used (CspInterval)` |
| CspDeclaration.m3 | 1 | cspgrammar | Unused import |
| CspStructDeclarator.m3 | 2 | cspgrammar | Unused imports |
| CspIntrinsics.m3 | 2 | cspgrammar | Unused imports |
| M3Ident.m3 | 2 | cast3c | Unused imports |
| MipsSeqTest.m3 | 1 | minimips | Exception handling |
| cast3ParseExt.m3 | 1 | parse | `not used (List6)` |
| CspCompiledScheduler.mg | 1 | cspsimlib | Unused variable |
| Other library files | ~231 | various | Bulk imports in Smodule files |

### Notable issues

1. **CspType.i3** (`not used (CspInterval)`) — Dead import in the
   grammar library.  Trivial fix.

2. **UInt*.i3 / SInt*.i3** — These are the integer-width type modules.
   Many are imported by generated code but the .i3 interfaces themselves
   sometimes import each other unnecessarily.

3. **CspWorker.m3** — The simulation worker has 44 warnings, mostly
   from bulk Scheme module imports (compiled from Smodule).

4. **cast3ParseExt.m3** — `not used (List6)` — a parser extension
   import that is no longer used.

5. **TextReader.NoMore** (28 instances) — `potentially unhandled
   exception` warnings in code that reads text.  These are in shared
   cspsimlib code and may need `TRY...EXCEPT` blocks.

6. **FloatMode.Trap, Lex.Error** (12 instances) — Exception handling
   in numeric parsing code.

### Fix approach

**Difficulty: Easy** (hand-editable M3 source)

1. Remove dead imports from `.i3` files.
2. Add `<*UNUSED*>` or remove unused imports in library modules.
3. Add proper exception handling where needed.

**Impact: Eliminates ~378 warnings.**

## Summary Statistics

### Total: 6,432 warnings

### Breakdown by root cause

| Root cause | Warnings | Fix effort | Fix location |
|---|---|---|---|
| sstubgen boilerplate | 4,826 | Medium | `~/cm3-git/m3-scheme/sstubgen/` |
| Smodule compiler boilerplate | 1,123 | Hard | `~/cm3-git/m3-scheme/mscheme/` |
| cast3c codegen unused imports | 47 | Easy | `codegen-m3.scm: m3-emit-imports` |
| cast3c codegen unused record ops | 44 | Easy | `codegen-m3.scm: m3-emit-record-ops` |
| cast3c codegen unused frame/bindings | 12 | Easy | `codegen-m3.scm: m3-emit-process` |
| cast3c codegen large param | 1 | Easy | `codegen-m3.scm` |
| cast3c codegen unused enum import | 1 | Easy | `codegen-m3.scm` |
| Hand-written M3 dead imports | ~150 | Easy | Various .i3/.m3 files |
| Hand-written M3 exception handling | ~50 | Easy | cspsimlib, cspclib |
| Hand-written M3 other | ~178 | Easy | Various |

### "Same root cause" clusters

| Cluster | Warnings | Fix count |
|---------|----------|-----------|
| sstubgen template | 4,826 | 1 fix |
| Smodule compiler template | 1,123 | 1 fix |
| cast3c m3-emit-imports | 47 | 1 fix |
| cast3c m3-emit-record-ops | 44 | 1 fix |
| cast3c m3-emit-process | 12 | 1 fix |
| Everything else | 380 | ~15 fixes |

**5 fixes would eliminate 94% of all warnings (6,052 of 6,432).**

### Suggested fix order (highest impact first)

1. **sstubgen** — Fix the stub generator to emit `<*UNUSED*>` annotations
   and track actual imports.  **Eliminates 4,826 warnings.**  Moderate
   effort but huge payoff.  Shared infrastructure improvement.

2. **cast3c `m3-emit-imports`** — Track used integer widths during
   codegen; only emit needed imports.  **Eliminates 47 warnings.**
   Easy, self-contained change.

3. **cast3c `m3-emit-record-ops`** — Only emit record operations
   (pack/unpack/init/assign) that are actually called.  **Eliminates
   44 warnings.**  Easy.

4. **cast3c `m3-emit-process`** — Suppress `frame`/`bindings` for
   simple processes.  **Eliminates 12 warnings.**  Easy.

5. **Hand-written M3 dead imports** — Remove `CspInterval` from
   `CspType.i3`, `List6` from `cast3ParseExt.m3`, etc.
   **Eliminates ~150 warnings.**  Trivial.

6. **Smodule compiler** — Fix the mscheme-to-M3 compiler to track
   used imports and exception declarations.  **Eliminates 1,123
   warnings.**  Hard (touches compiler internals) but eliminates the
   second-largest cluster.

7. **Exception handling cleanup** — Add proper `TRY...EXCEPT` for
   `TextReader.NoMore` and `FloatMode.Trap` in cspsimlib.
   **Eliminates ~50 warnings.**

### Estimated effort

| Fix | Effort | Warnings eliminated |
|-----|--------|---------------------|
| Items 2-5 (cast3c + dead imports) | 1 day | 253 (4%) |
| Item 1 (sstubgen) | 2-3 days | 4,826 (75%) |
| Item 6 (Smodule compiler) | 3-5 days | 1,123 (17%) |
| Item 7 (exception handling) | 0.5 day | ~50 (1%) |
| **Total** | **~7-10 days** | **6,252 (97%)** |

The cast3c codegen fixes (items 2-5) are the best bang-for-buck:
easy changes in a single file that eliminate all MiniMIPS-specific
generated-code warnings.
