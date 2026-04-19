# Grammar Ambiguities and Edge Cases Review — April 19, 2026

Reviewed files:
- `cast3/parse/src/cast3.y` (491 lines)
- `cast3/parse/src/cast3ParseExt.e` (1110 lines)

## Summary

- 16 grammar/semantic-action mismatches (BLOCKING — parser cannot build)
- 5 LALR conflicts and ambiguities
- 5 grammar accepts things the language should reject
- 3 grammar rejects things the language should allow
- 5 edge cases worth noting

---

## 1. Grammar vs Semantic Action Mismatches (BLOCKING)

These are production names in cast3.y that do not match the
production names in cast3ParseExt.e.  kext will fail on build
because it matches by production name.

### 1.1. chp_atomic: lval_action vs qname_action

- `.y` line 302: `lval_action  lvalue chp_lval_suffix`
- `.e` line 905: `qname_action { VAR lv := QNameToExpr($1, $1.cnt); ...`

Name mismatch. Also: the `.y` uses `lvalue` (which has `val : TEXT`
only), but the `.e` accesses `$1.cnt` (which only exists on
`qualified_name`).  If built, this would crash at runtime.

### 1.2. chp_atomic: proc_call missing from .e

- `.y` line 303: `proc_call  lvalue '(' expr_list ')'`
- `.e`: no `proc_call` action exists

### 1.3. subcells_stmt: instance_simple vs instance

- `.y` line 161: `instance_simple  T_VAR T_IDENT ':' qualified_name '(' port_binding_list ')' new_inst_tail ';'`
- `.e` line 551: `instance { IF $2.cnt = 3 THEN ...`

Name mismatch: `.y` calls it `instance_simple`, `.e` calls it
`instance`.

### 1.4. subcells_stmt: array_inst_simple vs array_inst

- `.y` line 162: `array_inst_simple  T_VAR T_IDENT '[' T_IDENT ']' ':' qualified_name '(' port_binding_list ')' new_inst_tail ';'`
- `.e` line 601: `array_inst { IF $3.cnt = 3 THEN ...`

Same: `.y` says `array_inst_simple`, `.e` says `array_inst`.

### 1.5. postfix_expr: lvalue vs qname

- `.y` line 430: `lvalue  lvalue`
- `.e` line 1056: `qname { $$.val := QNameToExpr($1, $1.cnt) }`

Name mismatch. Also: `.y` uses `lvalue` (no `cnt`), `.e` accesses
`$1.cnt`.

### 1.6. postfix_expr: call missing from .e

- `.y` line 431: `call  lvalue '(' expr_list ')'`
- `.e`: no `call` action for postfix_expr

### 1.7. chp_lval_suffix: call in .e, not in .y

- `.e` line 971: `call { $$.val := $1; $$.cnt := 17 }`
- `.y` lines 329–345: no `call` production in chp_lval_suffix

Reverse mismatch: `.e` has an action for a production the grammar
doesn't define.

### 1.8. new_inst_tail: bindings missing from .e

- `.y` line 175: `bindings  '(' port_binding_list ')'`
- `.e` lines 754–756: only `empty` and `qualified` — no `bindings`

### 1.9. param_list: comma_cons missing from .e

- `.y` line 188: `comma_cons  param_list ',' param`
- `.e` lines 770–773: only `empty`, `single`, `semi_cons`

### 1.10. type_expr: inst_type and inst_qual_type missing from .e

- `.y` line 236: `inst_type  qualified_name '(' actual_list ')'`
- `.y` line 237: `inst_qual_type  qualified_name '(' actual_list ')' '.' T_IDENT`
- `.e`: no actions for either

### 1.11. top_level: 9 productions missing from .e

The `.y` defines these top_level productions with no corresponding
semantic actions in the `.e`:

| Line | Production |
|------|-----------|
| 18 | `module_no_begin` |
| 19 | `module_exp_no_begin` |
| 21 | `implicit_generic_mod` |
| 22 | `implicit_generic_mod_nb` |
| 23 | `implicit_generic_mod_exp` |
| 24 | `implicit_generic_mod_exp_nb` |
| 25 | `module_inst` |
| 26 | `module_inst_short` |
| 27 | `module_extends` |

### 1.12. decl: reveal_partial_inst missing from .e

- `.y` line 61: `reveal_partial_inst  T_REVEAL T_IDENT T_SUBTYPE qualified_name '(' actual_list ')' '.' T_IDENT ';'`
- `.e`: no action

### 1.13. decl: task_signature and task_signature_void missing from .e

- `.y` lines 83–84: `task_signature` and `task_signature_void`
- `.e`: no actions

### 1.14. ghost_assign attribute error

- `.y` line 319: `ghost_assign  T_GHOST lvalue T_ASSIGN expr`
- `.e` line 944: `ghost_assign { $$.val := "(ghost-assign " & QNameToExpr($1, $1.cnt) & " " & $2 & ")" ...`

`$1` is `lvalue` which has `{ val : TEXT; }` only — no `cnt`
attribute.  `$1.cnt` is an invalid reference.

### 1.15. chp_lval_suffix:recv attribute error

- `.y` line 342: `recv  '?' lvalue`
- `.e` line 957: `recv { $$.val := QNameToExpr($1, $1.cnt); $$.cnt := 3 }`

Same issue: `$1` is `lvalue`, which has no `cnt`.

### 1.16. postfix_expr:recv_expression/peek_expression attribute error

- `.y` lines 432–433: `recv_expression lvalue '?'`, `peek_expression lvalue T_PEEK_OP`
- `.e` lines 1057–1058: both use `QNameToExpr($1, $1.cnt)` — `$1` is `lvalue`, no `cnt`

---

## 2. LALR Conflicts and Ambiguities

### 2.1. `<` ambiguity: comparison vs reduce expression

- `rel_expr:lt  shift_expr '<' shift_expr` (line 394)
- `reduce_add  '<' '+' T_IDENT ':' range ':' expr '>'` (line 459)

When the parser sees `<` after an expression, it must decide:
is this `a < b` (comparison) or `<+i:N:body>` (reduce)?  The
second alternative requires `<` followed by an operator (`+`,
`*`, etc.), so the LALR(1) lookahead resolves this: `<` followed
by `+` at the right precedence level is a reduce expression.
**Not a real conflict** — LALR(1) handles it.

### 2.2. `>` ambiguity in conditional expression

- `cond_expr  T_COND_OPEN expr T_ARROW expr ':' T_ELSE T_ARROW expr '>'` (line 446)
- `rel_expr:gt  shift_expr '>' shift_expr` (line 395)

The closing `>` of `<? ... >` could be confused with the `>`
comparison operator inside the conditional.  Example:
`<? x > 10 -> a : else -> b >` — the parser must determine
which `>` closes the conditional.  T_COND_OPEN (`<?`) is a
distinct token, so the parser knows it's inside a conditional
and the final `>` closes it.  However, `<? x > 10 > 5 -> ...>`
would be ambiguous. **Potential issue with nested `>` in
conditional guards.**

### 2.3. `{` ambiguity: enum vs encoding

- `type_expr:enum  '{' enum_list '}'` (line 221)
- `encoding:explicit  '{' enum_binding_list '}'` (line 278)

These are in different contexts (`type_expr` vs `encoding`
following `T_AS` in `represents`), so no conflict.
**Not a real conflict.**

### 2.4. `=` ambiguity in var_decl_init

- `var_decl_init  T_VAR ident_list ':' type_expr '=' expr` (line 316)
- `func_body:assign  T_IDENT '=' expr` (line 93)
- `enum_binding:int_val  T_IDENT '=' T_INTEGER` (line 285)

The `=` token is used for initializers, function return assignment,
and enum bindings.  These are in different contexts (CHP, func_body,
enum) so no LALR conflict.  But `var x : nat[8] = 0` vs
`x = 0` (in func_body) is semantically different — one is
declaration-init, the other is return-assignment.  The grammar
distinguishes by context.  **Not a conflict but confusing.**

### 2.5. Qualified name limited to one level

- `qualified_name:qualified  T_IDENT '.' T_IDENT` (line 31)

Non-recursive: only supports `A.B`, not `A.B.C`.  The `lvalue`
nonterminal supports arbitrary depth via left recursion
(`lvalue '.' T_IDENT`).  So `x.y.z` works in expressions/CHP
but NOT in type contexts, imports, or subcells instances.
**Design limitation, not a bug.**

---

## 3. Grammar Accepts Things It Shouldn't

### 3.1. Mismatched closing names not checked

- `interface  T_INTERFACE T_IDENT ';' decl_list T_END T_IDENT '.'` (line 13)

Both T_IDENT tokens are captured but the grammar doesn't enforce
they match.  `interface Foo; end Bar.` parses successfully.
This is by design (semantic check, not syntactic) but worth noting.

### 3.2. var_decl_init uses `=` not `:=`

- `var_decl_init  T_VAR ident_list ':' type_expr '=' expr` (line 316)

CHP assignment uses `:=` (T_ASSIGN), but variable initialization
uses `=`.  This is inconsistent with the rest of the CHP syntax.
The manual is ambiguous on this point (see review-consistency).

### 3.3. assert_msg comma conflicts with parallel composition

- `assert_msg  T_ASSERT '(' expr ',' expr ')'` (line 306)

Inside CHP, `,` is the parallel composition operator.
`assert(x < 100, "msg")` — the `,` could be parsed as:
(a) assert_msg separator, or (b) parallel composition.
Because `assert(` starts a fixed production, the parser
handles this correctly inside `()`.  BUT if `assert` appears
inside `(chp_stmt_seq)`, the outer `()` creates a CHP paren
group where `,` means parallel.  **Potential ambiguity in
nested contexts.**

### 3.4. Empty actual_list not allowed

- `actual_list:single  actual` (line 200)

No `empty` production.  `Foo()` with empty actuals fails.
`intf_inst` requires `qualified_name '(' actual_list ')'`
so `interface Bar = Foo() end Bar.` would be a parse error.
Should `actual_list` have an `empty` alternative?

### 3.5. Empty port_binding_list not allowed

- `port_binding_list:single  port_binding` (line 178)

No `empty` production.  Instance with empty bindings
`var x : Foo();` fails.  This may be intentional (every
instance needs at least one binding), but zero-port processes
exist (`process()`).

---

## 4. Grammar Rejects Things It Should Allow

### 4.1. Multi-level qualified names in type context

`A.B.C` cannot be parsed as a `qualified_name` (only one
level of `.`).  In expression/lvalue context, `lvalue` is
left-recursive and handles `a.b.c`.  But in `type_expr:qname`,
`import_item`, `subcells_stmt:instance_simple`, etc., only
single-level qualification is possible.

### 4.2. Function call in expression context may fail

`postfix_expr:call  lvalue '(' expr_list ')'` — function calls
require `lvalue` as the callee.  But `Mod.func(x)` would need
`Mod.func` to parse as `lvalue:field`, which works.  However,
`Mod.Generic(W).func(x)` does NOT work because `Mod.Generic(W)`
is not parseable by `lvalue` (no `(` in lvalue).  Instantiated
function references require `qualified_name:instantiated` which
doesn't exist in the current grammar (it was removed).

### 4.3. Guarded repetition supports only one guard

- `loop_guarded  '*' '[' expr T_ARROW chp_body ']'` (line 313)

Only one guard-body pair.  Multi-guard repetition like
`*[ a > b -> ...; b > a -> ... ]` requires
`*[ [ g1 -> s1 : g2 -> s2 ] ]` (nested selection inside
repetition).  The single-guard shorthand works for the common
case but the grammar doesn't document this limitation.

---

## 5. Edge Cases

### 5.1. Empty enum: `{ }`

`type_expr:enum_empty  '{' '}'` (line 222) produces `(enum-type)`.
Zero-element enum has zero cardinality — no valid values.
Semantically questionable but the grammar accepts it.

### 5.2. Zero-width types

`bits[0]`, `sbits[0]` parse correctly.  The `expr` in brackets
can be any expression including `0`.  These should be caught by
the elaborator, not the parser.

### 5.3. Single-element enum

`{ x }` parses as `enum_list:single T_IDENT` → `(enum-type "x")`.
Correct behavior.

### 5.4. Empty CHP body

`chp { }` → `chp_body:empty` → `(skip)`.  Correct: an empty
CHP block is skip.

### 5.5. Empty subcells block

`subcells { }` → `subcells_stmt_list:empty` → `""`.  Correct:
a process with no subcells has an empty subcells list.

---

## 6. Semantic Action Parameter Numbering

In kyacc's .e format, `$N` refers to the Nth RHS symbol that
carries a semantic value.  Keyword tokens (T_CONST, T_VAR, etc.)
and literal characters (';', '=', etc.) do NOT get numbered.
Only T_IDENT, T_INTEGER, T_STRING_LIT, T_HEX_LIT, T_BIN_LIT,
T_OCT_LIT, T_BASED_LIT, and nonterminals get numbered.

Spot-checked numbering:
- `intf_inst`: $1=T_IDENT(name), $2=qualified_name, $3=actual_list, $4=T_IDENT(close) — correct
- `proc_begin_named`: $1=T_IDENT(name), $2=formal_list, $3=type_expr, $4=func_body, $5=T_IDENT(close) — correct
- `instance_simple` (as `instance` in .e): $1=T_IDENT, $2=qualified_name, $3=port_binding_list, $4=new_inst_tail — correct
- `ghost_assign`: $1=lvalue, $2=expr — correct numbering BUT wrong type (lvalue has no cnt)

No parameter numbering errors found.  The issues are all
about type mismatches (lvalue vs qualified_name) and name
mismatches.

---

## Recommendations (prioritized)

1. **CRITICAL: Fix production name mismatches** between .y and .e.
   Either update the .y to match the .e names (qname_action,
   instance, array_inst, qname) OR update the .e to match the
   .y names (lval_action, proc_call, instance_simple,
   array_inst_simple, lvalue).

2. **CRITICAL: Fix attribute mismatches.**  If using `lvalue`
   (no cnt), the .e must not use `$1.cnt`.  If using
   `qualified_name` (has cnt), the .y must use qualified_name
   not lvalue.

3. **Add missing .e actions** for all 9 top_level module
   productions, inst_type, inst_qual_type, task_signature,
   reveal_partial_inst, new_inst_tail:bindings, comma_cons.

4. **Consider adding empty alternatives** to actual_list and
   port_binding_list for zero-argument cases.

5. **Document the single-guard repetition** limitation clearly.
