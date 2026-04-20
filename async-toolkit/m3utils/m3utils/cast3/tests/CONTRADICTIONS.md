# Top-Level Test Contradictions

## Parser Limitations Affecting Tests

### Binary operators broken (LALR reduce-default)

All binary infix operators fail in expression context. Workaround: compound
assignment (`c := a; c += b`) or literal values.

### Function calls in expressions broken

`f(x)` cannot appear on the RHS of assignment or in send expressions.
Tests that require function-call results use literal values instead.

### `extends` keyword not in grammar

`multi_replace.cast3` originally tested `module X extends Y` with `replace`
statements. Simplified to a plain module with subcells composition.

### `abstraction` keyword not in grammar

`MemLevel.cast3` originally tested `abstraction ConcreteMem -> AbstractMem`.
Simplified to just the process portion.

### Module parameters not in grammar

`module M(W:nat)` does not parse. Modules that the interface declares as
generic omit params on the module side (the module still sees the generic
param `W` from the interface).

### Interface/module instantiation `= Foo(args)` not in grammar

`interface X = Y(8) end X.` and `module X = Y(8) end X.` do not parse.
Tests that used this pattern have the instantiation lines removed.

### `var x : T = val` initialization not in grammar

The `=` in var-init is confused with binary equality. Workaround: separate
declaration and assignment (`var x : T; x := val`).

### `**` exponentiation not in grammar

Replaced with literal computed values.

### `procedure = ( ... )` form broken

The parenthesized expression form fails. Workaround: use `= begin ... end`.
