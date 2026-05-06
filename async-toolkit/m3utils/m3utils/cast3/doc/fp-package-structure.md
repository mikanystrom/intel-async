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
