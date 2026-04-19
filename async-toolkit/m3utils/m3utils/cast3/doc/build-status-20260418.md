# Build Status Report -- April 18, 2026

Platform: ARM64_DARWIN (Apple Silicon macOS)
Compiler: CM3 (Critical Mass Modula-3) C backend
Branch: `cast3-agent-c` merged with `csp-decomposition`

## Package Build Results

| Package | Location | Status | Errors | Warnings | Notes |
|---------|----------|--------|--------|----------|-------|
| **cast3fe** (parser) | `cast3/parse/src` | PASS | 0 | 6 | Builds with grammar from db791ff72 |
| **cast3runtime** | `cast3/runtime/src` | PASS | 0 | 0 | Interfaces only (no .m3 implementations compiled) |
| **cspc** (compiler backend) | `csp/src` | PASS | 0 | 0 | Full cspclib + cspc binary |
| **cast3c** (CHP-3 compiler) | `cast3/cast3c/src` | PASS | 0 | 6 | Full cast3c binary with Scheme driver |

All four packages build successfully.  Zero fatal errors.

## Grammar/Extension Mismatch (BLOCKER for full parser rebuild)

The `cast3.y` grammar file (from commit 22f04a897, "restore clean unified
grammar after merge contamination") is **incompatible** with the current
`cast3ParseExt.e` extension file.  The grammar was restructured to fold
actuals into `qualified_name` via an `instantiated` production, but the
extension file still references `$3` / `$4` / `$5` on productions where
those parameters no longer exist.

**Mismatches found (12 total):**

Missing from .e (in .y):
- `qualified_name:instantiated` (2 nonterminals)
- `qualified_name:array_access` (2 nonterminals)
- `qualified_name:bitrange_access` (3 nonterminals)
- `chp_atomic:qname_action` (2 nonterminals)
- `chp_lval_suffix:call` (1 nonterminal)
- `postfix_expr:qname` (1 nonterminal)

Extra in .e (not in .y):
- `subcells_stmt:instance_simple`
- `subcells_stmt:array_inst_simple`
- `param_list:comma_cons`
- `chp_atomic:lval_action`
- `chp_atomic:proc_call`
- `postfix_expr:lvalue`
- `postfix_expr:call`

**Workaround:** Parser builds using the matched .y/.e pair from commit
`db791ff72` (the last commit where both files were in sync).  This pair
passes 118/150 parser tests.  The 32 failures are tests that require
features added in later grammar revisions (extends, methods, module_no_begin,
task_signature, import_rename, etc.).

**Fix required:** The .e file must be updated to match the current .y
grammar.  This is a focused task (~50 lines of changes) but requires
careful attention to the parameter numbering for each restructured
production.

## Parser Test Results

Using the db791ff72 grammar pair + strap-port direction fix:

- **118 pass** / 32 fail / 219 skip (no expected file) / **150 total with expected**
- Pass rate: **78.7%**

Failing tests (32) fall into categories:
1. **Extends/replace** (10): extends_basic, extends_chain, extends_multi,
   extends_with_loop, cast_extends_conditional, cast_extends_loop,
   elab_if_extends, multi_replace, Completion, LevelChain
2. **Methods** (3): test_process_methods, test_reveal_method, cast_reveal_subtype
3. **Module variants** (2): m3_blocks, grammar_rework
4. **Strap/task** (4): StrapArray, StrapBasic, TaskBlocking, import_rename
5. **Complex designs** (5): AndGate, Base, Cell, ECCLib, Mapper
6. **Other** (8): AbstractPC, MathLib, MemLevel, Serializer, two_stage_proof,
   WCHB, PrsBlock

## Elaborator Test Results

- **144 pass** / 4 fail / **148 total**
- Pass rate: **97.3%**

Pre-existing failures (unchanged across all recent sessions):
1. `port L dir` -- port direction symbol comparison
2. `bits[8] not <: bits[16]` -- ring subtyping rule change
3. `process subtype (co/contravariant)` -- process subtype test assumption
4. `port direction` -- port direction from process-type

## Cast3c Compiler End-to-End Results

| Test | Parse | Compile | M3 Codegen | Status |
|------|-------|---------|------------|--------|
| Buffer | PASS | PASS | .i3 + .m3 generated | PASS |
| Counter | PASS | PASS | .i3 + .m3 generated | PASS |
| ExternalScheme | PASS | PASS | .i3 + .m3 generated | PASS |

The full pipeline works: `.cast3` -> `cast3fe` -> `.sexp` -> `cast3c` -> `.m3`

## cast3runtime Status

The runtime was redesigned (CastType.i3 removed, replaced by CastObject
hierarchy).  Current state:

- **24 interface files** (.i3): all compile cleanly
- **1 implementation** (CastProcess.m3): exists but not in m3makefile
- **CastProcessRep.i3**: exists but not in m3makefile
- **AtomCastPortTbl**: generated via Table() generic, compiles
- Library `libcast3runtime.a` builds successfully (interfaces only)

Previous .m3 implementations (CastNat.m3, CastInt.m3, etc.) were deleted
in the redesign.  New implementations need to be written against the
CastObject/CastNumeric/CastOrdinal hierarchy.

## Interface Dependencies

```
CastObject (root)
  +-- CastNumeric
  |     +-- CastNat, CastInt, CastBits, CastSbits
  +-- CastOrdinal
  |     +-- CastEnum
  +-- CastBool, CastString, CastNil
  +-- CastRecord, CastArray, CastSet
  +-- CastRepresentation
  +-- CastSeq, CastMap, CastOption (ghost)
  +-- CastPort, CastProcess, CastChannel (FFI)
  +-- CastM3 (M3 interop)
```

No circular dependencies.  All interfaces compile independently.

## Summary

| Component | Status | Pass Rate |
|-----------|--------|-----------|
| Parser build | PASS (with workaround) | -- |
| Parser tests | 118/150 | 78.7% |
| Runtime build | PASS | -- |
| cspc build | PASS | -- |
| cast3c build | PASS | -- |
| Elaborator tests | 144/148 | 97.3% |
| E2E pipeline | PASS | 3/3 |

**Biggest blocker:** Grammar/extension file mismatch prevents full parser
rebuild from HEAD.  Using the db791ff72 pair as workaround.
