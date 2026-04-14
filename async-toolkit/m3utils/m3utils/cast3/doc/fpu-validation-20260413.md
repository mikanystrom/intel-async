# FPU Skeleton Validation — 2026-04-13

**Validator**: Agent A
**Files**: `cast3/designs/fp/fp_types.cast3`, `fp_add.cast3`,
`fp_add_sp.cast3`, `fp_add_test.cast3`

---

## 1. Parse

| File | Status |
|------|--------|
| fp_types.cast3 | PASS |
| fp_add.cast3 | PASS |
| fp_add_sp.cast3 | PASS |
| fp_add_test.cast3 | PASS |

All 4 files parse cleanly with the rebuilt parser binary.

## 2. Elaborate

| Test | Status | Notes |
|------|--------|-------|
| fp_add standalone | PASS | Produces process FPAdd.T with 5 ports |
| fp_add_test multi-file | PASS | Resolves FPAdd import, creates subcell + env |
| fp_types generic | PASS | Elaborates as empty flat-design (no process) |
| fp_add_sp import | PASS | Resolves FPAdd, re-exports type alias |

Multi-file elaboration resolves imports correctly:
- `fp_add_test` imports `FPAdd` → finds `fp_add.cast3` via search path
- Subcell `adder : new FPAdd.T(...)` instantiates correctly
- 5 channel declarations, 1 instance, 1 env block in output

## 3. Interpret

| Test | Status | Notes |
|------|--------|-------|
| fp_add standalone | PASS | Starts process, waits for input on A |
| fp_add_test multi-file | FAIL | Cache conflict: interp.scm overrides hash-table caches |

The standalone adder runs through the interpreter correctly:
the process starts, blocks on `A?a` (no input provided).

The multi-file test (`--interp` on fp_add_test) fails because
`interp.scm` redefines `*elab-parsed-files*` as an alist `'()`
which conflicts with the hash-table from the elaborator's Phase 5.
When the interpreter triggers a second elaboration (for the
imported file), it calls `'()` as a procedure and crashes.

This is a known interp/elaborator cache conflict, not an FPU issue.

## 4. Issues Found

1. **Interp/elaborator cache conflict** (pre-existing): loading
   `interp.scm` after `elaborate.scm` clobbers the hash-table
   caches with alist initializations. Fix: either (a) interp.scm
   should not reinitialize elaborator caches, or (b) the `--interp`
   path should preserve the hash-table caches.

2. **Generic cross-file instantiation**: works for the standalone
   `FPTypes(E, M)` generic but not yet tested with `FPAdd(E, M)`
   instantiated from another file. The current skeleton uses
   concrete types (bits[32]) to avoid this gap.

## 5. Assessment

The CAST-3 infrastructure handles the FPU type structure well:

- **Generics**: `FPTypes(E : nat, M : nat)` with expression-based
  widths (`bits[1 + E + M]`) parse and elaborate correctly.
- **Records**: `fp_unpacked` and `fp_flags` with multiple typed
  fields work.
- **Enums**: `round_mode = { RNE, RTZ, RDN, RUP }` works.
- **Multi-port processes**: 5-port adder parses, elaborates, and
  runs through the interpreter.
- **Multi-file imports**: cross-file module resolution works.
- **Env blocks**: test harness with driver environment works.

**Ready for Phase 1b**: the skeleton provides a working starting
point for implementing the actual IEEE 754 addition algorithm.
The FPU's type hierarchy, port structure, and test harness are
all in place.
