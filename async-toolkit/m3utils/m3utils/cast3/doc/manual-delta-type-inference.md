# Manual Delta: Type Inference from Initialization

**Date:** April 20, 2026
**Section affected:** 12.1 (Variable Declaration), BNF appendix

## Summary

Add M3-style type inference from initializer expressions.
Following Modula-3 (SRC-RR-52 Section 2.4.3), when a variable
declaration has an initializer, the type annotation may be omitted:

```
var x := expr;
```

The type of `x` is the type of `expr`.  This is equivalent to:

```
var x : T := expr;
```

where `T` is the static type of `expr`.

## New syntax

In Section 12.1 (Variable Declaration), add after the existing
forms:

```
var x := 0;                     (* type inferred: nat *)
var ok := true;                 (* type inferred: bool *)
var copy := original;           (* type inferred: type of original *)
```

The type annotation is optional when an initializer is present.
Without an initializer, the type is always required:

```
var x : nat[8];                 (* ok: explicit type, no init *)
var y : nat[8] := 0;            (* ok: explicit type + init *)
var z := 0;                     (* ok: inferred type from init *)
var w;                           (* ERROR: no type, no init *)
```

## BNF change

Current:
```
<var_decl> ::= 'var' <ident_list> ':' <type_expr>
<var_decl_init> ::= 'var' <ident_list> ':' <type_expr> ':=' <expr>
```

Add:
```
<var_decl_infer> ::= 'var' <ident_list> ':=' <expr>
```

This applies in both CHP blocks (as a statement) and in
`var...begin...end` block declaration sections.

## Inference rules

Type inference follows M3 (SRC-RR-52 §2.4.3): the inferred type
is the **static type** of the initializer expression.

### Static type of expressions

A variable reference has the declared type of the variable.
Arithmetic operators produce `int` (unbounded), following the
rule that all expressions evaluate in unbounded integer
arithmetic (Section 5.5).

| Expression | Static type |
|------------|-------------|
| Integer literal (`42`) | `int` (unbounded) |
| `true` / `false` | `bool` |
| Variable reference `a` | declared type of `a` |
| Field access `r.f` | declared type of field `f` |
| Array access `a[i]` | element type of `a` |
| Function call `f(...)` | return type of `f` |
| `first(T)` / `last(T)` | `T` |
| `succ(e)` / `pred(e)` | type of `e` |
| `ord(e)` | `int` |
| `val(n, T)` | `T` |
| `unpack(e, T)` | `T` |
| `rep(e, T)` | `T` |
| `abstract(e)` | abstract type of `e`'s repr type |
| `decode(e, T)` | `T` |
| Arithmetic (`+` `-` `*` `/` `%`) | `int` (unbounded) |
| Comparison (`=` `#` `<` `>` `<=` `>=`) | `bool` |
| Bitwise (`&` `\|` `^` `~`) | `int` (unbounded) |
| Shift (`<<` `>>`) | `int` (unbounded) |
| Logical (`&&` `\|\|`) | `bool` |
| Conditional `(? c -> e1 : e2)` | common type of `e1` and `e2` |
| Reduce `(+ i : N : e)` | `int` (unbounded) |
| `b2i(e)` | `int` |
| `i2b(e)` | `bool` |

### Consequence for inference

This means:

```
var a : nat[8] := 0;
var b := a;             (* b is nat[8] — variable reference *)
var c := a + 0;         (* c is int — arithmetic widens *)
var d := a + b;         (* d is int — arithmetic widens *)
```

`b := a` and `c := a + 0` give different types.  This follows
directly from M3's rules: variable references preserve the
declared type, arithmetic produces the base type.  If a specific
storage type is desired after arithmetic, declare it explicitly:
`var d : nat[8] := a + b`.

If the type cannot be determined statically, the elaborator
reports an error.  The inference is purely local — it does not
cross procedure boundaries or require global analysis.

## Rationale

Modula-3 allows `VAR x := expr` with type inference.  CHP-3
follows M3 conventions.  Explicit types remain preferred in
interfaces and port declarations; inference is a convenience
for local variables where the type is obvious from context.

## Initialization order

Initializers are evaluated in textual order (M3 rule,
SRC-RR-52 §2.4.3).  All declarations in a `var` block are
visible throughout the block (names can be referenced before
their textual position), but an initializer may not reference
a variable declared in the same `var` block whose initializer
appears textually later:

```
var
  x := 42;           (* ok *)
  y := x + 1;        (* ok: x is already initialized *)
begin ... end

var
  y := x + 1;        (* ERROR: x not yet initialized *)
  x := 42;
begin ... end
```

Procedure and type declarations have no initialization order
issue — they are fully visible throughout the scope regardless
of textual position (mutual recursion is legal).  The ordering
constraint applies only to `var` initializers.

Variables without initializers receive the default value of
their type (`first(T)` — 0 for naturals, `false` for bool,
first value for enumerations).  These are considered
"initialized" at their textual position.

## Note on multi-variable declarations

`var a, b, c := expr` infers the same type for all three
variables.  This matches M3 semantics.
