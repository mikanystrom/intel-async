# Parallel Structures and Dead Code Audit

Date: June 14, 2026

## Summary

| Category | Count | Severity |
|----------|-------|----------|
| Duplicate function definitions | 140 | High |
| Dead functions (cast3c-driver.scm) | 37 of 48 | High |
| Translation layers | 1 major (cast3-to-csp.scm) | Medium |
| Stale overrides in setup.scm | 3 | Low |
| Duplicate node accessor definitions | 10 | Medium |
| Stale comments | 4 | Low |
| String-keyed lookups | ~40 sites | Low |

## 1. Duplicate Function Definitions (140 functions)

### 1.1 Utility functions (5-6 copies each)

| Function | Copies | Files |
|----------|--------|-------|
| `filter` | 6 | env.scm, extract-lean.scm, extract-sv-lean.scm, interp.scm, marked-graph.scm, types.scm |
| `cddddr` | 5 | cast3-to-csp.scm, elab-resolve.scm, extract-lean.scm, interp.scm, synth-rtl.scm |
| `sexp-tag` | 4 | cast3-accessors.scm, cast3c-codegen.scm, cdb-emit.scm, cast3c-topology.scm |

**Action:** Define once in a shared utility file, delete all copies.

### 1.2 Node accessors: old vs new (types.scm vs node-*.scm)

Systematic duplication of the entire type system API. Every type
constructor/predicate exists in both `types.scm` (old) and
`node-*.scm` (new):

- `make-array-t`/`array-t?` — types.scm + node-array-type.scm
- `make-enum-type`/`enum-type?` — types.scm + node-enum-type.scm
- `make-record-type`/`record-type?` — types.scm + node-record-type.scm
- `make-channel-type`/`channel-type?` — types.scm + node-channel-type.scm
- `make-set-type`/`set-type?` — types.scm + node-set-type.scm
- `make-named-type`/`named-type?`/`named-type-name` — types.scm + node-named-type.scm
- `make-process-type`/`process-type?` — types.scm + node-process-type.scm
- `integer-type?` — types.scm + node-integer.scm
- Plus 15+ more

**Action:** Migrate callers to node-*.scm versions, then delete
the copies in types.scm. This is the next phase of the node
migration (#136).

### 1.3 Elaboration entry points (13 functions copied wholesale)

`elab-typecheck.scm` lines 2970-3146 contain exact copies of
elaboration entry points from `elaborate.scm` lines 1242-1417:

- `pp-sexp`, `make-indent`, `pp-flat-design`
- `merge-flat-designs`, `dedupe-strings`
- `elaborate-design`, `find-process-in-design`
- `make-single-module-file`, `elaborate-file`
- `file-directory`, `take`
- `elaborate-from-file`, `elaborate-sexp-string`

**Action:** Delete the copies from elab-typecheck.scm. They are
loaded after elaborate.scm, so the originals are already available.

### 1.4 Local accessor copies in cast3-to-csp.scm and interp-debug.scm

`cast3-to-csp.scm` (lines 53-110) redefines ~25 accessors locally.
`interp-debug.scm` redefines `assign-lhs`, `assign-rhs`, `send-val`,
`recv-var`, `var-decl-name`, `id?`, `id-name`, etc.

**Action:** Remove local definitions, use node-*.scm versions.

### 1.5 Self-duplicates in interp.scm

Five functions defined twice in the same file:

- `input-queue?` (lines 1076, 1134)
- `open-array?` (lines 1079, 1138)
- `pending-recv?` (lines 1072, 1132)
- `pending-send?` (lines 1071, 1130)
- `get-input-queue-data` (lines 1078, 1136)

**Action:** Delete the second copy of each.

### 1.6 Duplicate node-*.scm definitions

- `ghost-assign-*` (5 functions): node-assign.scm + node-ghost-assign.scm
- `generic-module-*` (5 functions): node-module.scm + node-generic-module.scm

**Action:** Pick one canonical file, delete the other.

## 2. Translation Layer: cast3-to-csp.scm

This is a full CHP-3 → cspc translation layer with:
- `convert-stmt-to-csp` — statement converter
- `convert-expr-to-csp` — expression converter
- `convert-ports-to-inits`, `convert-ports-to-cellinfo`
- ~25 local accessor copies

It exists because cspc expects a different AST format than what
the CHP-3 elaborator produces. Per the "cspc is the authority"
principle, the elaborator should emit cspc-compatible AST directly,
eliminating this translation layer.

**Action:** Long-term — unify AST formats. Short-term — at least
remove the local accessor copies and use node-*.scm.

## 3. Dead Code in cast3c-driver.scm

**37 of 48 functions** (77%) are dead — defined but never called
from any other file. These are vestiges of earlier compiler
architectures.

Key dead functions:
- `cast3c-compile!`, `cast3c-compile-cast3!`, `cast3c-compile-file!`
  — old top-level entry points replaced by `cast3c-compile-sexp!`
- `cast3c-eval-const-expr` — replaced by interpreter delegation
- `cast3c-extract-process`, `cast3c-build-cellinfo` — old extraction
- `cast3c-register-structs-with-cspc!` — replaced by driver logic
- `cast3c-compile-all-procedures` — replaced by per-procedure compilation
- `cast3c-insert-proc-call-temps`, `cast3c-save-proc-call-args`,
  `cast3c-restore-proc-call-args` — old proc-call handling

**Action:** Delete all 37 dead functions. Net deletion: ~2000 lines.

## 4. Override Patterns in setup.scm

Three overrides remain:
1. Line 54: `(chp3-mode?)` override — needed (gates CHP-3 behavior)
2. Line 94: `bigdiv`/`bigmod` override — fixed upstream, may be removable
3. Line 348: `m3-compile-guard-test!` — uses `eq?` instead of compiled
   quasiquote; needed until cspc is fixed

**Action:** Review each override. Remove if the source has been fixed.

## 5. String-Keyed Lookups

~40 sites use `string=?` or `string-append` + `symbol->string`.

Most are in code-generation output (Lean, SystemVerilog) or error
messages — expected and correct. One pattern is concerning:

- `elab-resolve.scm:317`: constructs synthetic symbol keys via
  `(string->symbol (string-append "generic-interface:" ...))`

**Action:** Low priority. The code-gen uses are fine. The synthetic
symbol construction should be reviewed for the symbol-string audit.

## Recommended Cleanup Order

1. **Delete 37 dead functions from cast3c-driver.scm** (~2000 lines)
2. **Delete 13 wholesale copies from elab-typecheck.scm** (~200 lines)
3. **Delete 5 self-duplicates from interp.scm** (~10 lines)
4. **Delete duplicate node-*.scm definitions** (10 functions)
5. **Extract `filter`/`cddddr`/`sexp-tag` to shared utility** (~50 lines)
6. **Remove local accessor copies from cast3-to-csp.scm** (~60 lines)
7. **Remove local accessor copies from interp-debug.scm** (~30 lines)
8. **Migrate types.scm callers to node-*.scm** (phase 2)
9. **Review setup.scm overrides** (case by case)

Total estimated cleanup: ~2350 lines deleted, ~50 added (utilities).
