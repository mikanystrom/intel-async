# Parallel Pipeline Compilation Plan

## Problem

When compiling the 9-process MIPS pipeline, each process takes
~25s through cspc's 9-pass compiler.  Sequential compilation:
9 × 25s = 225s for the cspc phase alone.  On a 12-core machine,
we should be able to compile all 9 in parallel for ~25s total.

The current `--parallel` flag in `run-pipeline-mips.sh` forks 9
`cast3c` processes but they all write to the same `build/src/`
directory.  The outputs collide:

- Each process writes generic type files (UInt32.i3/m3, etc.)
  that overwrite each other
- Each process writes CspDebug.i3 (identical but races)
- Each process writes an m3makefile (last writer wins, wrong)
- The merged output has inconsistent generic instantiations

## Solution: Per-Process Build Directories

```
build/
├── proc/                         ← per-process isolation
│   ├── Fetch/
│   │   └── build/src/
│   │       ├── m3__Fetch.m3      ← process module
│   │       ├── m3__Fetch.i3
│   │       ├── m3__Fetch.imports
│   │       ├── UInt32.i3         ← type generics this process needs
│   │       ├── UInt32.m3
│   │       ├── UInt33.i3
│   │       └── ...
│   ├── Decode/
│   │   └── build/src/
│   │       ├── m3__Decode.m3
│   │       └── ...
│   └── ... (9 directories)
└── src/                          ← merged output for cm3
    ├── m3__Fetch.m3              ← copied from proc/Fetch
    ├── m3__Decode.m3
    ├── ...
    ├── UInt32.i3                 ← deduplicated generics
    ├── UInt32.m3
    ├── m3makefile                ← generated from merged imports
    ├── m3overrides
    ├── MipsTest.m3               ← topology wiring
    └── CspDebug.i3
```

### Why This Works

The generic type files (UInt32.i3, UInt5.i3, etc.) are
**deterministic**: given the same width parameter, every cast3c
invocation produces identical output.  The `m3-write-int-intfs`
function in `codegen-m3.scm` generates them from templates.
Deduplication is therefore just "first-wins copy."

The process modules (m3__Fetch.m3, etc.) are unique per process.
No deduplication needed — just copy.

The `.imports` files list the type dependencies for each process.
The merge step unions them (with deduplication by type key).

## Implementation Steps

### Step 1: Make `(build-dir)` Configurable

**File:** `csp/src/codegen-m3.scm`, line 3451

**Current:**
```scheme
(define (build-dir) "build/src/")
```

**New:**
```scheme
(define *build-dir* "build/src/")
(define (build-dir) *build-dir*)
```

This allows `compile-one-process.sh` to set the build directory
per process before calling `do-m3!`:

```scheme
(set! *build-dir* "build/proc/Fetch/build/src/")
```

**Mode isolation:** This change is safe for FCSP — `*build-dir*`
defaults to `"build/src/"`, preserving existing behavior.  Only
explicit `set!` changes it.

### Step 2: Update `compile-one-process.sh`

**File:** `cast3/cast3c/tests/compile-one-process.sh`

Replace the current approach (all processes share `build/src/`)
with per-process isolation:

```sh
#!/bin/sh
# compile-one-process.sh — Compile one process in isolation.
# Usage: compile-one-process.sh <sexp-file> <proc-build-dir>
set -u

SEXP_FILE="$1"
PROC_BUILD="$2"       # e.g., build/proc/Fetch
PROC_NAME=$(basename "$SEXP_FILE" .sexp | sed 's/^proc-//')

M3UTILS="${M3UTILS:-$(cd "$(dirname "$0")/../../.." && pwd)}"
CAST3C="${CAST3C:-$M3UTILS/cast3/cast3c/ARM64_DARWIN/cast3c}"
CAST3C_DIR="$M3UTILS/cast3/cast3c"

# Create isolated build directory structure
mkdir -p "$PROC_BUILD/build/src"

# Symlink src/ so setup.scm can be loaded
ln -sf "$CAST3C_DIR/src" "$PROC_BUILD/src"

# Resolve sexp to absolute path
SEXP_ABS="$(cd "$(dirname "$SEXP_FILE")" && pwd)/$(basename "$SEXP_FILE")"

# Run cast3c in the isolated directory
cd "$PROC_BUILD"
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(set! *build-dir* \"build/src/\")
(cast3c-compile-design-file! \"$SEXP_ABS\")
(exit 0)
" > /tmp/compile-${PROC_NAME}-$$.log 2>&1
rc=$?

if [ $rc -ne 0 ]; then
    echo "compile-one-process: FAIL $PROC_NAME (exit $rc)" >&2
    tail -5 /tmp/compile-${PROC_NAME}-$$.log >&2
    exit 1
fi
echo "compiled: $PROC_NAME"
```

Key changes from current (line numbers refer to current file):
- Line 24: `$2` becomes `PROC_BUILD` (per-process directory)
- Lines 41-42: Create isolated dir structure instead of cd to shared
- Lines 46-49: Set `*build-dir*` in Scheme before compilation
- Each process gets its own `build/src/` under `build/proc/<Name>/`

### Step 3: Update Parallel Fork Loop in `run-pipeline-mips.sh`

**File:** `cast3/cast3c/tests/run-pipeline-mips.sh`, lines 491-546

Replace the current fork loop and imports merge with:

```sh
    if [ "${PARALLEL:-0}" = "1" ]; then
        echo "--- Parallel compilation: forking one cast3c per process ---"
        COMPILE_HELPER="$SCRIPT_DIR/compile-one-process.sh"
        PARALLEL_FAIL=0
        PIDS=""

        # Fork one cast3c per process, each in its own build dir
        for sexp_file in build/src/proc-*.sexp; do
            [ -f "$sexp_file" ] || continue
            PNAME=$(basename "$sexp_file" .sexp | sed 's/^proc-//')
            PROC_BUILD="build/proc/$PNAME"
            echo "  forking: $PNAME → $PROC_BUILD"
            CAST3C="$CAST3C" M3UTILS="$M3UTILS" \
                bash "$COMPILE_HELPER" \
                    "$(pwd)/$sexp_file" "$PROC_BUILD" &
            PIDS="$PIDS $!"
        done

        # Wait for all
        for pid in $PIDS; do
            wait $pid || PARALLEL_FAIL=$((PARALLEL_FAIL + 1))
        done
        if [ $PARALLEL_FAIL -gt 0 ]; then
            echo "FAIL $TEST — $PARALLEL_FAIL process(es) failed"
            fail=$((fail + 1))
            continue
        fi
        echo "--- All processes compiled ---"

        # ---- MERGE STEP ----
        # Copy process modules from per-process dirs to build/src/
        for proc_dir in build/proc/*/build/src; do
            [ -d "$proc_dir" ] || continue
            # Process modules: unique per process
            cp "$proc_dir"/m3__*.m3 build/src/ 2>/dev/null
            cp "$proc_dir"/m3__*.i3 build/src/ 2>/dev/null
            cp "$proc_dir"/m3__*.imports build/src/ 2>/dev/null
            # Generic type files: identical across processes (first-wins)
            cp -n "$proc_dir"/UInt*.i3 "$proc_dir"/UInt*.m3 build/src/ 2>/dev/null
            cp -n "$proc_dir"/SInt*.i3 "$proc_dir"/SInt*.m3 build/src/ 2>/dev/null
            cp -n "$proc_dir"/Node*.i3 "$proc_dir"/Node*.m3 build/src/ 2>/dev/null
            cp -n "$proc_dir"/CspDebug.i3 build/src/ 2>/dev/null
        done

        # Generate merged int-types from all .imports files
        # (same code as current — reads from build/src/m3__*.imports)
        ...
    fi
```

`cp -n` = do not overwrite.  Since all generic files are identical,
first-wins is correct.  Process modules have unique names so they
never collide.

### Step 4: No Changes to Topology Codegen

The topology wiring module (`MipsTest.m3`) is generated by
`cast3c-emit-toplevel-m3` in `cast3c-topology.scm`.  This runs
in the MAIN cast3c process (the one that reads the flat-design),
not in the per-process forks.  It writes directly to `build/src/`.
No changes needed.

### Step 5: No Changes to Sequential Path

The sequential path (`PARALLEL=0`) continues to use the existing
`cast3c-compile-design!` which compiles all processes in one cast3c
session.  The `*build-dir*` variable defaults to `"build/src/"`,
preserving current behavior.

## Expected Performance

| Phase              | Sequential  | Parallel (12 cores) |
|--------------------|-------------|---------------------|
| Elaboration        | 5s          | 5s (not parallelized)|
| Sexp generation    | 5s          | 5s (not parallelized)|
| cspc compilation   | 9 × 25s = 225s | max(25s) = 25s   |
| Merge              | —           | <1s                 |
| cm3 build          | 30s         | 30s (not parallelized)|
| Simulator run      | <1s         | <1s                 |
| **Total**          | **~265s**   | **~66s**            |
| **Speedup**        |             | **~4x**             |

The 4x speedup comes from overlapping 9 cspc compilations that
currently run sequentially.  The cm3 build cannot be parallelized
(single m3makefile, shared generic instantiation state).

## Verification

After implementation:

```sh
# Sequential baseline
rm -rf build && time bash tests/run-pipeline-mips.sh trivial
# → trivial: 42, time ~4:10

# Parallel
rm -rf build && time bash tests/run-pipeline-mips.sh --parallel trivial
# → trivial: 42, time ~1:06

# Correctness: compare M3 output
diff <(sort build-seq/src/m3__*.m3 | shasum) \
     <(sort build-par/src/m3__*.m3 | shasum)
# → identical

# Regression
bash cast3/scripts/check-cspc-no-regression.sh  # → 13/13
bash cast3/scripts/run-interp-tests.sh          # → 106/106
bash cast3/cast3c/tests/run-all-mips.sh         # → 7/7
```

## Risk Assessment

- **Low risk:** `*build-dir*` change is additive; defaults preserve
  existing behavior.  FCSP regression covers the shared codegen.
- **Medium risk:** `cp -n` deduplication assumes identical generics.
  This is guaranteed by the deterministic codegen, but should be
  verified with checksums on first implementation.
- **No risk to sequential path:** The `PARALLEL=0` code path is
  completely unchanged.
