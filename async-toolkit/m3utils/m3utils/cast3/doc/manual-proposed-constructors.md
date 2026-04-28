# Proposed Manual Addition: Record and Array Constructor Expressions

Follow Modula-3 exactly. See M3 Language Definition:
- §2.6.8 Record constructors
- §2.6.7 Array constructors

Implementer: read the M3 spec for these sections before
implementing. The CM3 implementation is in:
- `m3-sys/m3front/src/exprs/RecordExpr.m3`
- `m3-sys/m3front/src/exprs/ArrayExpr.m3`

## Location

Chapter "Expressions", after the section on field access (`::`).

## Proposed Text

### Record Constructor

```
record_constructor = type_expr '{' field_init { ',' field_init } '}'

field_init = ident ':=' expr
```

A record constructor creates a value of a record type by
specifying a value for each field:

```
var f : ieee_fields;
f := ieee_fields { sign := 0, exp := BIAS, mant := 0 };
```

All fields must be specified.  The order of fields in the
constructor need not match the declaration order.  Each field
value must be assignment-compatible with the field's declared
type (see §Assignability).

### Positional Form

Fields may be specified positionally (by declaration order)
instead of by name:

```
A ! pack(ieee_fields { 0, BIAS, 0 });
```

Equivalent to:

```
A ! pack(ieee_fields { sign := 0, exp := BIAS, mant := 0 });
```

Named and positional forms may not be mixed (following M3).
All fields must still be specified.

Record constructors are expressions and may appear anywhere
an expression is permitted:

```
A ! pack(ieee_fields { sign := 0, exp := BIAS, mant := 0 });
```

The type name may be qualified:

```
A ! pack(FPTypes.ieee_fields { sign := 0, exp := BIAS, mant := 0 });
```

### Partial Construction

Not supported.  Every field must be initialized.  Omitting a
field is an elaboration error.

### Nested Records

Fields that are themselves records use nested constructors:

```
var result : alu_result;
result := alu_result {
  value     := 0,
  dest      := rd,
  reg_write := true,
  exc_code  := EXC_NONE
};
```

## Grammar Addition

In section "Expressions":

```
<record_constructor> ::= <type_expr> '{' <field_init_list> '}'

<field_init_list> ::= <field_init> { ',' <field_init> }

<field_init> ::= <ident> ':=' <expr>
```

## S-Expression Format

```
(record-constructor "ieee_fields"
  (field-init "sign" (int-lit 0))
  (field-init "exp"  (ident "BIAS"))
  (field-init "mant" (int-lit 0)))
```

## Relation to pack/unpack

`pack(record_value)` converts a record to its bit-level
representation (a `word` or `bits[N]` value).  A record
constructor creates the record value; `pack` serializes it:

```
(* Construct IEEE 754 representation of 1.0 SP *)
var one : word;
one := pack(ieee_fields { sign := 0, exp := BIAS, mant := 0 });
```

This replaces magic constants like `16_3F800000` with
structured, self-documenting code.

## Array Constructors (M3 §2.6.7)

An array constructor creates an array value by listing its
elements:

```
type_expr { expr, expr, ... }
```

Examples:

```
(* Array of 4 bytes *)
var data : array [0..3] of bits[8];
data := array [0..3] of bits[8] { 16_DE, 16_AD, 16_BE, 16_EF };

(* Open array — size inferred from element count *)
var v := array of word { 0, 1, 2, 3 };
```

The number of elements must match the array bounds (for
fixed-size arrays) or determines the size (for open arrays).
Each element must be assignment-compatible with the element
type.

### Nested Constructors

Array of records:

```
type entry = record key : word; val : word end;
var table : array [0..1] of entry;
table := array [0..1] of entry {
  entry { key := 1, val := 100 },
  entry { key := 2, val := 200 }
};
```

### S-Expression Format

```
(array-constructor (array-type (subrange-type 0 3) (bits-type 8))
  (int-lit 222) (int-lit 173) (int-lit 190) (int-lit 239))
```

### Grammar Addition

```
<array_constructor> ::= <type_expr> '{' <expr_list> '}'

<expr_list> ::= <expr> { ',' <expr> }
```

### Disambiguating `{` in the Grammar

Both record and array constructors use `type_expr '{' ... '}'.`
The parser disambiguates by checking whether the first element
after `{` is `ident ':='` (record, named form) or an expression
(array or record positional form).  For positional form, the
type determines whether it's a record or array constructor.

The existing `'{' expr ':' expr '}'` (bit range) uses `:` not
`:=`, so there is no conflict.

## Relation to M3

Follows Modula-3 exactly:
- Record constructors: M3 spec §2.6.8
- Array constructors: M3 spec §2.6.7

M3 source: `m3-sys/m3front/src/exprs/RecordExpr.m3` and
`m3-sys/m3front/src/exprs/ArrayExpr.m3`.

## Implementation Notes

### Parser (cast3.y)

New production in `expr`:
```
| type_expr '{' field_init_list '}'
```

Potential conflict: `'{' '}' ` is also used for anonymous
arrays and enum set literals.  Disambiguate by requiring the
type_expr before `{` — anonymous `{ ... }` remains an array,
`TypeName { ... }` is a record constructor.

### Elaborator

- Resolve the type name to a record type definition
- Verify all fields are present (no missing, no extra)
- Type-check each field value against the field's declared type
- Produce `(record-constructor ...)` S-expression

### Adapter (cast3c)

Convert to cspc's struct literal format (if one exists) or
expand to field-by-field assignment:

```
(assign tmp.sign 0)
(assign tmp.exp BIAS)
(assign tmp.mant 0)
```

### Interpreter

Evaluate each field expression, construct a record value.
