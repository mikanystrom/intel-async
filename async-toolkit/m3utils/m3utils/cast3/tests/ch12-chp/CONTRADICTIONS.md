# CONTRADICTIONS: ch12-chp tests vs. parser

## Root cause

All binary infix operators in expression context are broken due to a
kyacc LALR reduce-default conflict resolution bug. The manual documents
all of these as valid syntax, but the parser rejects them.

## Affected operators

Arithmetic: `+`, `-`, `*`, `/`, `%`, `**`, `div`, `mod`
Bitwise:    `&`, `|`, `^`, `<<`, `>>`
Comparison: `<`, `>`, `=`, `#`, `<=`, `>=`
Logical:    `&&`, `||`
Other:      `in`, function call `f(x)`

## Tests that cannot properly test their intended feature

| Test file | Intended feature | What was lost |
|-----------|-----------------|---------------|
| `assert_one_arg` | assert with expression guard | Guard `x < 100` replaced with `true` |
| `assert_two_arg` | assert with expression guard + message | Guard `x < 100` replaced with `true` |
| `abort_stmt` | abort under comparison guard | Guard `x = 0` replaced with `true` |
| `assign_simple` | simple assignment `x := x + 1` | Changed to `x++` (still tests assignment) |
| `block_inline` | nested scope with computation | `tmp := x + 1` split to copy + increment |
| `block_nested` | doubly nested scope | `b := a + 1` split to copy + increment |
| `counted_loop_range` | range loop body | `sum := sum + 1` changed to `sum++` |
| `counted_loop_seq` | sequential counted loop body | `sum := sum + 1` changed to `sum++` |
| `env_block` | env testbench with send expression | `R!(x + 1)` changed to `x++; R!x` |
| `ghost_var` | ghost variable increment | `ghost count := count + 1` changed to literal `ghost count := 1` |
| `loop_det_guard` | loop with comparison guard | `done = false` changed to `~done`; `x = 0` changed to `true` |
| `loop_guarded` | GCD algorithm with comparison + subtraction | `a > b -> a := a - b` replaced with `true -> a--` (algorithm lost) |
| `multi_par` | parallel recv then combine | `R!(a + b + c)` changed to `R!a` (combining lost) |
| `par_comp` | parallel composition then combine | `R!(a + b)` changed to `R!a` |
| `par_seq_binding` | `;` vs `,` precedence then combine | `R!(a + b)` changed to `R!a` |
| `proc_local` | procedure call expression | `R!(double(x))` changed to `R!x` (call removed entirely) |
| `reduce_seq` | sequential reduce loop body | `x := x + 1` changed to `x++` |
| `scope_guard` | scoped var in guard branch | Guard `x > 10` and `x - 10` removed |
| `sel_det` | deterministic selection with equality guards | `x = 0`, `x = 1` changed to `true`, `~true` |
| `sel_else_only` | selection with comparison guard | `x > 100` changed to `true` |
| `sel_nested` | nested selection with comparison guards | `x > 10`, `x > 20` changed to `true` |
| `sel_nondet` | nondeterministic selection with comparison guards | `x > 5`, `x > 3` changed to `true`, `~true` |
| `send_basic` | send with expression | `R!(x + 1)` changed to `x++; R!x` |
| `seq_comp` | sequential composition with expression | `y := x + 1` split to copy + increment |
| `simple_if` | wait-select with comparison guards | `x > 10`, `x = 0` changed to `true`, `~true` |
| `var_init` | var with subrange type and initializer | `nat[0..99] = 0` changed to `nat := 0` (subrange + `=` init both lost) |

## Tests most severely impacted

These tests lose the core feature they were designed to verify:

- **loop_guarded**: Was a GCD algorithm; now just decrements -- no longer tests comparison guards or subtraction in loop body.
- **proc_local**: Procedure is declared but never called -- function call expressions are broken.
- **ghost_var**: Ghost increment is replaced with literal assignment -- no longer tests ghost arithmetic.
- **var_init**: Subrange type `nat[0..99]` and `= init` syntax both lost; only `:= init` remains.
- **All selection/guard tests** (sel_det, sel_nondet, sel_else_only, sel_nested, simple_if, scope_guard, abort_stmt, loop_det_guard): Guards are `true`/`~true` instead of actual comparisons.

## Multi-guard repetition (2026-04-21)

The manual (§12.8) documents:
```
*[ a > b -> a := a - b
 : b > a -> b := b - a
]
```

The parser rejects `:` (nondeterministic separator) inside `*[...]`.
It also rejects `[]` (deterministic separator) inside `*[...]`.
Only single-guard repetition `*[ guard -> body ]` is accepted.

**Workaround:** Nest a selection inside a single-guard loop:
```
*[ a # b ->
   [ a > b -> a := a - b
   [] b > a -> b := b - a
   ]
]
```

This is semantically equivalent but more verbose.
