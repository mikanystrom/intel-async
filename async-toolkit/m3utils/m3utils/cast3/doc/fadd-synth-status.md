# FP Add Synthesis Pipeline Status (Phase 3.5)

**Date:** 2026-06-10

## Executive Summary

The synthesis pipeline is **not yet ready** for FP add designs.
Several infrastructure issues block end-to-end synthesis:

1. **No standalone synthesis driver** — synthesis requires the full
   elaborator environment (SchemeStubs for `Atom.Hash`, `Text.Hash`,
   etc.), which is only available in compiled binaries (cast3c, cspc,
   cast3interp), not standalone mscheme.

2. **`collect-vars` crash on short var1 nodes** — fixed in this commit.
   The `(cadddr decl)` call assumed all `var1` nodes have an init field,
   but some have only 3 elements `(decl1 (id name) type)`.

3. **Variable name format mismatch** — `collect-vars` produces variable
   names as strings (via `symbol->string`), but some elaborator paths
   produce name nodes that aren't `id` nodes.  `sv-ident` then receives
   a non-string and crashes.

4. **FP pipeline is generic** — `FPUnpack(E : nat; M : nat)` requires
   instantiation before synthesis.  The synthesis pipeline does not yet
   handle generic instantiation — it expects a concrete elaborated
   process.

## Infrastructure Findings

### How synthesis currently works

The synthesis path in `verify-design.sh` uses standalone mscheme:
```
mscheme -e '(load "elaborate.scm") (load "synth-rtl.scm")
            (synth-file "input.sexp" "output/")'
```

This only works when mscheme has SchemeStubs for `Atom`, `Text`, etc.
The installed mscheme (`/Users/mika/cm3/install/bin/mscheme`) does NOT
have these stubs.  Synthesis can only run through:
- `cast3c eval "..."` — which has all stubs from cspclib
- A specially-built mscheme with SchemeStubs (not currently available)

### cast3c as synthesis host

`cast3c eval` can load and run the elaborator + synth-rtl.scm:
```bash
cast3c eval '(load "elaborate.scm") (load "synth-rtl.scm")
             (synth-file "input.sexp" "/tmp")'
```

This loads the full cspc infrastructure first, then loads the
elaborator on top.  It works but requires careful load ordering
(30+ files must be loaded, all node-*.scm files, types.scm, env.scm,
generics.scm, elab-*.scm, elaborate.scm, synth-rtl.scm).

### What was tested

1. **Parse:** `FPUnpack.cast3` parses correctly → sexp output OK.
2. **Elaborate:** Requires instantiation for generics — cannot elaborate
   a generic interface without concrete parameter values.
3. **Synthesis (Source.cast3 — simplest design):**
   - Parse: OK
   - Elaborate: loads but hits `collect-vars` crash (fixed)
   - After fix: hits `sv-ident` crash (name format mismatch)
   - Root cause: elaborated var1 nodes don't always wrap names in
     `(id ...)` nodes; some are bare symbols or strings.

## Bugs Fixed

### `collect-vars` crash on short var1 nodes

**File:** `synth-rtl.scm` line 507
**Bug:** `(cadddr decl)` crashes when `decl` has only 3 elements.
**Fix:** Guard with `(if (and (pair? (cdddr decl)) (not (null? (cdddr decl)))) (cadddr decl) 'none)`.

## Remaining Blockers

### Blocker 1: Variable name format

`collect-vars` expects `(var1 (decl1 (id NAME) TYPE INIT))` but the
elaborator sometimes emits `(var1 (decl1 NAME TYPE INIT))` where
NAME is a bare symbol or string, not an `(id ...)` node.  The
`(if (id? name-node) ...)` branch handles this, but falls through
to keeping the raw node, which `sv-ident` can't process.

**Fix needed:** In `collect-vars`, handle bare symbol/string names:
```scheme
(name (cond ((id? name-node) (symbol->string (id-name name-node)))
            ((symbol? name-node) (symbol->string name-node))
            ((string? name-node) name-node)
            (else "?")))
```

### Blocker 2: Generic instantiation

FP pipeline designs are parameterized (`FPUnpack(E, M)`).  The
synthesis pipeline expects a concrete elaborated process.  To
synthesize FP add, we need a derived interface like:
```
interface FPUnpackSP = FPUnpack(8, 23);
```
and synthesize that instantiation.

### Blocker 3: Multi-file elaboration

The FP pipeline imports `FPPipelineTypes` (shared type definitions).
The elaborator's `synth-file` entry point does single-file
elaboration.  Multi-file elaboration requires `elab-set-search-path!`
to find imported interfaces.

### Blocker 4: Record types in synthesis

`FPUnpack` uses records (`fp_ieee_fields`, `stage1_fields`) with
`pack`/`unpack` operations.  The SV emitter needs to handle:
- Record type declarations → SV struct or packed type
- `unpack(bits, RecordType)` → bit-field extraction
- `pack(record)` → bit-field packing
- `member-access` → field access

The current SV emitter handles basic sends/recvs/assigns but does
NOT handle record operations.

## Path Forward

1. **Fix Blocker 1** (variable name format) — mechanical fix in
   `collect-vars`, ~3 lines.
2. **Fix Blocker 3** (multi-file) — already works via
   `elab-set-search-path!`; just needs proper invocation.
3. **Fix Blocker 2** (generics) — create concrete `FPUnpackSP.cast3`
   derived interface, then synthesize that.
4. **Fix Blocker 4** (records) — requires significant work in the SV
   emitter.  This is the main gap for FP synthesis.

### Recommended next step

Synthesize a simpler non-generic, non-record design first (e.g., the
counter or buffer) to validate the pipeline end-to-end.  Then add
record support incrementally.
