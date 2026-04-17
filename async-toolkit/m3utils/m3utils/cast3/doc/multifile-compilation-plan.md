# Multi-File Compilation Plan for cast3c

Date: April 16, 2026.
Agent: C (parser/grammar/surface).

## 1. Current State

### What the elaborator already does

The elaborator (`cast3/elaborate/src/elaborate.scm`) supports multi-file
import resolution through demand-loading:

1. **`resolve-file-import!`** (line 225): when an `import X` is
   encountered, the elaborator searches for `X.cast3` on a configurable
   search path, parses it via `cast3fe`, caches the result in
   `*elab-parsed-files*`, and registers all declarations into the global
   environment via `register-file-decls!`.

2. **Cycle detection**: `*elab-loading-files*` stack prevents infinite
   recursion on import cycles.

3. **`elaborate-design`** (line 3362): top-level entry point that
   elaborates the root file (which triggers demand-loading of all
   imports), then collects processes from cached modules into a merged
   `(flat-design ...)` S-expression.

4. **7/7 multifile parse tests pass** (in `cast3/tests/multifile/`):
   two_file_basic, shared_types, qualified_access, from_import,
   transitive_import, cycle_detection, and 5 adversarial tests.

The elaborated output is a single `(flat-design ...)` S-expression
containing all processes, type-defs, const-defs, func-defs from all
imported files — merged into one tree.

### What cast3c does today

cast3c has two compilation modes:

1. **Single-process** (`cast3c-compile-file!`, line 1071):
   reads one `.sexp` file, extracts one process, runs the 9-pass
   cspc compiler, emits one M3 module.

2. **Multi-process** (`cast3c-compile-design!` via topology, line 571):
   reads a `(flat-design ...)` S-expression containing multiple
   processes + a top-level process with subcells.  Extracts the
   topology (channels, instances), compiles each leaf process
   separately via `cast3c-compile-sexp!`, then generates a top-level
   M3 `SimMain` module that wires everything together.

### What cspc does

cspc's `drive!` (in `csp/src/driver.scm`) works differently:

- Reads a `.procs` file listing all process instances with their
  module names and port bindings
- Each module has a pre-materialized `.scm` file (the cell info)
- Loads all `.scm` files, compiles each module independently
- Uses `CspCompilerDriver.T` (M3 object) to generate the builder

cspc's model is compile-each-module-separately + link-at-M3-level.
The `.procs` file is the topology specification.

### The gap

cast3c can't compile the factored MIPS because:

1. **No file-to-flat-design pipeline**: cast3c reads a single `.sexp`
   but has no way to parse multiple `.cast3` files, resolve imports,
   and produce the merged `(flat-design ...)`.

2. **No generic instantiation**: the factored MIPS uses
   `ArithOps(32)` and `MipsExecute` with qualified references like
   `MipsArith.MASK` and `MipsExecute.exec_rtype(...)`.  The elaborator
   must resolve these to concrete values/procedures.

3. **No qualified constant/procedure resolution**: `MipsArith.MASK`
   needs to resolve to the value of `MASK` in the `ArithOps(32)`
   instantiation.  `MipsExecute.exec_rtype(...)` needs to inline or
   link to the procedure body.

## 2. Architecture Options

### Option A: Elaborate first, compile the flat result

```
cast3fe ──parse──> S-expr ──elaborate──> flat-design ──cast3c──> M3
```

**Flow**:
1. Parse the root `.cast3` file with `cast3fe`
2. Run `elaborate-design` (which demand-loads all imports)
3. The output is one `(flat-design ...)` with all processes,
   types, constants, and procedures merged
4. Feed this flat-design to `cast3c-compile-design!`

**Pros**: Minimal cast3c changes. The elaborator already handles
import resolution, generic instantiation, type checking, and
produces the exact format cast3c expects.

**Cons**: The elaborator must fully handle all generic features
(instantiation, qualified access, constant folding across modules).
Some of these are incomplete.

### Option B: Compile each module separately, link at M3 level

```
cast3fe ──parse──> S-expr ─┐
cast3fe ──parse──> S-expr ─┼──cast3c per module──> M3 modules ──cm3──> binary
cast3fe ──parse──> S-expr ─┘
```

**Flow**:
1. Parse each `.cast3` file independently
2. Compile each module to M3 independently (like cspc does)
3. Generate a top-level M3 module that instantiates and wires

**Pros**: Follows cspc's proven model. Incremental compilation
(only recompile changed modules).

**Cons**: Major new infrastructure. Must handle cross-module
references at M3 level. Generic instantiation must produce
concrete M3 modules.

### Option C: Hybrid — elaborate to flat, but compile incrementally

This is what the topology compiler already does: given a flat-design,
it compiles each leaf process independently via `cast3c-compile-sexp!`,
then generates a top-level wiring module.

The key insight: **Option A is the natural extension of Option C**.
The topology compiler already handles multi-process compilation.
It just needs a better front-end that produces the flat-design from
multiple source files.

## 3. Recommended Approach: Option A (Elaborate First)

### Rationale

1. The elaborator already works for multi-file (7/7 tests pass)
2. cast3c's topology compiler already handles multi-process flat-designs
3. The gap is small: connect elaborator output to cast3c input
4. Generic instantiation is the elaborator's job, not the compiler's

### Concrete Steps

#### Step 1: Add `cast3c-compile-multifile!` entry point (~50 LOC)

In `cast3c-driver.scm`, add a function that:
1. Takes a root `.cast3` path
2. Invokes `cast3fe` to parse it
3. Loads the elaborator (`cast3/elaborate/src/elaborate.scm`)
4. Calls `elaborate-design` to get the flat-design
5. Passes the flat-design to `cast3c-compile-design!`

```scheme
(define (cast3c-compile-multifile! root-cast3-path)
  (let* ((root-sexp (parse-cast3-file root-cast3-path))
         (flat (elaborate-design root-sexp)))
    (cast3c-compile-design! flat)))
```

**File**: `cast3/cast3c/src/cast3c-driver.scm`
**LOC**: ~50 (including error handling, search path setup)

#### Step 2: Wire elaborator into cast3c's mscheme environment (~30 LOC)

The elaborator is loaded by mscheme. cast3c's `setup.scm` needs to
also load the elaborator when multi-file compilation is requested.

```scheme
;; In cast3c/src/setup.scm:
(load "cast3c-elaborate-bridge.scm")  ;; new file
```

**File**: `cast3/cast3c/src/cast3c-elaborate-bridge.scm` (new)
**LOC**: ~30 (load elaborate.scm, configure search paths)

#### Step 3: Handle generic instantiation in the elaborator (~200 LOC)

The elaborator's `resolve-file-import!` already handles simple
imports. For generics (`ArithOps(32)`), the elaborator needs:

1. **Interface instantiation**: `interface MipsArith = ArithOps(32);`
   — substitute `N=32` into `ArithOps`'s body, producing concrete
   const-defs and func-defs.

2. **Qualified constant resolution**: `MipsArith.MASK` → fold to
   the concrete value `2**32 - 1 = 4294967295`.

3. **Qualified procedure resolution**: `MipsArith.sign_ext(x, n)` →
   inline the procedure body with `MASK` and `SIGN_BIT` resolved.

The elaborator's `eval-const` already handles arithmetic folding.
The main work is the interface-instantiation pass.

**File**: `cast3/elaborate/src/elaborate.scm` (extend)
**LOC**: ~200

#### Step 4: Extend the topology to handle procedures (~100 LOC)

Currently, `cast3c-compile-design!` handles processes (with CHP
bodies) but procedures are handled per-process by
`cast3c-compile-procedures`. For the factored design, procedures
from `MipsExecute` are called by the process in `MipsSeq`.

The flat-design from the elaborator should contain func-defs at the
top level (alongside process definitions). The existing function
inlining pass (`cast3c-register-funcs!` + `cast3c-inline-func-calls`)
already handles this — it just needs to see the func-defs.

If the elaborator's flat-design includes func-defs from imported
modules, the existing machinery should work without changes.

**File**: May need no changes if the elaborator includes func-defs.
**LOC**: 0–100 (depending on whether func-defs need explicit merging)

#### Step 5: Test harness for the factored MIPS (~80 LOC)

A new script that:
1. Sets the search path to `cast3/designs/minimips/`
2. Calls `cast3c-compile-multifile!` on `minimips_seq.cast3`
3. Generates UInt modules and m3makefile
4. Builds with `cm3 -override`
5. Runs the 7 hex tests

**File**: `cast3/cast3c/tests/run-factored-mips.sh` (new)
**LOC**: ~80

### Dependency Graph

```
Step 1 (driver entry) ←── Step 2 (elaborator bridge)
                       ←── Step 3 (generic instantiation)
                       ←── Step 4 (procedure handling)
Step 5 (test harness) ←── Steps 1–4
```

Steps 1–2 can be done independently of step 3.
Step 3 is the hardest (generic instantiation).
Step 4 is likely free if step 3 produces good output.

### Estimated Total

| Step | LOC | Difficulty | Owner |
|------|-----|-----------|-------|
| 1. Driver entry point | 50 | Easy | Agent C or D |
| 2. Elaborator bridge | 30 | Easy | Agent C or D |
| 3. Generic instantiation | 200 | Hard | Agent A (elaborator) |
| 4. Procedure handling | 0–100 | Medium | Agent D |
| 5. Test harness | 80 | Easy | Agent D |
| **Total** | **~460** | | |

## 4. Acceptance Test

The factored MIPS design (4 files from REFERENCE_STRUCTURE.cast3):

```
cast3/designs/minimips/arith_ops.cast3       →  ArithOps(N)
cast3/designs/minimips/minimips_types.cast3  →  MipsTypes
cast3/designs/minimips/mips_execute.cast3    →  MipsExecute
cast3/designs/minimips/minimips_seq.cast3    →  MipsSeq (root)
```

With import graph:
```
MipsSeq → MipsTypes, MipsExecute, MipsArith
MipsExecute → MipsTypes, MipsArith
MipsArith = ArithOps(MipsTypes.wordsize)
```

The test passes when:
1. `cast3c-compile-multifile! "minimips_seq.cast3"` produces M3 code
2. `cm3 -override` builds a simulation binary
3. All 7 MIPS hex tests (trivial, arith, branch, loop, jal, memory,
   count10) produce correct output

## 5. Risks and Mitigations

| Risk | Mitigation |
|------|-----------|
| Generic instantiation is incomplete | Start with non-generic factoring: MipsTypes + MipsSeq (no generics). Add generics as step 3. |
| Elaborator doesn't produce correct flat-design | Use the existing 7/7 multifile tests as validation. Extend with a 2-module MIPS test first. |
| Function inlining across modules fails | The existing inline pass already works for within-file functions. Cross-module should be the same once func-defs are in the flat-design. |
| cspc regression from elaborator changes | The elaborator is not a shared cspc file — it's cast3-specific. No Mode Isolation risk. |

## 6. Non-Goals

- Separate compilation (compile modules independently, link later) —
  this is cspc's model and requires infrastructure we don't need yet.
- Incremental compilation (only recompile changed files) — desirable
  but not necessary for the acceptance test.
- Module-level type checking (verify that module satisfies interface) —
  the elaborator already does this for the test cases that pass.
