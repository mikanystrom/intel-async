# Parser Conflict Audit Report (Issue #127)

**Date:** 2026-06-09
**Parser:** `cast3/parse/src/cast3.y` (kyacc LALR with `-shift-default`)
**kyacc source:** `~/cm3-git/caltech-parser/parserlib/kyacc/src/LALR.m3`

## Executive Summary

The cast3 parser produces **28 conflicts** (24 shift-reduce, 4 reduce-reduce)
and **4 unreduced rules**. Thanks to the `-shift-default` flag (added
April 2026), all shift-reduce conflicts resolve to **shift**, matching
standard yacc behavior. Of the 28 conflicts:

| Category | Count | Correct | Suspicious |
|----------|-------|---------|------------|
| Expression precedence (S/R) | 22 | 22 | 0 |
| Guard element (S/R) | 2 | 2 | 0 |
| Reduce-reduce | 4 | 2 | 2 |
| **Total** | **28** | **26** | **2** |

The two suspicious conflicts involve dual-use of `lvalue '?'` (recv-discard
vs recv-expression, state 638) and `lvalue '(' expr_list ')'` (CHP call
vs expression call, state 755). Both are LALR inadequacies where two
semantically distinct contexts merge into one state. See §4 for analysis.

## 1. kyacc Conflict Resolution (Background)

### 1.1 How kyacc Resolves Conflicts

**File:** `LALR.m3`, procedure `BuildTransitions()`, lines 788–832.

For shift-reduce conflicts:

1. `Rule.Compare(reduceRule, shiftRule, TRUE)` compares precedence.
2. If the reduce rule has higher precedence → **reduce**.
3. If the shift rule has higher precedence → **shift**.
4. If equal precedence and `%left` → **reduce** (left-associative).
5. If equal precedence and `%right` → **shift** (right-associative).
6. If no precedence (either rule has `prec=0`) → **tie** → warning emitted.

On a tie (step 6), because `-shift-default` is enabled
(`gShiftDefault = TRUE`, line 809):
- **SHIFT always wins** (standard yacc behavior).
- Without `-shift-default`, kyacc would REDUCE for non-epsilon rules
  (opposite of standard yacc — see `kyacc-shift-default-20260419.md`).

For reduce-reduce conflicts:

1. The rule with higher precedence (per `Rule.Compare`) wins.
2. On tie (both `prec=0`), the first rule encountered during closure
   computation wins — typically the one with the lower rule number
   (earlier in the grammar file).

### 1.2 Parser Configuration

The m3makefile uses `ParserLALRShift("cast3","cast3")`, which invokes
kyacc with flags `-lalr -shift-default`. This means:
- LALR(1) mode (not canonical LR(1))
- Standard yacc shift-default on ties

### 1.3 Precedence Declarations in `cast3.y`

```
Line  Declaration                                       Level  Assoc
1     %left T_OR_OR                                     1      left
2     %left T_AND_AND                                   2      left
3     %left '|'                                         3      left
4     %left '^'                                         4      left
5     %left '&'                                         5      left
6     %nonassoc '=' '#' T_LEQ T_GEQ T_IN '<' '>'       6      nonassoc
7     %left T_LSHIFT T_RSHIFT                           7      left
8     %left '+' '-'                                     8      left
9     %left '*' '/' '%' T_DIV_KW T_MOD_KW               9      left
10    %right T_EXP                                      10     right
11    %left lvalue_postfix_expr named_type_type_expr     11     left
12    %left '(' '[' '{' '.'                             12     left
```

**Comparison with LRM §13.1:**

| LRM Prec | LRM Operators | Grammar Level | Match? |
|----------|---------------|---------------|--------|
| 1 (low)  | `\|\|`        | 1             | ✓ |
| 2        | `&&`          | 2             | ✓ |
| 3        | `\|`          | 3             | ✓ |
| 4        | `^`           | 4             | ✓ |
| 5        | `&`           | 5             | ✓ |
| 6        | `= # < > <= >= in` | 6        | ✓ |
| 7        | `<< >>`       | 7             | ✓ |
| 8        | `+ -`         | 8             | ✓ |
| 9        | `* / % div mod` | 9           | ✓ |
| 10       | `+ - ~` (unary) | (structural) | ✓ (see note) |
| 11       | `**`          | 10            | ✓ |
| 12 (high)| `. [] {} ++ -- ? #?` | 11–12  | ✓ |

**Note on unary operators:** Unary `+`, `-`, `~` are handled structurally
(the `unary_expr` production wraps `exp_expr`), not via `%left`/`%right`.
This correctly places them between multiplicative (prec 9) and
exponentiation (prec 10 / LRM prec 11). The grammar correctly parses
`-a ** b` as `-(a ** b)`.

**All precedence declarations match the LRM.** Associativity is correct:
all binary operators are left-associative except `**` (right-associative)
and relationals (non-associative), matching LRM §13.1.

## 2. Shift-Reduce Conflicts: Expression Precedence Chain (22 conflicts)

These arise because the grammar uses a precedence-climbing structure
where each level has a "pass-through" rule (e.g., `add_expr → mul_expr`).
Pass-through rules contain no terminals, so they have `prec=0` (no
precedence). When a higher-precedence operator appears as lookahead,
`Rule.Compare` returns 0 (tie), the warning is emitted, and
shift-default resolves to **shift**.

**All 22 are correct.** Shifting the higher-precedence operator is
the right behavior — it's exactly what standard yacc does.

### 2.1 Detailed Listing

| # | State | Reduce Rule | Shift Rule | Lookahead | Resolution | Correct? |
|---|-------|-------------|------------|-----------|------------|----------|
| 1 | 76 | `x_expr` (lor→expr) | `lor_lor_expr` | `T_OR_OR` | shift | ✓ |
| 2 | 77 | `single_lor_expr` (land→lor) | `land_land_expr` | `T_AND_AND` | shift | ✓ |
| 3 | 78 | `single_land_expr` (or→land) | `or_or_expr` | `\|` | shift | ✓ |
| 4 | 79 | `single_or_expr` (xor→or) | `xor_xor_expr` | `^` | shift | ✓ |
| 5 | 80 | `single_xor_expr` (and→xor) | `and_and_expr` | `&` | shift | ✓ |
| 6 | 82 | `single_rel_expr` (shift→rel) | `eq_rel_expr` | `=` | shift | ✓ |
| 7 | 82 | `single_rel_expr` | `ne_rel_expr` | `#` | shift | ✓ |
| 8 | 82 | `single_rel_expr` | `lt_rel_expr` | `<` | shift | ✓ |
| 9 | 82 | `single_rel_expr` | `gt_rel_expr` | `>` | shift | ✓ |
| 10 | 82 | `single_rel_expr` | `le_rel_expr` | `T_LEQ` | shift | ✓ |
| 11 | 82 | `single_rel_expr` | `ge_rel_expr` | `T_GEQ` | shift | ✓ |
| 12 | 82 | `single_rel_expr` | `set_in_rel_expr` | `T_IN` | shift | ✓ |
| 13 | 82 | `single_rel_expr` | `lshift_shift_expr` | `T_LSHIFT` | shift | ✓ |
| 14 | 82 | `single_rel_expr` | `rshift_shift_expr` | `T_RSHIFT` | shift | ✓ |
| 15 | 83 | `single_shift_expr` (add→shift) | `add_add_expr` | `+` | shift | ✓ |
| 16 | 83 | `single_shift_expr` | `sub_add_expr` | `-` | shift | ✓ |
| 17 | 84 | `single_add_expr` (mul→add) | `mul_mul_expr` | `*` | shift | ✓ |
| 18 | 84 | `single_add_expr` | `slash_div_mul_expr` | `/` | shift | ✓ |
| 19 | 84 | `single_add_expr` | `pct_mod_mul_expr` | `%` | shift | ✓ |
| 20 | 84 | `single_add_expr` | `div_kw_mul_expr` | `T_DIV_KW` | shift | ✓ |
| 21 | 84 | `single_add_expr` | `mod_kw_mul_expr` | `T_MOD_KW` | shift | ✓ |
| 22 | 87 | `single_exp_expr` (postfix→exp) | `exp_exp_expr` | `T_EXP` | shift | ✓ |

## 3. Shift-Reduce Conflicts: Guard Elements (2 conflicts)

| # | State | Reduce Rule | Shift Rule | Resolution | Correct? |
|---|-------|-------------|------------|------------|----------|
| 23 | 870 | `plain_guard_element` | `repl_nondet_guard_element` | shift | ✓ |
| 24 | 871 | `plain_guard_element` | `repl_det_guard_element` | shift | ✓ |

### Analysis

After parsing a complete `guard` (which ends with `chp_stmt_seq`), with
lookahead `(`:

- **Reduce:** Complete the guard as `plain_guard_element`. Then `(` would
  need to be consumed by the next production (guard_list continuation
  after `:` or `[[`), but the separator hasn't been parsed yet, so `(`
  would be invalid.

- **Shift:** Begin parsing `(` as the start of a replicated guard element
  (`repl_det` or `repl_nondet`).

The shift resolution is **correct** but inconsequential for valid programs.
In valid syntax, after a complete guard body, the only valid continuations
are `:` (nondet separator), `[[` (det separator), or `]` (end of
selection). The token `(` at this position is a syntax error regardless
of the resolution. For valid programs, this state is unreachable with
`(` as lookahead.

## 4. Reduce-Reduce Conflicts (4 conflicts)

Reduce-reduce conflicts are resolved by `Rule.Compare`: the rule with
higher precedence wins. When both have `prec=0`, the first rule
encountered during closure computation wins (typically earlier in the
grammar file).

### 4.1 State 237: `empty_opt_func_body` vs `empty_chp_body` — HARMLESS

| Reduce A | Reduce B | Winner |
|----------|----------|--------|
| `empty_opt_func_body` (line 81) | `empty_chp_body` (line 303) | A (earlier) |

**Context:** Module body: `T_BEGIN opt_func_body T_END`.

`opt_func_body` is either empty or `func_body → chp_body`.
`chp_body` can also be empty.

So `T_BEGIN T_END` can parse as either:
- `opt_func_body = empty` (no body)
- `opt_func_body = body(chp_body = empty)` (body with empty CHP)

**Assessment: HARMLESS.** Both reductions produce semantically identical
results (an empty module body). The parser extension code
(`cast3ParseExt.m3`) must handle both empty representations, but the
grammar is not incorrect.

### 4.2 State 955: `ident_type_name` vs `ident_lvalue` — HARMLESS

| Reduce A | Reduce B | Winner |
|----------|----------|--------|
| `ident_type_name` (line 507) | `ident_lvalue` (line 511) | A (earlier) |

**Context:** A bare `T_IDENT` can be either a `type_name` or an `lvalue`.

- `type_name` is used in `type_expr: named_type → type_name` and
  `type_expr: inst_type → type_name '(' actual_list ')'`
- `lvalue` is used in `postfix_expr`, `chp_atomic: lval_action`, etc.

**Assessment: HARMLESS.** This is a standard LALR inadequacy.
The `type_name` and `lvalue` nonterminals share the same structure
(`T_IDENT`, qualified with `.`). In practice, the parser extension code
can interpret the result correctly because the semantic actions for
`type_name` and `lvalue` produce the same AST node for a bare identifier.
The conflict is on lookahead tokens where both `type_name` and `lvalue`
contexts are live (e.g., after `T_IDENT` when it could be either a type
reference or a variable reference). Since both nonterminals produce
identical AST representations for identifiers, the resolution is correct.

### 4.3 State 638: `recv_discard_chp_lval_suffix` vs `recv_expression_postfix_expr` — SUSPICIOUS

| Reduce A | Reduce B | Winner |
|----------|----------|--------|
| `recv_discard_chp_lval_suffix` (line 352) | `recv_expression_postfix_expr` (line 459) | A (earlier) |

**Context:** After `lvalue '?'`, is this a recv-discard CHP statement
or a recv-expression?

- `recv_discard`: `chp_lval_suffix → '?'` (line 352). Combined with
  `lvalue` to form `lval_action` (CHP statement). Used as: `ch?;`
  (receive and discard).
- `recv_expression`: `postfix_expr → lvalue '?'` (line 459). Used in
  expression contexts. Used as: `x := ch?` (receive into expression).

**Assessment: SUSPICIOUS.** If both contexts merge in LALR state 638,
and `recv_discard` always wins, then `lvalue '?'` in expression position
would be misreduced as a CHP statement, causing a parse error.

**Mitigation factors:**
1. In current CAST-3 practice, `ch?` in expression position (recv-expression)
   appears primarily in assignments (`x := ch?`), not in guard conditions.
   The REFERENCE files use `#ch` (probe) for guards, not `ch?`.
2. The LALR states may actually be distinct for the two contexts despite
   the warning — this depends on the full item set of state 638. The
   warning only indicates that the rule pair *can* conflict, not that it
   *does* for all lookaheads in all contexts.
3. If this is a real problem, it would manifest as a parse error (not a
   silent misparse), because a CHP-statement reduction in expression
   position would fail at a higher-level production.

**Recommendation:** Test with `x := ch?` and `val(ch?, 8)` to verify
they parse correctly. If they fail, the grammar needs restructuring
(e.g., unify recv-discard and recv-expression into a single production
and disambiguate in semantic actions).

### 4.4 State 755: `call_chp_lval_suffix` vs `call_postfix_expr` — SUSPICIOUS

| Reduce A | Reduce B | Winner |
|----------|----------|--------|
| `call_chp_lval_suffix` (line 355) | `call_postfix_expr` (line 457) | A (earlier) |

**Context:** After `lvalue '(' expr_list ')'`, is this a CHP procedure
call statement or a function call expression?

- `call_chp_lval_suffix`: `chp_lval_suffix → '(' expr_list ')'` (line 355).
  Combined with `lvalue` for `lval_action` (CHP call statement).
- `call_postfix_expr`: `postfix_expr → lvalue '(' expr_list ')'` (line 457).
  Used in expression contexts: `x := f(a)`.

**Assessment: SUSPICIOUS.** Same class of issue as state 638. If both
contexts merge in state 755, function calls in expression position
(`x := f(a)`, `f(a) + 1`) would be misreduced as CHP call statements.

**Mitigation factors:**
1. Same as state 638 — the LALR states may be distinct for expression vs
   statement contexts.
2. In practice, function calls in expressions are heavily used and
   presumably work (the test suite would catch regressions). This
   suggests the LALR states are in fact separate for the common cases.
3. If misreduction occurs, it produces a parse error (not silent
   misparse).

**Recommendation:** Verify that `x := f(a)` and `f(a) + g(b)` parse
correctly. If issues arise, restructure by moving `call` into the
`lvalue` production (as suggested in `kyacc-shift-default-20260419.md`).

## 5. Unreduced Rules (4 rules)

```
Rule never reduced: single_port_binding_list
Rule never reduced: cons_port_binding_list
Rule never reduced: x_port_binding
Rule never reduced: named_port_binding
```

These rules define `port_binding_list` and `port_binding` (lines 168–174
of `cast3.y`), but no production references `port_binding_list`. The
rules are dead code — they were likely intended for a feature (e.g.,
port bindings in instantiation) that is handled differently (via
`actual_list` in `inst_type`).

**Recommendation:** Remove the dead rules to reduce parser state count
and eliminate confusion.

## 6. Additional Observation: `a ** -b`

The grammar structure prevents `a ** -b` from parsing. The `exp_expr`
rule is:

```
exp_expr:
  single         postfix_expr
  exp            postfix_expr T_EXP exp_expr
```

The right-hand side of `**` is `exp_expr`, which can only be
`postfix_expr` or another `**` chain — it cannot be a `unary_expr`.
So `a ** -b` requires parentheses: `a ** (-b)`.

This is consistent with many languages (e.g., Haskell rejects `-a ^ b`
at the expression level), and the LRM does not explicitly require
`a ** -b` to work without parentheses. However, it may surprise users.
Noting for completeness — this is not a conflict, just a structural
limitation.

## 7. Summary

| # | State | Type | Conflict | Resolution | Assessment |
|---|-------|------|----------|------------|------------|
| 1–22 | 76–87 | S/R | Expr precedence chain | Shift | **CORRECT** |
| 23 | 870 | S/R | Guard element vs repl-nondet | Shift | **CORRECT** |
| 24 | 871 | S/R | Guard element vs repl-det | Shift | **CORRECT** |
| 25 | 237 | R/R | Empty opt_func_body vs empty chp_body | Earlier rule | **HARMLESS** |
| 26 | 955 | R/R | ident as type_name vs lvalue | Earlier rule | **HARMLESS** |
| 27 | 638 | R/R | recv_discard vs recv_expression | Earlier rule | **SUSPICIOUS** |
| 28 | 755 | R/R | CHP call vs expr call | Earlier rule | **SUSPICIOUS** |

**Bottom line:** 26 of 28 conflicts are correct or harmless. Two
reduce-reduce conflicts (states 638 and 755) are LALR inadequacies
that could theoretically cause misparses in contexts where CHP statements
and expressions overlap. Both need verification with targeted test
cases. If problems are found, the fix is to restructure the grammar to
unify the dual-use productions.
