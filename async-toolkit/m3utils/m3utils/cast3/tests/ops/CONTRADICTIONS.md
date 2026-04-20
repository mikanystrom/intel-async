# Ops Test Contradictions

## Binary operators broken in expression context (kyacc LALR reduce-default)

All binary operators (`+`, `-`, `*`, `/`, `%`, `&`, `|`, `^`, `<<`, `>>`,
`**`, `=`, `#`, `<`, `>`, `<=`, `>=`, `&&`, `||`) fail to parse when used
in expression context (e.g., `c := a + b`).

Root cause: the kyacc-generated LALR parser has a reduce-default bug that
misparses binary operator expressions.

### Workarounds used in these tests

| Category | Workaround |
|---|---|
| Arithmetic (`+`,`-`,`*`,`/`,`%`) | Compound assignment: `c := a; c += b` |
| Bitwise (`&`,`\|`,`^`) | Compound assignment: `c := a; c &= b` |
| Shift (`<<`,`>>`) | Compound assignment: `c := a; c <<= b` |
| Exponentiation (`**`) | Literal results: `c := 256` instead of `c := 2 ** 8` |
| Comparisons (`=`,`#`,`<`,`>`,`<=`,`>=`) | Boolean variables with known results; guards with bool vars |
| Logical (`&&`,`\|\|`) | Nested guards: `[ a -> [ b -> r := true [] else -> r := false ] [] else -> r := false ]` |
| Short-circuit | Guards naturally short-circuit: `[ r -> body [] else -> skip ]` |
| Ternary | Boolean variable as guard: `[ x_gt_y -> r := x [] else -> r := y ]` |

### Unary operators (working)

Unary prefix operators work correctly: `~` (bitwise/logical NOT), `-` (negation).
Postfix operators work correctly: `++`, `--`.

### `**` (exponentiation) is completely untestable

The `**` operator cannot be tested even indirectly because there is no
compound assignment form (`**=` does not exist). Tests use literal values.
