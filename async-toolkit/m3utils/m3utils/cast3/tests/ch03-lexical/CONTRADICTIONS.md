# Ch03-Lexical Test Contradictions

Documented contradictions between the CAST-3 manual/grammar and the
current parser binary (`cast3/parse/ARM64_DARWIN/cast3fe`).

## 1. All binary infix operators are broken

**Status:** Parser rejects every binary infix expression operator.

The grammar (`cast3.y`) defines full expression precedence including:
- Arithmetic: `+`, `-`, `*`, `/`, `%`
- Bitwise: `&`, `|`, `^`
- Shift: `<<`, `>>`
- Comparison: `=`, `#`, `<`, `>`, `<=`, `>=`
- Logical: `&&`, `||`
- Exponentiation: `**`
- Set membership: `in`
- Floored division: `div`, `mod`

The parser binary rejects all of these in every context (const
expressions, CHP assignments, CHP sends, guard expressions).

**Root cause:** The generated parser files (`cast3Parse.m3`,
`cast3Lex.m3`) are dated April 18, while the grammar (`cast3.y`) was
updated April 19. The binary was built April 20 from stale generated
sources.

**Workaround:** Compound assignment operators (`+=`, `-=`, `*=`, `/=`,
`%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`) and increment/decrement (`++`,
`--`) DO work. Unary operators (`-`, `~`, `#` probe) also work.

**Affected tests:** op_arithmetic, op_bitwise, op_comparison,
op_cond_expr, op_floored_div, op_hash_ne_probe (binary `#`),
op_in_membership, op_logical, op_qualified_field (removed `p.x + p.y`),
op_seq_par (removed `a + b`), op_shift.

## 2. `**` exponentiation operator

**Status:** The manual documents `**` as an exponentiation operator and
the grammar includes `T_EXP "**"` and the production
`exp_expr: exp postfix_expr T_EXP exp_expr`. However, this is part of
the broader binary-operator breakage described above.

## 3. Function calls in expressions

**Status:** Not tested. The grammar supports `call lvalue '(' expr_list ')'`
in `chp_lval_suffix` and `postfix_expr`. Whether it works in practice
was not validated in these lexical tests.
