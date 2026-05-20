# LRM Delta: Enum Parameter Kind

**Date:** May 20, 2026

## Change

Add `T : enum` as a new generic parameter kind.  An enum
parameter carries a type that must be an enumeration type.

## Rationale

Enumeration types are the one case where a bare type (without
an accompanying interface) is useful as a generic parameter.
The reason: the operations on enumerations (`first`, `last`,
`ord`, `val`, `succ`, `pred`, `number`, `T.value`) are built
into the language, not defined by the programmer.  No interface
is needed to supply them.

For all other types, the interface parameter (`E : interface`)
is the right mechanism: it carries the type and its operations
together as an ADT.

Without `T : enum`, parameterizing on an enum type requires a
wrapper interface:

```
interface ColorIntf;
  type T = { red, green, blue };
end ColorIntf.

interface Lookup(E : interface);
  type table = array [E.T] of bits[8];
end Lookup.

interface ColorLookup = Lookup(ColorIntf);
end ColorLookup.
```

With `T : enum`:

```
interface Lookup(T : enum);
  type table = array [T] of bits[8];
end Lookup.

interface ColorLookup = Lookup(color);
end ColorLookup.
```

## Specification

### Parameter declaration

```
T : enum
```

The parameter `T` must be instantiated with an enumeration type.
Passing a non-enum type is a static error.

### Operations valid in the generic body

Because the parameter is constrained to be an enumeration, the
following operations are valid on `T` within the generic body:

- `first(T)` -- first value (ordinal 0)
- `last(T)` -- last value
- `number(T)` -- number of values
- `ord(e)` where `e : T` -- ordinal position
- `val(n, T)` -- integer to enum value
- `succ(e)` where `e : T` -- successor
- `pred(e)` where `e : T` -- predecessor
- `T.value_name` -- enum value access
- `bitsize(T)` -- bit width of the type
- `array [T] of U` -- enum-indexed array
- `set of T` -- set with enum base type

### Instantiation

The actual parameter must be an expression that evaluates to an
enumeration type.  This includes:

- A bare enum type name: `color`
- A qualified name: `MipsTypes.opcode_enum`
- A generic instantiation: `Fp(32).flag` (if `flag` is an enum)

### Structural equivalence

`Lookup(color).table` and `Lookup(color).table` are the same
type (same generic, same actual parameter).  `Lookup(color).table`
and `Lookup(fruit).table` are different types (different actual
parameters produce structurally different array index types).

## Manual locations to update

1. **Parameter Kinds table** (S8.2): add row for `T : enum`.
2. **Parameter Kinds prose**: add paragraph explaining enum
   parameters and the built-in operations they guarantee.
3. **BNF** (appendix, formal parameters): add `enum` as a
   parameter type expression.
