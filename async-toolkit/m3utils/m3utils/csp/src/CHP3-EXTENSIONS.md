# CHP-3 Extensions to cspc

This documents all `chp3-mode?` usage and classifies each as:

- **REQUIRES chp3-mode?** — genuinely different behavior between
  the two languages; the guard is correct.
- **UNCONDITIONAL** — the feature exists in both languages or is
  harmless; the guard should be removed.
- **LEAK** — CHP-3 type knowledge that should have been lowered
  before reaching cspc; the code should be deleted.

## REQUIRES chp3-mode? (genuinely different semantics)

### Boolean encoding: true = 1 (CHP-3) vs true = -1 (FCSP)

FCSP uses -1 for true (all-bits-set in two's complement).
CHP-3 uses 1 for true (unsigned 1-bit interpretation).

This is a fundamental representation difference that affects
constant folding, interval analysis, literal emission, and
boolean formatting.  The guard is correct.

Affected: interval.scm:62,406; codegen-m3.scm:1733,1950,2079,3257.

### Channel types: typed (CHP-3) vs width-only (FCSP)

FCSP channels carry a bit width: `(channel standard.channel.bd (8))`.
CHP-3 channels carry a Type module: `Channel(UInt8Type)` with
BoolChan, RefChan, struct_Name_Chan variants.

Affected: codegen-m3.scm (port declarations, send/recv,
channel instantiation, Type module generation).

### Procedure compilation (CHP-3 only)

FCSP has only `defproc` (inline expansion via func-tbl).
CHP-3 has compiled procedures with value-result calling convention,
procedure signatures, separate .i3/.m3 generation.

Affected: inline.scm:133,188; codegen-m3.scm (do-m3-procedure!,
signature generation, proc-call codegen, bindings record).

### String library: Text (CHP-3) vs CspString (FCSP)

CHP-3 uses M3's Text interface.  FCSP uses CspString.
Concatenation: `Text.Cat(a, b)` vs `CspString.Cat(a, b)`.

Affected: codegen-m3.scm:2364.

### Print statement variants

CHP-3 print: boolean as "true"/"false", newline handling.
FCSP print: simpler integer/string output.

Affected: codegen-m3.scm:3251,3273,3288,3294.

## UNCONDITIONAL — remove the chp3-mode? guard

### `div` and `mod` operators

Both languages have floored division.  Gate removed (d06451622).

### `string-conv` (int-to-string conversion)

Both languages have `string(expr, base)`.  Gate removed from
codegen-m3.scm and visit.scm.

### Bare literal handling (cspc.scm:815)

Bare numbers in expressions exist in both languages.  The
`__literal` classification should be unconditional.  Needs
verification that FCSP path isn't broken by removing the gate.

## INVESTIGATED — chp3-mode? is CORRECT

### comms.scm:6,38 (struct send/recv pack/unpack)

FCSP channels carry packed integers — struct sends need
`call-intrinsic pack`.  CHP-3 typed channels carry records
directly — no pack needed.  The guard is correct.

## LEAK — should be deleted, not gated

### `cast3c-*` global registry access from codegen-m3

Type module generation reaches into `*cast3c-type-defs-table*`,
`*cast3c-record-types*`, `*cast3c-type-widths*`.  These should
not exist — the lowering pass should produce fully-resolved types
before codegen sees them.

### `convert-type-to-csp` calls from codegen-m3

A translation layer that exists because types aren't lowered.
Should be deleted once lowering is complete.

### setup.scm type-predicate overrides

`string=?`-based overrides for `array-type?`, `boolean-type?`, etc.
exist because compiled/interpreted symbol interning differs.  This
is a symbol-interning bug, not a language difference.

### codegen-m3.scm:2438 — leaked type tuples

Comment says "enum-val nodes or unresolved types survive to codegen."
If lowering is done correctly, this can't happen.  Delete.
