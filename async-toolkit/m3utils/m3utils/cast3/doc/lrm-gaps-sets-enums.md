# LRM Gaps: Sets and Enum-Indexed Arrays

Date: May 20, 2026

These are gaps in cast3-manual.tex identified during LRM review
of open compiler bugs. The doc agent should add the missing
specifications.

---

## 1. Set Operation Result Types

### Current LRM text (§ Set Types, ~line 1219)

Lists set operations (+, -, *, =, #, in, {}) but does NOT
state the result type of +, -, *.

### What to add

Set operations return the same set type as their operands.
Both operands must have the same base type.

```
A + B    (* union: set of T, if A and B are set of T *)
A - B    (* difference: set of T *)
A * B    (* intersection: set of T *)
```

If the operands have different base types, it is a type error.
Following M3 (SRC-RR-52 §2.2.4).

Also clarify: the `in` operator returns `bool`. The `=` and
`#` operators return `bool`.

---

## 2. Enum-Indexed Array Declaration Syntax

### Current LRM text (§ Array Types, ~line 1258)

Shows only integer-range indexed arrays:
```
var mem : array [0..1023] of bits[32];
```

Mentions enum-indexed arrays only in the open-array section
(~line 1288) in passing:
```
array Color of int    (* enum-indexed *)
```

### What to add

Dedicated paragraph on enum-indexed arrays:

```
var palette : array [color] of bits[8];
```

- The index type is the enum type `color`.
- The index range is `0..number(color)-1` (ordinal values).
- The `represents` encoding (if any) does NOT affect the
  index range — indexing always uses ordinal position.
- Access: `palette[red]` where `red` is a value of type `color`.
- Integer indexing is also valid: `palette[0]` is the same as
  `palette[first(color)]`.

Syntax:
```
<array_type> ::= 'array' '[' <type_expr> ']' 'of' <type_expr>
```

Where the index `<type_expr>` may be:
- A numeric range: `0..N`
- An enum type name: `color`
- A subrange type: `nat[0..255]`

---

## 3. Enum-Indexed Array Type Compatibility

### Current LRM text

Silent on this topic.

### What to add

Arrays indexed on different enum types are INCOMPATIBLE, even
if the enums have the same cardinality. This is nominal typing
(following M3).

```
type color = enum { red, green, blue };
type fruit = enum { apple, banana, cherry };

var a : array [color] of bits[8];
var b : array [fruit] of bits[8];

a := b;    (* TYPE ERROR: different index types *)
```

Both arrays have 3 elements, but `array [color]` and
`array [fruit]` are distinct types. Assignment, parameter
passing, and all other operations that require type
compatibility are rejected.

Arrays indexed on the SAME enum type are compatible:

```
var a : array [color] of bits[8];
var b : array [color] of bits[8];

a := b;    (* OK: same index type, same element type *)
```

---

## 4. Set Base Type Restrictions

### Current LRM text (~line 1224)

> "The base type of a set must be an ordinal type (enumeration
> or integer subrange) whose bounds are known at elaboration time."

### What to add (clarification)

Specify the maximum cardinality. M3 limits sets to ordinal types
with at most 2^W elements (typically W=32 or W=64, implementation
defined). State what the CHP-3 limit is.

Also: are set literals type-inferred from context?

```
var s : set of color;
s := { red, blue };    (* inferred as set of color *)
```

Or must the type be explicit?

```
s := set of color { red, blue };
```

The current LRM shows `{}` for empty set but doesn't show the
syntax for non-empty set literals clearly.

---

## 5. Enum Type in Generic Parameters

### Current LRM text

The generic parameter syntax allows `(E : enum)` but the LRM
does not specify:
- Can a generic enum parameter be used as an array index type?
- Can a generic enum parameter be used as a set base type?

### What to add

Generic enum parameters can be used anywhere an enum type is
valid, including:
- Array index type: `array [E] of bits[8]`
- Set base type: `set of E`
- Represents base type: `represents E ...`

The cardinality `number(E)` is determined at instantiation time.
