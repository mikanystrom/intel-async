# Channel Implementation Plan: Typed Channels via Extended Generic

## Approach

Extend the existing `Channel.ig/mg` generic to support typed
elements. No new generic. No code duplication. FCSP instantiations
continue to work with no behavioral change.

## Current state

```
GENERIC INTERFACE Channel(Type);
```

`Type` provides:
- `CONST Width : CARDINAL` — bit width
- `CONST Brand : TEXT`

The buffer element is computed from Width:
```
CONST NWords = (Type.Width - 1) DIV BITSIZE(Word.T) + 1;
TYPE  Item   = ARRAY [0..NWords-1] OF Word.T;
```

Send does `c.data[c.wr] := x` (M3 array assignment).

## Change

Add an `Elem` parameter to the generic:

```
GENERIC INTERFACE Channel(Type, Elem);
```

`Elem` provides:
- `TYPE T` — the buffer element type
- `CONST Brand : TEXT`
- `PROCEDURE Copy(VAR dst : T; READONLY src : T)` — element copy

The buffer becomes:
```
TYPE Item = Elem.T;
```

Send does `Elem.Copy(c.data[c.wr], x)` instead of `:=`.
Recv does `Elem.Copy(x, c.data[c.rd])` instead of `:=`.

`SendNative` and `SendDynamic` become convenience wrappers
that convert their argument to `Elem.T` and call `Send`.
Or they stay as-is for backward compatibility.

## Elem modules

For FCSP (backward compatible):
```
GENERIC INTERFACE WordArrayElem(Type);
(* Elem.T = ARRAY [0..NWords-1] OF Word.T *)
(* Elem.Copy = M3 array assignment *)
(* Existing UIntN instantiations use this. *)
END WordArrayElem.
```

For CHP-3:
```
INTERFACE BoolElem;
  TYPE T = BOOLEAN;
  CONST Brand = "Bool";
  PROCEDURE Copy(VAR dst : T; READONLY src : T);
  (* Copy = dst := src *)
END BoolElem.

INTERFACE IntElem;
  TYPE T = INTEGER;
  CONST Brand = "Int";
  PROCEDURE Copy(VAR dst : T; READONLY src : T);
END IntElem.

INTERFACE MpzElem;
  TYPE T = Mpz.T;
  CONST Brand = "Mpz";
  PROCEDURE Copy(VAR dst : T; READONLY src : T);
  (* Copy = Mpz.set(dst, src) *)
END MpzElem.
```

For records, the codegen generates an Elem module per
record type (same as it generates pack/unpack procedures
today):
```
INTERFACE FooElem;
  TYPE T = Foo.T;  (* the M3 RECORD type *)
  CONST Brand = "Foo";
  PROCEDURE Copy(VAR dst : T; READONLY src : T);
  (* Copy = dst := src — records are value types *)
END FooElem.
```

## Instantiation

FCSP (no change in behavior):
```
(* existing: *)
INTERFACE UInt8Chan = Channel(UInt8, UInt8WordElem) END;
MODULE    UInt8Chan = Channel(UInt8, UInt8WordElem, CspDebug) END;
```

Where `UInt8WordElem` wraps the old `ARRAY [0..0] OF Word.T`
with a trivial Copy.

CHP-3:
```
INTERFACE BoolChan = Channel(BoolType, BoolElem) END;
INTERFACE MpzChan  = Channel(MpzType, MpzElem) END;
```

The codegen emits these instantiations.

## What changes in Channel.mg

1. `TYPE Item = Elem.T` (was computed from Type.Width)
2. Send: `Elem.Copy(c.data[c.wr], x)` (was `:=`)
3. Recv: `Elem.Copy(x, c.data[c.rd])` (was `:=`)
4. Buffer allocation: `NEW(REF ARRAY OF Item, slack + 1)`
   — unchanged, works for any fixed-size Item
5. Surrogate copy: `Elem.Copy(...)` — same pattern
6. All scheduler/probe/waiter code: unchanged

## What changes in codegen-m3.scm

When `(chp3-mode?)`:
1. For bool ports: emit `BoolChan.Send(ch, value, cl)`.
   No ORD conversion. The channel carries BOOLEAN.
2. For record ports: emit `FooChan.Send(ch, value, cl)`.
   No pack/unpack. The channel carries the record.
3. For bounded integer ports: emit
   `IntChan.SendNative(ch, value, cl)` — same as before.
4. For unbounded ports: emit
   `MpzChan.SendDynamic(ch, value, cl)` — same as before.

The `SendBoolean` dead code is deleted.

## What changes in the build system

The channel instantiation templates (channel.tmpl or similar)
need to generate the Elem module alongside the channel
instantiation. For FCSP, this is mechanical — wrap the
existing Word.T array in a WordArrayElem. For CHP-3, the
codegen handles it.

## Migration

1. Add Elem parameter to Channel.ig/mg.
2. Create WordArrayElem generic for FCSP backward compat.
3. Update all existing UIntNChan instantiations to pass
   WordArrayElem.
4. Verify FCSP regression: all existing tests must pass
   byte-identical.
5. Create BoolElem, IntElem, MpzElem for CHP-3.
6. Update codegen for CHP-3 channel operations.
7. Run channel tests (tests/channels/).

## Risk

Low. The scheduler/probe/waiter code is untouched. The only
change in the hot path is `:=` → `Elem.Copy`, which inlines
to `:=` for value types. For Mpz, it's the same `Mpz.set`
that RefChannel already does.

FCSP regression is the key gate. Must pass before any CHP-3
work begins.
