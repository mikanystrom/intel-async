# Type Module Generation Specification

## Overview

For each CHP-3 type used on a channel port, the codegen generates
a Type module (`.i3`/`.m3` pair) that satisfies the `Channel`
generic's contract: `TYPE T`, `CONST Width`, `CONST Brand`,
`PROCEDURE Copy`, `PROCEDURE Init`.

Generation is a single recursive function. There is no separate
"RecordType generator" or "ArrayType generator" — one function
handles all types by structural recursion on the type expression.

## The function

```
(m3-gen-type-module type-expr build-dir) → module-name
```

Input: a CHP-3 type expression (S-expression from the elaborator).
Output: the M3 module name (string). Side effect: writes `.i3`
and `.m3` files to `build-dir`.

The function is **idempotent**: if the module for a given type
has already been generated, it returns the cached name without
regenerating. A global table `*generated-type-modules*` maps
type expressions to module names.

## Recursion

The function dispatches on the type expression form:

### Scalar types (base cases)

```
(boolean #f)         → BoolType     (pre-written, T = BOOLEAN)
(integer #f #f W ()) → UIntW        (pre-existing, T = ARRAY OF Word.T)
(integer #f #t W ()) → SIntW        (if distinct from UIntW)
nat-unbounded        → DynIntType   (T = DynamicInt.T, Copy = Mpz.set)
int-unbounded        → DynIntType   (same)
nil-type             → NilType      (T = BOOLEAN, Width = 0)
```

For bounded integers, the existing `UIntN` modules already
satisfy the Type contract (after adding Copy/Init). No
generation needed — just return the name.

For `BoolType` and `DynIntType`, these are pre-written modules
in `cspsimlib/src/`. Not generated.

### Enum types

```
(enum-type val1 val2 ...)  → UIntW where W = ceil(log2(count))
```

Enums are represented as integers. The channel carries the
integer encoding. The Type module is the same `UIntW` used for
bounded integers of the same width.

### Set types

```
(set-type base-enum)  → UIntW where W = number(base-enum)
```

Sets are bitmasks. Same as bounded integer of the appropriate
width.

### Record types (recursive case)

```
(record-type (field name1 type1) (field name2 type2) ...)
```

1. For each field, recursively call `m3-gen-type-module` on the
   field type. This ensures nested types are generated first.

2. Determine if the record is "simple" (all fields are fixed-width
   value types) or "complex" (contains DynamicInt or nested
   complex types at any depth).

3. Generate the Type module:

```modula3
INTERFACE FooType;
IMPORT Field1Type, Field2Type, ...;   (* imports for field types *)

TYPE T = RECORD
  field1 : Field1Type.T;
  field2 : Field2Type.T;
  ...
END;

CONST Width = Field1Type.Width + Field2Type.Width + ...;
CONST Brand = "Foo";

PROCEDURE Copy(VAR dst : T; READONLY src : T);
PROCEDURE Init(VAR x : T);
END FooType.
```

```modula3
MODULE FooType;
IMPORT Field1Type, Field2Type, ...;

PROCEDURE Copy(VAR dst : T; READONLY src : T) =
  BEGIN
    Field1Type.Copy(dst.field1, src.field1);
    Field2Type.Copy(dst.field2, src.field2);
    ...
  END Copy;

PROCEDURE Init(VAR x : T) =
  BEGIN
    Field1Type.Init(x.field1);
    Field2Type.Init(x.field2);
    ...
  END Init;

BEGIN END FooType.
```

For "simple" records (all fixed-width), an optimization:
`Copy` can be `dst := src` (M3 record assignment) and
`Init` can use a record literal. But the recursive form
is always correct and simpler to generate — prefer it.

### Array types (recursive case)

```
(array-type (range lo hi) element-type)
```

1. Recursively call `m3-gen-type-module` on `element-type`.

2. Generate the Type module:

```modula3
INTERFACE FooArrayType;
IMPORT ElemType;

TYPE T = ARRAY [lo .. hi] OF ElemType.T;

CONST Width = (hi - lo + 1) * ElemType.Width;
CONST Brand = "FooArray";

PROCEDURE Copy(VAR dst : T; READONLY src : T);
PROCEDURE Init(VAR x : T);
END FooArrayType.
```

```modula3
MODULE FooArrayType;
IMPORT ElemType;

PROCEDURE Copy(VAR dst : T; READONLY src : T) =
  BEGIN
    FOR i := lo TO hi DO
      ElemType.Copy(dst[i], src[i])
    END
  END Copy;

PROCEDURE Init(VAR x : T) =
  BEGIN
    FOR i := lo TO hi DO
      ElemType.Init(x[i])
    END
  END Init;

BEGIN END FooArrayType.
```

For arrays of fixed-width elements, `Copy` can be `dst := src`
and `Init` is a no-op. But the recursive form is always correct.

### Named types

```
(named-type "Foo")  or  (id Foo)
```

Expand the alias through `*cast3c-type-defs-table*` and recurse
on the underlying type. Return the same module name as the
underlying type — named types do not generate separate modules.

### Represents types

```
(represents-type base-enum encoding)
```

The channel carries the encoded integer value. Width is
determined by the encoding, not the enum count. Generate a
`UIntW` where W is the encoding width.

## Naming convention

Module names are derived from the type structure:

- `BoolType` — boolean
- `UInt8` — bits[8] (pre-existing)
- `DynIntType` — unbounded
- `struct_Foo_Type` — record named Foo
- `array_0_3_UInt8_Type` — array[0..3] of bits[8]

For anonymous types (unnamed records in port declarations),
use a hash or sequential counter: `AnonType_1`, `AnonType_2`.

## Caching

`*generated-type-modules*` is an alist mapping normalized type
expressions to module names. Before generating, check the cache.
If found, return the cached name. Normalization: expand named
types, sort by a canonical form so structurally identical types
map to the same key.

## Channel instantiation

After generating the Type module, the channel instantiation is:

```
INTERFACE FooChan = Channel(FooType) END FooChan.
MODULE FooChan = Channel(FooType, CspDebug) END FooChan.
```

One channel instantiation per distinct Type module.

## Build order

Type modules must be compiled before channel instantiations,
which must be compiled before process modules. The codegen
emits m3makefile entries in this order:

1. Leaf type modules (scalars — already built)
2. Composite type modules (records, arrays — generated)
3. Channel instantiations
4. Process modules

## What is NOT generated

- `UIntN` modules (pre-existing, generated by channel.tmpl)
- `BoolType` (pre-written in cspsimlib)
- `DynIntType` (pre-written in cspsimlib)
- Pack/unpack procedures (not needed — channels carry typed
  values, no serialization)

## Invariants

- Every generated Type module satisfies the Channel contract:
  T, Width, Brand, Copy, Init.
- Copy is always safe: no allocation, field-by-field recursion.
- Init pre-allocates all DynamicInt storage. After Init, Copy
  never allocates.
- The recursion terminates because CHP-3 types are finite
  (no recursive type definitions).
- Structurally identical types produce the same module (caching).
