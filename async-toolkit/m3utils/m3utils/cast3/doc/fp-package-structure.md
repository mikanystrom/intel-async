# FP Design Package Structure Investigation

**Date:** 2026-05-06
**Author:** Agent D

## 1. Current State

The FP design (`cast3/designs/fp/`) is already partially split into
CM3-style packages:

```
fp/
  fplib/src/         FPTypes.cast3               (types-only, no library())
  fp-add/src/        FPAddGeneric, FPAddIntf      library("fp-add")
  fp-mul/src/        FPMulIntf                    library("fp-mul")
  fp-convert/src/    FPConvert, FPConvertImpl      library("fp-convert")
  fp-instances/src/  SP, DP, HP, FPAddSP, ...      library("fp-instances")
  fp-add-pipeline/src/  FPUnpack..FPPack, FPAddPipeline  library("fp-add-pipeline")
  fp-mul-pipeline/src/  FPMulUnpack..FPMulPack, FPMulPipeline  library("fp-mul-pipeline")
  fp-fma-pipeline/src/  FPFMAUnpack..FPFMAPack, FPFMAPipeline  library("fp-fma-pipeline")
  fp-add-sim/src/    FPStim, FPAddSP, FPSink, FPAddSim  cast3_simulation("sim")
  pipeline/          (flat copies of pipeline files, likely stale)
  *.cast3            (root-level copies, likely stale)
```

Root-level `.cast3` files and `pipeline/` appear to be **stale copies**
from before the package split.  86 files total, many duplicated.

## 2. Import Dependency Graph

### fplib (root of all FP types)

```
FPTypes.cast3 — no imports (standalone generic type definitions)
```

### fp-add-pipeline (pipelined IEEE 754 adder)

```
FPPipelineTypes → (no imports)
FPUnpack        → import FPPipelineTypes
FPAlign         → import FPPipelineTypes
FPAddMantissa   → import FPPipelineTypes
FPNormalize     → import FPPipelineTypes
FPRound         → import FPPipelineTypes
FPPack          → import FPPipelineTypes
FPAddPipeline   → import FPPipelineTypes, FPUnpack, FPAlign,
                         FPAddMantissa, FPNormalize, FPRound, FPPack
```

All pipeline stage modules import `FPPipelineTypes` (local).
`FPAddPipeline` imports all stages.  **Self-contained package.**

### fp-fma-pipeline (pipelined IEEE 754 FMA)

Same structure with `FPFMATypes` as the local type root:

```
FPFMATypes      → (no imports)
FPFMAUnpack     → import FPFMATypes
FPFMAMultiply   → import FPFMATypes
FPFMAAlign      → import FPFMATypes
FPFMAAdd        → import FPFMATypes
FPFMANormalize  → import FPFMATypes
FPFMARound      → import FPFMATypes
FPFMAPack       → import FPFMATypes
FPFMAPipeline   → import FPFMATypes, all stages
```

**Self-contained package.**

### fp-mul-pipeline (pipelined IEEE 754 multiplier)

Uses `FPPipelineTypes` from fp-add-pipeline (cross-package):

```
FPMulUnpack     → import FPPipelineTypes
FPMulMultiply   → import FPPipelineTypes
FPMulNormalize  → import FPPipelineTypes
FPMulRound      → import FPPipelineTypes
FPMulPack       → import FPPipelineTypes
FPMulPipeline   → import FPPipelineTypes, all mul stages
```

m3makefile has `import("fp-add-pipeline")` — the CM3 dependency
is declared, but cast3c resolves `FPPipelineTypes.cast3` via
`cast3_search_path(fplib/src)`, **not** from the fp-add-pipeline
package.  This is a disconnect.

### fp-add (combinational adder)

```
FPAddGeneric → (no imports — uses generic params directly)
FPAddIntf    → (no imports)
```

Uses `cast3_search_path(fplib/src)` but the .cast3 files have no
import statements.  The search path is for elaboration-time type
resolution of `FPTypes` via generic instantiation.

### fp-instances (standard-precision instantiations)

```
SP, DP, HP, FPAddSP, FPAddDP, FPAddHP, FPAddBF16 — all generated
```

Uses `cast3_derived()` (from cast3.tmpl) to instantiate generics.
Depends on `fp-add` via CM3 `import()`.

### fp-add-sim (simulation binary)

```
FPStim  → from SP import word, round_mode
FPSink  → from SP import word
FPAddSP → (local instantiation)
FPAddSim → topology (not a .cast3 import)
```

Uses `cast3_search_path(fp/)` to find root-level files (stale copies).

### fp-convert (precision conversion)

```
FPConvert     → (no imports)
FPConvertImpl → (no imports)
```

Self-contained.

## 3. Does cast3c Resolve Cross-Package Imports Today?

**No.** CM3's `import("pkg")` makes M3 interfaces available, but
cast3c has no mechanism to discover `.cast3` files from imported
CM3 packages.  The import resolution chain is:

1. **CM3 `import("fp-add-pipeline")`** — tells CM3 linker where to
   find compiled `.i3`/`.m3` files.  Has no effect on cast3c.

2. **`cast3_search_path(dir)`** — tells cast3c to search `dir` for
   `.cast3` files during elaboration.  This is the only mechanism
   for cross-directory import resolution.

3. **cast3c's `mf-find-file`** — tries snake_case, PascalCase, and
   lowercase variants of each import name in the search path.

**Consequence:** Every package that needs types from another must
manually add `cast3_search_path(path/to/that/package/src)`.  This
duplicates the dependency information that CM3's `import()` already
tracks.

## 4. What Changes Would Be Needed

### Option A: Integrate cast3c with CM3's Package System

Modify `cast3.tmpl` so that `import("pkg")` automatically adds
`pkg`'s source directory to the cast3c search path.  This requires:

1. A new Quake procedure in `cast3.tmpl`:
   ```quake
   readonly proc cast3_import(pkg) is
     import(pkg)
     % Also add pkg's src dir to cast3c search path
     cast3_search_path(pkg_subdir(pkg, "src"))
   end
   ```

2. Or, override `cast3_search_path()` to read from `m3overrides`
   — since `m3overrides` already maps package names to directories,
   the information is there.

**Difficulty:** CM3's Quake language doesn't expose `pkg_subdir()`
or an equivalent to get the source path of an imported package.
The `override()` mechanism works at build time but the path info
isn't accessible in Quake.

### Option B: Convention-Based (recommended for now)

Keep `cast3_search_path()` but establish a convention:

1. Each cast3 package that exports `.cast3` types creates a
   file `src/CAST3_EXPORTS` listing the `.cast3` files it provides.

2. The m3makefile includes an explicit `cast3_search_path()` for
   each cast3 dependency, matching the CM3 `import()` list.

3. Document the convention: every `import("pkg")` that involves
   cast3 types must be paired with `cast3_search_path(...)`.

This is what the FP design already does.  The only issue is the
path is hardcoded with `TOP &` prefixes.

### Option C: All-in-One (MiniMIPS pattern)

Put all `.cast3` files in one `src/` directory.  No search paths,
no cross-package resolution needed.

**Works for MiniMIPS** (3 files).  **Does not scale** to the FP
design (30+ files across multiple independent pipelines).

## 5. fplib as a Standalone Package

The `fplib/src/m3makefile` currently has no `library()` or `program()`
call — it's an empty package.  `FPTypes.cast3` is a generic interface:
other packages instantiate it with concrete parameters (e.g.,
`SP = FPTypes(8, 23)` for single-precision).

**Can fplib produce anything useful?**

No.  `FPTypes.cast3` is a generic — it has no concrete types until
instantiated.  It is purely a compile-time artifact consumed by
the elaborator.  There is no M3 code to generate.

This is the correct behavior: type-only packages don't produce
artifacts.  They exist so other packages can resolve imports.

**Building fplib:**
```sh
cd cast3/designs/fp/fplib/src
cm3 -override
```
This succeeds with no output (no `library()` target).

## 6. Proposed Package Structure

The existing structure is already reasonable.  Recommended changes:

### Keep as-is (already correct)
- `fplib/` — type definitions (no library)
- `fp-add/` — combinational adder generic
- `fp-mul/` — multiplier interface
- `fp-convert/` — precision conversion
- `fp-add-pipeline/` — pipelined adder (self-contained)
- `fp-fma-pipeline/` — pipelined FMA (self-contained)
- `fp-instances/` — concrete instantiations

### Fix
- `fp-mul-pipeline/` — currently uses `FPPipelineTypes` from
  fp-add-pipeline.  Two options:
  1. Copy `FPPipelineTypes.cast3` into fp-mul-pipeline (preferred —
     eliminates cross-package dependency)
  2. Or keep the dependency and ensure the search path is correct

### Clean up
- Delete root-level `*.cast3` files (stale copies)
- Delete `pipeline/` directory (stale flat copies)
- Update `fp-add-sim/` search path to point to package dirs,
  not the root FP directory

### Add to m3overrides
Each FP package should be registered in the top-level `m3overrides`:
```quake
override("fplib", TOP & "/cast3/designs/fp/fplib")
override("fp-add", TOP & "/cast3/designs/fp/fp-add")
override("fp-add-pipeline", TOP & "/cast3/designs/fp/fp-add-pipeline")
% etc.
```

## 7. Recommendation

**Keep `cast3_search_path()` as the mechanism for cross-package
import resolution.**  It works, it's explicit, and it matches how
the build system currently operates.

Do NOT delete it — there is no alternative today.  CM3's `import()`
does not expose source paths to Quake, so automatic integration
is not feasible without modifying CM3 itself.

The FP design's package structure is already mostly correct.  The
main issues are:
1. Stale root-level files that should be deleted
2. Missing `m3overrides` entries for the FP sub-packages
3. `fp-add-sim` pointing to root dir instead of package dirs

These are cleanup tasks, not architectural changes.


## 8. What cast3c Needs from Imported Packages

*Added 2026-05-06.*

### The Import Resolution Path

When cast3c compiles `FPStim.cast3` containing `from SP import word`,
the resolution follows this path:

**Step 1: Build system (`cast3.tmpl` line 168).**
`cast3_process("FPStim")` invokes:
```
cast3c -c FPStim.cast3 -o . -search /path/to/fplib/src
```
The `-search` flag passes the colon-separated list accumulated by
`cast3_search_path()` calls in the m3makefile.

**Step 2: cast3c driver (`cast3c-driver.scm` line 3512).**
`cast3c-compile-one!` sets up the elaborator's search path:
```scheme
(elab-set-search-path!
  (append (list (file-directory root-file))
          search-path
          (list ".")))
```

**Step 3: Elaborator parses root file (`elab-util.scm` line 172).**
`parse-cast3-file` invokes `cast3fe` (the parser binary) on the
root file, producing an S-expression.

**Step 4: Elaborator encounters `from SP import word` during
declaration processing (`elab-util.scm` line 259).**
The `register-file-decls!` function walks the parsed S-expression.
When it hits `(from-import "SP" "word")`, it calls
`resolve-import-name!` (`elab-resolve.scm` line 1389).

**Step 5: File search (`elab-util.scm` line 90–103).**
`find-source-file` tries the search path with three naming
conventions:
1. `SP.cast3` (PascalCase — the actual filename)
2. `sp.cast3` (lowercase)
3. One level of subdirectory search

**Step 6: Parse the imported file (`elab-util.scm` line 223).**
`parse-cast3-file` invokes `cast3fe` on `SP.cast3`, producing
another S-expression AST.  This is cached in `*elab-parsed-files*`.

**Step 7: Register declarations (`elab-util.scm` line 246–364).**
`register-file-decls!` walks the imported file's S-expression
through four passes:
1. Process nested imports (demand-load SP's own dependencies)
2. Register generic interfaces/modules
3. Instantiate generics (interface-inst, derived-interface)
4. Build interface records and register modules

**Step 8: Build interface record (`elab-typecheck.scm` line 2406).**
`build-interface-record` extracts all type-def, const-def,
func-def, proc-def, etc. from the interface S-expression and
creates an interface-record binding all exported names.

### What Information Does cast3c Extract?

cast3c needs the **full parsed S-expression** of every imported
file.  Specifically:

1. **Type definitions** — `(type-def "word" (bits-type (int-lit 32)))`.
   Used for type checking, width computation, and M3 code
   generation.  This is the primary need.

2. **Constant definitions** — `(const-def "BIAS" (int-lit 127))`.
   Used for constant folding in generic instantiation and for
   represents-type encoding tables.

3. **Procedure/function signatures** — `(func-def "add" (formals ...)
   ret-type body)`.  Used for type checking at call sites
   (parameter mode enforcement, return type inference).

4. **Generic parameters** — `(params (param-nat "E") (param-nat "M"))`.
   Used to instantiate generics like `SP = FPTypes(8, 23)`.

5. **Represents-type encodings** — `(represents-type (enum-type ...)
   (encoding-explicit ...))`.  Used to generate pack/unpack code.

6. **Process type signatures** — `(type-opaque "T" (process-type
   (port "A" - (bits-type ...)) ...))`.  Used for port type
   checking in subcell instantiation.

The elaborator does NOT need the CHP bodies of imported processes.
It only needs the interface-level declarations (types, constants,
signatures, port types).

### Could This Come From a Compiled Artifact?

**In principle, yes.**  The elaborator needs interface-level
information, not implementation bodies.  This information could
be serialized to a file.

**What exists today:**

- **`.M3EXPORTS`** — CM3's package export file.  Lists M3
  interface names.  Contains no CAST-3 type information.
  Useless for cast3c.

- **Generated `.i3` files** (`m3__SP.i3`) — contain M3 type
  declarations, but these are in M3 syntax, not the
  S-expression AST format the elaborator needs.  Reverse-
  engineering the original CAST-3 types from M3 output would
  be fragile and lossy.

- **No `.sexp` artifact exists today.**  Nothing ships the
  elaborated interface in S-expression form.

**What would work:**

A new artifact: `SP.cast3i` (interface summary).  This would
contain the parsed S-expression of just the interface declaration
(no module body).  The build template would generate it during
`cast3_interface()` and ship it with `cm3 -ship`.

The elaborator would then check for `SP.cast3i` before falling
back to parsing `SP.cast3` from source.  This would:
- Eliminate re-parsing of source files across packages
- Allow type-only packages (like fplib) to ship a compiled artifact
- Integrate with CM3's package shipping mechanism

**Estimated effort:** Moderate.  Requires changes to:
1. `cast3.tmpl`: generate `.cast3i` during `cast3_interface()`
2. `elab-util.scm`: check for `.cast3i` before `.cast3`
3. `cast3.tmpl`: add `derived_interface()` to ship `.cast3i`

### How Does FCSP/cspc Handle This?

FCSP has no multi-file import system.  cspc loads a **single
monolithic S-expression** file (`.procs`) that contains the
complete process AST including all type definitions, function
definitions, and the CHP body — already resolved by the Java
front-end.

The loading path (`cspc.scm` lines 463–504):
```scheme
(set! *cell* (load-csp nm))         ;; read entire .procs file
(set! *data* (cadr *cell*))         ;; CSP code
(set! *cellinfo* (caddr *cell*))    ;; port definitions
(switch-proc! *data*)               ;; install in compiler state
```

There is no import resolution, no search path, no demand loading.
Everything arrives pre-resolved in one file.

This is what `cast3-to-csp.scm` produces: a single tuple
`(name (csp ...) (cellinfo ...))` that cspc can load directly.
The multi-file resolution happens entirely in the cast3c driver
and elaborator, before cspc ever sees the code.

### What Would It Take to Use CM3's Package System?

**Problem:** CM3's `import("pkg")` tells the Quake build system
where to find M3 `.i3`/`.m3` files for linking.  It does NOT:
- Tell cast3c where to find `.cast3` source files
- Expose the package's source directory path in Quake variables
- Ship any CAST-3-specific artifact

**Required changes for full integration:**

1. **New artifact type:** `.cast3i` (elaborated interface summary).
   Generated by `cast3_interface()`, shipped by `cm3 -ship`.

2. **Modified `find-source-file`:** After checking the search
   path for `.cast3` source, also check CM3's package pool for
   shipped `.cast3i` files.  CM3 ships to a known directory
   (`CM3_INSTALL/pkg/<name>/`), so the path is predictable.

3. **Modified `cast3.tmpl`:** `cast3_interface("SP")` would:
   - Parse `SP.cast3` → S-expression
   - Write the interface portion to `SP.cast3i`
   - Register `SP.cast3i` for shipping

4. **Downstream packages:** Replace `cast3_search_path(fplib/src)`
   with `import("fplib")`.  The elaborator would find `SP.cast3i`
   in the CM3 package pool.

**This is a clean design** but requires:
- Defining the `.cast3i` format (subset of parsed S-expression)
- Modifying the elaborator to read `.cast3i`
- Modifying `cast3.tmpl` to generate and ship `.cast3i`
- Rebuilding all packages with the new template

**Recommendation:** This is the right long-term direction, but
for now, `cast3_search_path()` works.  The `.cast3i` approach
should be implemented when the FP design moves to production
builds.
