# Channel Implementation Plan: Typed Channels via Extended Generic

## Status

Steps 1-5 are DONE (committed). The Channel generic has been
extended with an Elem parameter and all existing FCSP
instantiations use WordArrayElem. verify-minimips passes.

This document describes the remaining work (steps 6+).

## Architecture

The existing `Channel.ig/mg` generic takes two parameters:

```
GENERIC INTERFACE Channel(Type, Elem);
```

- `Type` provides `Width` and `Brand` (existing, unchanged).
- `Elem` provides:
  - `TYPE T` --- the buffer element type.
  - `CONST Brand : TEXT`
  - `PROCEDURE Copy(VAR dst : T; READONLY src : T)` ---
    deep copy for send/recv.
  - `PROCEDURE Init(VAR x : T)` --- pre-initialize a
    buffer slot (called once at channel creation, NOT on
    the fast path).

The buffer is `REF ARRAY OF Elem.T`. Send does
`Elem.Copy(c.data[c.wr], x)`. Recv does
`Elem.Copy(x, c.data[c.rd])`. Channel `New` calls
`Elem.Init(data[i])` for each buffer slot.

For FCSP, `WordArrayElem` provides `T = ARRAY OF Word.T`,
`Copy = :=`, `Init = no-op`. This is already working.

## Width and unbounded types

`Type.Width` is `CARDINAL` and is used by FCSP for `NWords`
computation and stored in `CspChannelRep.width`.  For CHP-3
typed channels, `Width` is not used for buffer layout (the
buffer is `Elem.T`, not `Word.T` arrays).

For bounded types, `Width` is the bit width as usual.

For unbounded types (nat, int), set `Width = -1`.  Since
`Width` is declared as `CARDINAL` (unsigned), `-1` is a
type error at compile time.  This means any attempt to
instantiate a word-packed channel with an unbounded type
is rejected by the M3 compiler immediately --- no runtime
check needed.  This is the correct behavior: unbounded
types must use `Elem.T = DynamicInt.T` with `Elem.Copy =
Mpz.set`, not word packing.

`Brand` should move from `Type` to `Elem` since `Elem`
is the authority on what the channel carries.

## No pre-written Elem modules

The codegen generates an Elem module for each port type it
encounters. There are no pre-written `BoolElem`, `IntElem`,
etc. The codegen already knows the M3 type for each CHP-3
type (it uses them for variable declarations). Generating
an Elem module is the same mapping.

## Type-to-Elem mapping

The codegen generates an Elem `.i3` and `.m3` for each
distinct port type used in a design:

| CHP-3 port type | Elem.T | Copy | Init |
|-----------------|--------|------|------|
| `bool` | `BOOLEAN` | `:=` | no-op |
| `bits[N]` (N <= 63) | `UIntN.T` (= `INTEGER`) | `:=` | no-op |
| `bits[N]` (N > 63) | `ARRAY [0..K] OF Word.T` | `:=` | no-op |
| `nat[N]` | same as `bits[N]` | `:=` | no-op |
| `sbits[N]` | same as `bits[N]` | `:=` | no-op |
| `int[lo..hi]` | same as `bits[N]` | `:=` | no-op |
| `enum` | `INTEGER` | `:=` | no-op |
| `set` | `INTEGER` | `:=` | no-op |
| `record` | generated M3 `RECORD` | recursive Copy | recursive Init |
| `array of T` | generated M3 `ARRAY` | recursive Copy | recursive Init |
| `nat` (unbounded) | `DynamicInt.T` | `Mpz.set(dst,src)` | `DynamicInt.New()` |
| `int` (unbounded) | `DynamicInt.T` | `Mpz.set(dst,src)` | `DynamicInt.New()` |
| `nil` | unit (`BITS 0` or `BOOLEAN`) | no-op | no-op |

## Recursive Copy and Init

For records containing DynamicInt fields, `Copy` walks the
fields: `:=` for fixed-width fields, `Mpz.set` for
DynamicInt fields. `Init` allocates DynamicInt fields.

Example: a record `{x : bits[32]; y : nat}` generates:

```modula3
PROCEDURE Copy(VAR dst : T; READONLY src : T) =
  BEGIN
    dst.x := src.x;
    Mpz.set(dst.y, src.y);
  END Copy;

PROCEDURE Init(VAR x : T) =
  BEGIN
    x.x := 0;
    x.y := DynamicInt.New();
  END Init;
```

For records where ALL fields are fixed-width (the common case),
Copy is just `dst := src` and Init is a no-op --- M3 handles
both.

Arrays follow the same pattern: if the element type is
fixed-width, `:=` and no-op. If it contains DynamicInt,
loop over elements calling the element's Copy/Init.

## No allocation on the fast path

All buffer slots are pre-initialized by `Channel.New`:

```modula3
res.data := NEW(REF ARRAY OF Elem.T, slack + 1);
FOR i := 0 TO slack DO
  Elem.Init(res.data[i])
END;
```

After initialization, `Send` and `Recv` call only
`Elem.Copy` --- no allocation, no NEW, no GC pressure.
This matches the existing RefChannel behavior
(RefChannel.mg lines 354-356).

## Channel instantiation

The codegen emits channel instantiation for each port type:

```modula3
(* Generated for: port bool *)
INTERFACE Elem_bool = ... END;
MODULE    Elem_bool = ... END;
INTERFACE BoolChan  = Channel(BoolType, Elem_bool) END;
MODULE    BoolChan  = Channel(BoolType, Elem_bool, CspDebug) END;
```

The naming convention follows the existing UIntNChan pattern.
The `Type` parameter still provides `Width` and `Brand`.
For types without a natural bit width (bool, unbounded),
`Width` can be set to a nominal value (1 for bool, 0 for
unbounded).

## Codegen changes (codegen-m3.scm)

### Send emission

Currently, `m3-compile-refchan-send` (line 2972) dispatches
on the value type: `SendNative` for native integers,
`SendDynamic` for DynamicInt, `SendBoolean` (broken) for
booleans.

Change: when `(chp3-mode?)`, emit `<ChanType>.Send(ch, value, cl)`
using the generated channel instantiation name. The value
expression is emitted using the port's M3 type. No type
conversion at the send boundary.

### Recv emission

Same pattern. Currently `m3-compile-refchan-recv` dispatches
on type. Change: emit `<ChanType>.Recv(ch, var, cl)`.

### Channel declaration

Currently, topology codegen emits `UIntNChan.New(...)` or
`RefChan.New(...)`. Change: emit `<ChanType>.New(...)`.

### Delete dead code

- Remove `SendBoolean` code path (line 2976-2978).
- Remove the second `SendBoolean` at line 3063.
- Remove the `RefChan`-specific send/recv paths when
  `(chp3-mode?)`.

## Topology checker changes (cast3c-topology.scm)

Add structural type comparison when connecting ports.
Reject mismatches:

```
ERROR: port type mismatch on channel C:
  sender X : bool
  receiver Y : bits[1]
```

This check runs at elaboration/topology time, before codegen.

## Build order

For each CHP-3 design:

1. Parser + elaborator produce flat design with typed ports.
2. Topology checker verifies port type identity.
3. Codegen generates Elem modules for each distinct port type.
4. Codegen generates channel instantiations.
5. Codegen generates process modules using the typed channels.
6. cm3 compiles everything.

The Elem modules and channel instantiations must appear in
the m3makefile before the process modules that use them.

## Migration steps (remaining)

Steps 1-5 are done. Remaining:

6. Add `Init` to the Elem interface. Update WordArrayElem
   with a no-op Init. Update Channel.mg `New` to call
   `Elem.Init` for each buffer slot.

7. Implement Elem generation in codegen-m3.scm. For each
   port type, emit an Elem `.i3`/`.m3` pair with T, Brand,
   Copy, Init.

8. Implement channel instantiation in codegen-m3.scm.
   Emit the `Channel(Type, Elem)` instantiation for each
   port type.

9. Update send/recv codegen to use the typed channel.

10. Update topology checker for structural type comparison.

11. Delete `RefChannel.ig/mg` and all RefChan-specific code
    paths (CHP-3 mode only --- FCSP keeps RefChan for now).

12. Run tests:
    - verify-minimips.sh (regression)
    - tests/channels/ (comprehensive type tests, see below)
    - FCSP regression

## Test suite

Issue #91 specifies a comprehensive test suite in
`tests/channels/` covering every type form through channels:
scalars (bool, bits, nat, sbits, subranges, unbounded, nil),
enums (ordinal, one-hot, gray, explicit), represents, sets,
records (simple, nested, with arrays, with unbounded fields),
arrays (of scalars, records, enums, 2D), deep nesting
combinations (4+ levels), and generic instantiations (type
params, value params, nested generics, combined params).

Negative tests verify rejection of structurally non-identical
port types.

Each test is a self-contained sender/receiver/topology design.
Tests are written FIRST; implementation must pass them.

## Risk

Low for steps 6-8 (mechanical code generation).
Medium for step 9 (codegen send/recv is complex).
Low for step 10 (type comparison is straightforward).
Step 11 can be deferred.
