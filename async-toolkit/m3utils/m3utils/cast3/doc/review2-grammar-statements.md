# Review 2: Grammar Consistency — Statements

Date: April 17, 2026.
Agent: A.

Scope: compare CHP-3 manual syntax against `cast3.y` grammar for
every CHP statement form.

Sources:
- Grammar: `cast3/parse/src/cast3.y` lines 314–391 (chp_body,
  chp_stmt_seq, chp_par_group, chp_atomic, chp_lval_suffix,
  guard_list, guard)
- Manual: `cast3-manual.tex` §Assignment (1773), §Send and Receive
  (1789), §Skip (1804), §Abort (1812), §Guarded Commands (1843),
  §Assert (1959), §Print (1975), §Counted Loops (1995)

## 1. Sequential composition (`;`)

**Manual** (1824): `S1; S2; S3` — semicolons separate.

**Grammar** (320): `chp_stmt_seq: seq chp_stmt_seq ';' chp_par_group`

**Match**: YES.  Semicolons separate sequential statements.  Grammar
binds `;` looser than `,` (parallel) because `chp_par_group` is a
level below `chp_stmt_seq`.

## 2. Parallel composition (`,`)

**Manual** (1832): `A?a, B?b, C?c` — commas separate.

**Grammar** (324): `chp_par_group: par chp_par_group ',' chp_atomic`

**Match**: YES.  Commas bind tighter than semicolons (grammar
structure confirms the manual's "comma binds tighter than semicolon"
statement).

## 3. Assignment (`:=`)

**Manual** (1775): `x := x + 1;`  Operator is `:=`.

**Grammar** (354): `chp_lval_suffix: assign T_ASSIGN expr`

**Match**: YES.

**Note**: Grammar also accepts `=` for assignment (line 355:
`eq_assign '=' expr`) and compound assignments `+=`, `-=`, etc.
(lines 356–365).  The manual documents `:=` and `++`/`--` but
doesn't mention compound assignments in the statement section.

**Gap**: Manual doesn't document compound assignments (`+=`, etc.)
in the CHP statements chapter.  They are listed in the operators
table (line 467 area) but not shown as statement syntax.  The
grammar accepts them; the manual should document them.

## 4. Send (`!`)

**Manual** (1792): `R!x;`

**Grammar** (366): `chp_lval_suffix: send '!' expr`

**Match**: YES.  Send is `lvalue '!' expr`.

## 5. Receive (`?`)

**Manual** (1793): `L?y;`

**Grammar** (367): `chp_lval_suffix: recv '?' lvalue`

**Match**: YES.  Receive is `lvalue '?' lvalue`.

**Note**: Grammar also has `recv_discard '?'` (line 368) — receive
that discards the value.  This matches FCSP's receive expression
`L?` (used as a statement, the value is discarded).

## 6. Skip

**Manual** (1807): `skip`

**Grammar** (329): `chp_atomic: skip T_SKIP`

**Match**: YES.

## 7. Abort

**Manual** (1815): `abort`

**Grammar** (331): `chp_atomic: abort T_ABORT`

**Match**: YES.

## 8. Assert

**Manual** (1964): `assert(sum = total);` and
`assert(idx < N, "index " + idx + " out of bounds");`
(two forms: one-arg and two-arg).

**Grammar** (330): `chp_atomic: assert_paren T_ASSERT '(' expr ')'`

**MISMATCH**: Grammar accepts only ONE argument (`expr`).  The manual
shows a two-argument form with a string message.  The grammar would
need `T_ASSERT '(' expr ',' expr ')'` for the two-argument variant.

**Gap**: Grammar doesn't support the two-argument assert form.
Either add it to the grammar or remove the two-argument example
from the manual.

## 9. Print

**Manual** (1980): `print(string -x)`, `print(Integer -x)`,
`print(bool -x)` — three overloads.

**Grammar** (333): `chp_atomic: print T_PRINT '(' expr ')'`

**Match**: YES.  The grammar accepts `print(expr)` with any
expression.  The overloading is resolved at the semantic level,
not the grammar level.

## 10. Deterministic selection (`[]`)

**Manual** (1877): `[ g1 -> S1 [] g2 -> S2 [] else -> S3 ]`

**Grammar** (334, 386): `chp_atomic: sel '[' guard_list ']'` with
`guard_list: det_cons guard_list T_DBRACKET guard`

**Match**: YES.  `T_DBRACKET` is the `[]` token.

## 11. Nondeterministic selection (`:`)

**Manual** (1876): `[ g1 -> S1 : g2 -> S2 : else -> S3 ]`

**Grammar** (385): `guard_list: nondet_cons guard_list ':' guard`

**Match**: YES.

## 12. Simple if (`#[...]`)

**Manual** (1888): `#[ G0 -> S0 [] G1 -> S1 ]`

**Grammar** (335): `chp_atomic: simple_if T_HASHBRACKET guard_list ']'`

**Match**: YES.  `T_HASHBRACKET` is the `#[` token.

## 13. Repetition (`*[...]`)

**Manual** (1907): `*[ S ]` (infinite) and `*[ g -> S ]` (guarded).

**Grammar** (336–337):
- `loop '*' '[' chp_body ']'` — infinite loop
- `loop_guarded '*' '[' expr T_ARROW chp_body ']'` — guarded loop

**Match**: YES.  Both forms are in the grammar.

**Note**: The manual says `*[ S ]` is short for `*[ true -> S ]`.
The grammar has a separate production for each, which is fine
(syntactic sugar handled by the parser).

## 14. Else guard

**Manual** (1871): `else` keyword in guard list.

**Grammar** (390): `guard: else_guard T_ELSE T_ARROW chp_stmt_seq`

**Match**: YES.

## 15. Var declaration

**Manual** (various places): `var x : nat[8];` and
`var x : nat[8] = 0;`

**Grammar** (339–340):
- `var_decl T_VAR ident_list ':' type_expr`
- `var_decl_init T_VAR ident_list ':' type_expr '=' expr`

**Match**: YES.

## 16. Var-begin-end block

**Manual** (§Procedures, shows `var ... begin ... end` blocks):
```
var mask : nat;
begin
  ...
end sign_ext;
```

**Grammar** (347): `chp_var_block T_VAR var_block_items T_BEGIN
chp_body T_END`

**Match**: YES.  Grammar supports the M3-style `var ... begin ...
end` block structure.

## 17. Ghost statements

**Manual** (Ghost State chapter): `ghost var total : nat;` and
`ghost total := total + x;`

**Grammar** (341–343):
- `ghost_var_decl T_GHOST T_VAR ident_list ':' type_expr`
- `ghost_var_decl_init T_GHOST T_VAR ident_list ':' type_expr '=' expr`
- `ghost_assign T_GHOST lvalue T_ASSIGN expr`

**Match**: YES.

## 18. Counted loops

**Manual** (2000): `<i : N : body>` (sequential) and
`<,i : N : body>` (parallel).

**Grammar** (344–345):
- `chp_elab_loop '<' T_IDENT ':' range ':' chp_body '>'`
- `chp_elab_par_loop '<' ',' T_IDENT ':' range ':' chp_body '>'`

**Match**: YES.

## 19. Pragma

**Manual** (scheduling pragmas chapter): `pragma schedule_together(L, M);`

**Grammar** (332): `chp_atomic: pragma T_PRAGMA T_IDENT '(' pragma_arg_list ')'`

**Match**: YES.

## 20. Parenthesized grouping

**Manual** (§Parallel Composition, implicitly): parentheses for
grouping `(S0; S1), (S2; S3)`.

**Grammar** (338): `chp_atomic: paren '(' chp_stmt_seq ')'`

**Match**: YES.

## 21. Compound assignment operators

**Manual**: Listed in the operators table (line 467: `+= -= *= /=
%= &= |= ^= <<= >>=`) but NOT shown as statement syntax in the
CHP statements chapter.

**Grammar** (356–365): Full set of compound assignments:
`T_PLUS_ASSIGN`, `T_MINUS_ASSIGN`, `T_MUL_ASSIGN`, `T_DIV_ASSIGN`,
`T_MOD_ASSIGN`, `T_AND_ASSIGN`, `T_OR_ASSIGN`, `T_XOR_ASSIGN`,
`T_LSHIFT_ASSIGN`, `T_RSHIFT_ASSIGN`.

**Gap**: Grammar supports 10 compound assignment operators.  Manual
doesn't show them as CHP statements.  Should add an example:
`x += 1;` is equivalent to `x := x + 1`.

## 22. `=` as assignment (FCSP compatibility)

**Manual**: Uses `:=` throughout.

**Grammar** (355): `eq_assign '=' expr` — the grammar accepts `=`
as an assignment operator (for FCSP backward compatibility).

**Gap**: The manual documents `:=` as the assignment operator and
`=` as the equality operator.  The grammar accepts BOTH `=` and
`:=` for assignment.  This is undocumented and potentially
confusing.  Should either: (a) document `=` as a deprecated
FCSP-compatible form, or (b) remove it from the grammar.

## Summary

| Item | Match? | Notes |
|------|--------|-------|
| 1. Sequential (`;`) | YES | |
| 2. Parallel (`,`) | YES | Binding confirmed |
| 3. Assignment (`:=`) | YES | |
| 4. Send (`!`) | YES | |
| 5. Receive (`?`) | YES | + discard form |
| 6. Skip | YES | |
| 7. Abort | YES | |
| 8. Assert | **MISMATCH** | Grammar: 1-arg only; manual: 2-arg too |
| 9. Print | YES | |
| 10. Deterministic `[]` | YES | |
| 11. Nondeterministic `:` | YES | |
| 12. Simple if `#[...]` | YES | |
| 13. Repetition `*[...]` | YES | Both infinite and guarded |
| 14. Else guard | YES | |
| 15. Var declaration | YES | |
| 16. Var-begin-end | YES | |
| 17. Ghost statements | YES | |
| 18. Counted loops | YES | Sequential and parallel |
| 19. Pragma | YES | |
| 20. Parenthesized group | YES | |
| 21. Compound assign | **GAP** | Grammar has; manual doesn't show as stmt |
| 22. `=` as assignment | **GAP** | Grammar accepts; manual says `:=` only |

**Overall**: 19/22 match.  Three gaps:
1. Assert two-argument form (manual shows it, grammar doesn't have it)
2. Compound assignment syntax (grammar has 10 forms, manual omits them from stmt chapter)
3. `=` as assignment (grammar accepts it, manual doesn't mention it)
