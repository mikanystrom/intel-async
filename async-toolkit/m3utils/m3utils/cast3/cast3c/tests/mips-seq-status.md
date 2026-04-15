# MIPS Sequential Compilation Status

**Date:** April 15, 2026
**Agent:** D
**File:** `cast3/designs/minimips/mips_seq.cast3` (687 lines)

## Parse Status

`cast3fe` cannot parse `mips_seq.cast3` directly due to `-nat` type
annotations in procedure parameter types (line 159: `procedure
sign_ext(x : -nat; n : -nat) : nat`).  The parser does not support
the `-nat` syntax (negatable natural, a CHP-3 extension).

**Workaround:** `sed 's/-nat/nat/g'` produces a file that parses
successfully (434-line S-expression).

## Compilation Status

### Phase 1: Adapter (cast3c-adapter.scm) — PASS

The adapter converts the CHP-3 S-expression to cspc format:
- 3 ports (LoadAddr+, LoadData-, Result+) correctly extracted
- 10 type definitions found (3 record types registered: rtype_fields,
  itype_fields, jtype_fields)
- Warnings: named types (opfield, regidx, shamt, funct, jimm) resolve
  to unbounded integer (type aliases not yet implemented)

**Fixes made this session:**
- Added `bit-xor` / `bit-not` expression handling
- Added `simple-if` statement handling (CHP-3 `#[guard -> body]`)
- Changed `bool-type` → `(integer #f #f 1 ())` (1-bit unsigned)
- Changed `bool-lit` → `0`/`1` (integer, not Scheme boolean)
- Changed `simple-if` → `if` (not `local-if`, which only supports
  simple-value guards)

### Phase 2: compile! (9-pass pipeline) — PASS

All 9 passes complete:
1. Desugaring / uniquification — OK
2. Expression sequencing — OK
3. Function inlining — `unpack` not found (treated as intrinsic)
4. Type evaluation — OK (integer ranges computed)
5. Block extraction — OK
6. Liveness computation — OK
7-9. Simplification passes — reach fixed point

### Phase 3: do-m3! (code generation) — FAIL

**Failure point:** `m3-write-blocks` in codegen-m3.scm

**Root cause:** `unpack` calls remain as `(call-intrinsic unpack ...)`
after compilation.  cspc's code generator does not know how to emit
M3 code for `call-intrinsic unpack`.

`unpack` is a CHP-3 built-in that decomposes a bit vector into a
record's fields by bit slicing:
```
rf := unpack(instr)   // R-type: 6+5+5+5+5+6 = 32 bits
```

**What's needed:** The adapter (or a pre-adapter pass) must expand
`unpack(x)` into explicit bit-slice assignments:
```
rf.op := (instr >> 26) & 0x3F;
rf.rs := (instr >> 21) & 0x1F;
...
```
This requires the record type definition (field names and widths),
which is already available from `cast3c-records.scm`.

### Phase 4: Procedure compilation — NOT REACHED

Procedures (`sign_ext`, `signed_lt`, `arith_shr`, `add_overflows`,
`sub_overflows`) are not yet compiled because:
1. The parser rejects `-nat` type annotations
2. Even with `sed` fix, `cast3c-compile-procedures` reports "no
   procedure declarations found" — the procedure-def S-expression
   format from cast3fe may not match what cast3c-procedures expects

## Summary of Blocking Issues

| Issue | Severity | Component |
|-------|----------|-----------|
| `unpack` not lowered to bit-slice | BLOCKING | cast3c-adapter |
| `-nat` type not parsed | HIGH | cast3fe parser |
| Procedure extraction from sexp | HIGH | cast3c-procedures |
| Type aliases (opfield, etc.) | MEDIUM | cast3c-adapter |

## What Works

- Full 687-line MIPS specification parses (with `-nat` workaround)
- Adapter converts ~400 lines of CHP-3 to cspc format
- cspc's 9-pass compile! pipeline completes successfully
- Integer range computation handles the full MIPS design
- Block extraction produces correct program blocks
- Records (rtype_fields, itype_fields, jtype_fields) detected and
  registered with correct field counts and bit widths
