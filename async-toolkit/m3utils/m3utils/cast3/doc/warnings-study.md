# Compiler Warnings Study (#51)

**Date:** 2026-05-06
**Author:** Agent D

## Summary

A clean MiniMIPS build produces **6,187 unique warnings** across
the full dependency chain.  Breakdown:

| Source                     | Warnings | Notes                           |
|----------------------------|----------|---------------------------------|
| SchemeStubs (auto-gen)     | 4,588    | sstubgen code generator issue   |
| cspc/cspsimlib (shared)    |   356    | hand-written M3 in csp/         |
| Generated code (m3__*)     |    98    | cast3c code generator issue     |
| cspgrammar (shared)        |     5    | hand-written M3 in cspgrammar/  |
| Other (misc shared libs)   | 1,140    | mdd, bdd, cit_util, etc.        |

The **98 MiniMIPS-specific warnings** are all in generated code
(`m3__MipsSeq.m3`, `m3__MipsSeq.i3`, `m3__ResetDriver.m3`).

## MiniMIPS-Specific Warnings (98 total, all generated code)

### Category 1: Unused integer type imports in .i3 (19 warnings)

```
m3__MipsSeq.i3: UInt66, SInt8, UInt10, UInt40, UInt39, UInt46,
  UInt45, UInt25, UInt9, UInt29, UInt27, UInt18, UInt17, UInt64,
  UInt2, UInt35, UInt34, UInt65, SInt34
```

**Cause:** The code generator (`cast3c-driver.scm`, `codegen-m3.scm`)
emits IMPORT lines for every integer type width encountered in type
analysis, but many are only used internally for intermediate
calculations and never appear in the interface.

**Fix:** Track which types are actually referenced in the interface
body.  Only emit IMPORT for types that appear in declarations or
procedure signatures.  **Effort: moderate** (codegen change in
`emit-m3-interface` or the type collector).

### Category 2: Unused UIntN/SIntN/UIntNOps imports in .m3 (48 warnings)

```
m3__MipsSeq.m3: UInt1Ops, UInt8Ops, UInt31Ops, UInt33Ops, UInt4Ops,
  UInt34Ops, UInt66Ops, SInt8Ops, UInt10Ops, UInt40Ops, UInt39Ops,
  UInt46Ops, UInt45Ops, UInt25Ops, UInt9Ops, UInt29Ops, UInt27Ops,
  UInt18Ops, UInt17Ops, UInt64Ops, UInt7Ops, UInt2Ops, UInt35Ops,
  UInt65Ops, SInt34Ops, UInt1, UInt26
m3__ResetDriver.m3: UInt1Ops, UInt1
```

**Cause:** Same as above but for the module body.  The Ops modules
provide arithmetic operations (`Add`, `Sub`, `Mul`, etc.) for each
width.  Many widths are imported "just in case" but never used.

**Fix:** Same approach — track actual usage, emit only needed imports.
**Effort: moderate** (same codegen change).

### Category 3: Unused struct pack/unpack/assign functions (30 warnings)

```
m3__MipsSeq.m3: struct_m3__hilo_result_{unpack_wide, unpack_native,
  pack_wide, pack_native, initialize, assign} (6)
  Same pattern for: load_result (6), jump_result (6),
  branch_result (6), alu_result (6)
```

**Plus field-level struct functions (14 warnings):**
```
m3__MipsSeq.m3: struct_m3__jtype_fields_{unpack_wide, pack_wide,
  pack_native, initialize, assign} (5)
  struct_m3__itype_fields_{same} (5)
  struct_m3__rtype_fields_{same} (4)
```

**Cause:** The struct code generator emits a full set of pack/unpack/
assign helper procedures for every record type, regardless of which
are actually called.

**Fix:** Either (a) suppress generation of unused helpers via usage
analysis, or (b) mark them with `<*UNUSED*>` pragma in the generated
code.  Option (b) is simpler.  **Effort: trivial** (add pragma to
codegen template for struct helpers).

### Category 4: Unused `bindings` variable (4 warnings)

```
m3__MipsSeq.m3 lines 2921, 3712, 5316, 5431: not used (bindings)
```

**Cause:** The codegen emits a `bindings` local variable for subcell
instantiation but doesn't always reference it (when the subcell has
no port bindings or when bindings are handled differently).

**Fix:** Conditionally emit `bindings` only when there are actual
port bindings to process.  **Effort: trivial** (codegen change).

### Category 5: Unused variable `m3__syscall_num` (1 warning)

```
m3__MipsSeq.m3 line 593: not used (m3__syscall_num)
```

**Cause:** A local variable is declared in the compiled CHP body
but the code path that uses it was optimized away or the variable
is only assigned but never read.

**Fix:** Investigate whether this is a dead code issue or a real
bug (variable should be used but isn't).  **Effort: trivial** if
dead code; **moderate** if a bug.

### Category 6: Large parameter by value (1 warning)

```
m3__MipsSeq.m3 line 3037: Large parameter passed by value (65536 bytes) (m3__mem)
```

**Cause:** The memory array (`mem : array[0..65535] of bits[8]`) is
passed by value to a procedure, copying 64KB on every call.

**Fix:** Pass by VAR reference instead.  This requires a codegen
change: when an array formal exceeds a threshold, emit `VAR` mode
instead of value mode.  **Effort: moderate** (codegen change +
verify no aliasing issues).

## SchemeStubs Warnings (4,588 total)

All from auto-generated code by `sstubgen` (the Scheme stub
generator from m3-scheme).

### Top categories:
| Count | Warning | Fix |
|-------|---------|-----|
| 1,556 | `not used (interp)` | Suppress unused param in template |
|   983 | `not used (excHandler)` | Same |
|   390 | `potentially unhandled exception: Scheme.E` | Add TRY/EXCEPT in template |
|   323 | `exception is never raised: Scheme.E` | Remove unnecessary RAISES |
|   272 | `not used (args)` | Same as interp |
|   267 | `not used (obj)` | Same |
|   267 | `not used (narrow)` | Same |
|    76 | `unreachable statement` | Dead code in template |
|    76 | `not used (value)` | Same |

**Fix:** All 4,588 warnings are fixable by modifying **one file**:
the sstubgen template in `~/cm3-git/m3-scheme/sstubgen/`.  This is
a CM3 tool change, not a CAST-3 change.  **Effort: moderate**
(changes to sstubgen's M3 code generation templates).

**Impact:** Fixing sstubgen would eliminate 74% of all warnings
across every build, not just MiniMIPS.

## Shared Library Warnings (356 in cspc/cspsimlib)

### Files with most warnings:

| File              | Count | Categories |
|-------------------|-------|------------|
| codegen_m3.m3     | 86    | not used (args, interp, self, etc.) |
| cspc.m3           | 72    | not used (args, interp) |
| CspcCompiled.m3   | 53    | not used (args, a_0, a_1) |
| passes.m3         | 52    | not used (args, interp) |
| bigint.m3         | 51    | not used (args, interp) |
| CspWorker.m3      | 44    | unhandled exceptions |
| cspbuild.m3       | 42    | not used (args, interp) |
| higher_order.m3   | 36    | not used (args, interp) |
| vars.m3           | 28    | not used (args, interp) |
| visit.m3          | 25    | not used (args, interp) |

### Warning types in shared libs:

1. **`not used (args/interp/self/a_0/a_1)`** (~250 warnings) —
   These are in mscheme-callable Scheme functions (`Smodule` stubs)
   where the M3 function signature requires `args` and `interp`
   parameters but some functions don't use them.  Fix: add
   `<*UNUSED*>` pragmas.  **Effort: trivial but tedious** (one
   per function).

2. **`potentially unhandled exception`** (~60 warnings) — In
   `CspWorker.m3`, `CspSimUtils.m3`, `CspMaster.m3`.  These are
   I/O operations (TCP, file, text parsing) that can raise
   `IP.Error`, `Wr.Failure`, `Rd.EndOfFile`, `TextReader.NoMore`,
   `FloatMode.Trap`, `Lex.Error`.  Fix: add TRY/EXCEPT blocks.
   **Effort: moderate** (need to decide error handling strategy).

3. **`exception is never raised: Scheme.E`** (~15 warnings) —
   Functions declared with `RAISES {Scheme.E}` that never actually
   raise it.  Fix: remove the RAISES clause.  **Effort: trivial**.

4. **`not used` for various M3 library imports** (~30 warnings) —
   Unused `IMPORT` statements.  Fix: remove the import.
   **Effort: trivial**.

## Recommended Fix Order

### Phase 1: Zero-cost wins (estimate: 1 hour)
1. **Generated struct helpers:** Add `<*UNUSED*>` pragma to the
   codegen template for pack/unpack/assign helpers.  Eliminates
   30+ warnings per design.
2. **Unused `bindings` variable:** Conditional emit in codegen.
   Eliminates 4 warnings.
3. **sstubgen `exception is never raised`:** Remove unnecessary
   RAISES clauses.  Eliminates 323 warnings.

### Phase 2: Codegen import tracking (estimate: 2-3 hours)
4. **Track actual type usage in codegen:** Only emit IMPORTs for
   UIntN/UIntNOps that are actually referenced in the body.
   Eliminates 67 warnings per design.

### Phase 3: sstubgen template fix (estimate: 4 hours)
5. **Fix sstubgen templates:** Add `<*UNUSED*>` for `interp`,
   `args`, `obj`, `excHandler`, `narrow`, `value`.  Fix unreachable
   code.  Add TRY/EXCEPT for Scheme.E.  Eliminates 4,588 warnings.
   **This is a CM3 change** (requires rebuilding sstubgen).

### Phase 4: Shared library cleanup (estimate: 3-4 hours)
6. **CspWorker.m3 exception handling:** Add proper TRY/EXCEPT
   for I/O operations.
7. **cspc/codegen_m3 unused params:** Add `<*UNUSED*>` pragmas
   to mscheme-callable functions.

### Phase 5: Design issues (estimate: 2 hours)
8. **Large parameter by value:** Change codegen to emit VAR for
   large arrays.  Needs care to verify no aliasing.
9. **Investigate `m3__syscall_num`:** Determine if dead code or bug.

## Notes

- **All 98 MiniMIPS-specific warnings are in generated code.**
  No hand-written MiniMIPS M3 code exists.  All fixes are codegen
  changes in `cast3c-driver.scm` or `codegen-m3.scm`.

- **The `<*UNUSED*>` pragma** is the standard CM3 way to suppress
  "not used" warnings: `<*UNUSED*> VAR x := 0;`

- **SchemeStubs warnings dominate** (74% of total).  Fixing
  sstubgen would have the biggest impact across all builds.

- **cspgrammar warnings** (5 total) are `not used (SchemeSymbol)`
  and `not used (SchemeObject)` in `CspStructDeclarator.m3` — trivial
  to fix by removing the imports.
