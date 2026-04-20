# Contradictions: ch11-process tests vs parser

Date: April 20, 2026.

## CRITICAL: Expressions limited to primary/postfix after := and !

**Manual says** (§14.9): Assignments and sends take full expressions:
```
<assign_stmt> ::= <lvalue> ':=' <expr>
<send_stmt>   ::= <expr> '!' <expr>
```

**Parser rejects** ANY expression with operators after `:=` or `!`:
- `x := x + 1` → FAIL at `+`
- `x := (x + 1)` → FAIL at `+`
- `R!x + 1` → FAIL at `+`
- `R!(x + 1)` → FAIL at `+`
- `x := x * 2` → FAIL at `*`

**Parser accepts** only primary/postfix expressions:
- `x := 0` → PASS
- `x := y` → PASS
- `R!42` → PASS

**Impact**: This blocks nearly all non-trivial CHP code.
Assignment with computed values and sends with computed values
are fundamental operations.  9 of 21 ch11-process tests fail
because of this single bug.

**Root cause**: The `chp_lval_suffix` productions for `assign`
(`:= expr`) and `send` (`! expr`) don't correctly parse full
`expr` — likely an LALR conflict causes early reduction.

**Files affected** (cannot be fixed without parser fix):
- EnvBlock.cast3
- ProcessChpEnv.cast3
- ProcessMultiPort.cast3
- ProcessNilPort.cast3
- ProcessPortArray.cast3
- SharedDirections.cast3
- SharedReadOnly.cast3
- SharedReadWrite.cast3

## SubcellElabIf: elab-if syntax in subcells

**Error**: `[ N = 1 -> var buf : ProcessChpOnly.T(L, R); ]`
fails at `=` in the guard `N = 1`.

**Likely cause**: same expression-parsing limitation — the
guard expression `N = 1` has `=` which might conflict.

## Var init in CHP uses := not =

Fixed in ProcessNilPort: `var x : nat[8] = 0` → `var x : nat[8] := 0`.
This is correct per the grammar:
```
chp_atomic: var_decl_init  T_VAR ident_list ':' type_expr T_ASSIGN expr
```

The `=` form is only valid inside `var ... begin ... end` blocks
(var_block_item production).
