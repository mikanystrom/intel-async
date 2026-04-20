# REFERENCE_STRUCTURE Contradictions — April 20, 2026

## Contradiction 1: `**` operator rejected

**Line**: 12, 13
**Code**: `const MASK = 2**N - 1;`
**Manual**: Section 13.1 Precedence Table, line 503: `** Exponentiation (right-associative)` — clearly documented as a valid operator.
**Grammar**: `cast3.y` has `%right T_EXP` and `exp postfix_expr T_EXP exp_expr` — the production exists.
**Parser binary**: Rejects `2**N` with `syntax error near '**'`.

**Root cause**: kyacc in LALR mode resolves the shift/reduce conflict on `T_EXP` by REDUCING `postfix_expr → single primary_expr` instead of SHIFTING `T_EXP`. kyacc defaults to REDUCE for unresolved conflicts (opposite of standard yacc). The `%right T_EXP` declaration does not help because the reduce rule (`exp_expr → single postfix_expr`) has no precedence association with `T_EXP`.

**Fix required**: Either add `-shift-default` flag to kyacc (proposed diff in `cast3/doc/kyacc-shift-default-diff.md`) or restructure the grammar so `**` is not in a shift/reduce conflict.

## Contradiction 2: Function calls rejected in expression context

**Affects**: Any line using `f(x)` as an expression value (e.g., `MipsArith.add_overflows(x, y)`, `b2i(true)`, `min(a, b)`)
**Manual**: Section 13.4 (Function Calls) documents `f(args)` as a valid expression.
**Grammar**: `postfix_expr:call lvalue '(' expr_list ')'` — the production exists.
**Parser binary**: Rejects `f(x)` with `syntax error near '('`.

**Root cause**: Same LALR reduce-default issue. After parsing `lvalue`, kyacc reduces to `postfix_expr:lvalue` instead of shifting `(` for `postfix_expr:call`.

## Consequence

REFERENCE_STRUCTURE.cast3 CANNOT be made to parse with the current parser binary without either:
1. Removing all `**` operators and function calls (which would make the file incorrect per the manual)
2. Fixing kyacc's LALR conflict resolution

I will NOT work around these parser bugs. The file is correct CHP-3 per the manual. The parser is wrong.
