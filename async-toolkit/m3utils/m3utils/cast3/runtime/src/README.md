# CHP-3 Runtime Type Interfaces

Modula-3 interface files for the CHP-3 type system's runtime
representation.  These types define the foreign-function boundary:
external procedures receive and return `CastType.T` values.

## Type Hierarchy

```
CastType.T (root)
├── CastNat.T             — nat[lo..hi], checked natural
├── CastInt.T             — int[lo..hi], checked signed integer
├── CastBits.T            — bits[W], truncating unsigned
├── CastSbits.T           — sbits[W], truncating signed
├── CastBool.T            — bool (true/false)
├── CastString.T          — string (variable-length TEXT)
├── CastRecord.T          — record with named fields (Atom.T keys)
├── CastEnum.T            — enumeration value
├── CastArray.T           — array [lo..hi] of T
├── CastNil.T             — nil (sync-only channels)
├── CastSet.T             — set of enumeration
├── CastRepresentation.T  — represents E as encoding
├── CastSeq.T             — ghost: seq of T
├── CastMap.T             — ghost: map from K to V
├── CastOption.T          — ghost: option T (some/none)
└── CastProcess.T         — external process handle

CastChannel.T <: ROOT     — channel handle (opaque)
CastEnum.TypeDesc          — enum type descriptor
```

## Build

```sh
cd cast3/runtime/src && cm3 -override
```

Produces `libcast3runtime.a`.  Depends on `libm3` and `mpz`.

## Usage

An external procedure receives CHP-3 values as `CastType.T`:

```modula3
PROCEDURE MyExtProc(args : REF ARRAY OF CastType.T) : CastType.T =
  VAR
    x := NARROW(args[0], CastBits.T);
    w := x.get();              (* Mpz.T value *)
    n := CastBits.ToCardinal(x);  (* Word.T, aborts if > 64 bits *)
  BEGIN
    RETURN CastBits.New(x.width, Mpz.Add(w, Mpz.One));
  END MyExtProc;
```

## Conventions

- All numeric values use `Mpz.T` (GMP arbitrary-precision integer)
- All name parameters use `Atom.T` (interned strings for O(1) compare)
- Display strings (`toText()`, `typeName()`) use `TEXT`
- `set(v)` on checked types (nat, int) aborts on range violation
- `set(v)` on truncating types (bits, sbits) wraps silently
- No exceptions — all errors are fatal (Process.Crash)
- BRANDED objects prevent accidental structural equivalence

## Files (18 interfaces)

| Interface | CHP-3 type | Key methods |
|-----------|-----------|-------------|
| CastType.i3 | (root) | typeName, toText, ToInteger, ToMpz |
| CastNat.i3 | nat[lo..hi] | get, set (checked) |
| CastInt.i3 | int[lo..hi] | get, set (checked) |
| CastBits.i3 | bits[W] | get, set (truncating) |
| CastSbits.i3 | sbits[W] | get, set (signed truncating) |
| CastBool.i3 | bool | get, set, IsTrue |
| CastString.i3 | string | get, set, FromText |
| CastRecord.i3 | record | getField, setField (Atom.T keys) |
| CastEnum.i3 | enum | ord, name, TypeDesc |
| CastArray.i3 | array | get, set (bounds checked) |
| CastNil.i3 | nil | (no data) |
| CastSet.i3 | set of E | contains, Union, Inter, Diff |
| CastRepresentation.i3 | represents | encode, decode |
| CastSeq.i3 | seq of T | len, nth, append, concat |
| CastMap.i3 | map from K to V | has, get, put, size |
| CastOption.i3 | option T | isSome, isNone, unwrap, Some, None |
| CastProcess.i3 | external process | handle for foreign code |
| CastChannel.i3 | channel | opaque handle |
