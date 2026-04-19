# Manual Completeness Review — April 19, 2026

Cross-reference of `cast3/doc/cast3-manual.tex` (3689 lines) against
`cast3/parse/src/cast3.y` (491 lines) and the elaborator. Findings
below.

## 1. Grammar Features Not in Manual

### 1a. Module without begin..end body

The grammar (lines 18-19) accepts modules without `begin...end`:

```
module_no_begin      T_MODULE T_IDENT ';' decl_list T_END T_IDENT '.'
module_exp_no_begin  T_MODULE T_IDENT T_EXPORTS export_list ';' decl_list T_END T_IDENT '.'
```

This is `module M; ... end M.` (no `begin end`). The manual says
"If empty, write `begin end`" (§7.1, line 1203) but the grammar
also accepts `end` without `begin`. **Undocumented.**

### 1b. Module with parameter list (generic modules)

The grammar (lines 21-24) accepts modules with parameter lists:

```
implicit_generic_mod     T_MODULE T_IDENT '(' param_list ')' ';' ...
implicit_generic_mod_exp T_MODULE T_IDENT '(' param_list ')' T_EXPORTS ...
```

The manual (§7.1, line 1194) says "Modules have no parameter list.
Parameters come from the like-named interface." But the parser
DOES accept `module M(W : nat); ...`. **Contradiction between
manual and grammar.** Manual says no; grammar says yes. Per AGENTS.md
the manual is the spec — but the grammar was deliberately added
to support this.

### 1c. Module extends

The grammar (line 27) accepts:

```
module_extends  T_MODULE T_IDENT T_EXTENDS qualified_name ';' ...
```

The manual (§1, line 281) says "No module extends/replace." But the
grammar DOES support it. **Contradiction.** Tests currently have
`.expected-error` files for this feature, but the parser accepts it.

### 1d. Module instantiation

The grammar (lines 25-26) accepts:

```
module_inst       T_MODULE T_IDENT '=' qualified_name '(' actual_list ')' T_END T_IDENT '.'
module_inst_short T_MODULE T_IDENT '=' qualified_name '(' actual_list ')' ';'
```

The manual's grammar (§14.2) does not include module instantiation.
**Undocumented.** The manual grammar only shows interface instantiation.

### 1e. Instance without `new` keyword in subcells

The grammar (lines 161-162) accepts instances with and without `new`:

```
instance_simple   T_VAR T_IDENT ':' qualified_name '(' port_binding_list ')' ...
new_instance      T_VAR T_IDENT ':' T_NEW qualified_name '(' port_binding_list ')' ...
```

Manual (§12.2, line 2957) says "Instance declarations require the
`new` keyword." But grammar accepts both. **Grammar more permissive
than manual.**

### 1f. Instance port bindings without `.T()` tail

The grammar's `new_inst_tail` (lines 172-175) accepts three forms:

```
empty           (* just the type name, no bindings *)
qualified       '.' T_IDENT '(' port_binding_list ')'   (* Module.T(ports) *)
bindings        '(' port_binding_list ')'                (* Module(ports) *)
```

The third form `Module(ports)` (no `.T`) is not documented in the
manual. The manual only shows `Module(args).T(ports)`.
**Undocumented shorthand.**

### 1g. `channel(type_expr)` as type expression

Grammar line 220: `T_CHANNEL '(' type_expr ')'` — `channel(bits[32])`.
The manual (§4.11, line 937) describes channels as "untyped connection
handles" created with `new(channel)` and the subcells grammar shows
`var c : channel(bits[32]);`. But the type expression grammar in the
manual (§14.7) lists `channel` without the parenthesized type argument.
**Type syntax `channel(T)` undocumented in the manual's grammar.**

### 1h. `type_proc_def` — concrete process type with inline body

Grammar line 52:

```
type_proc_def  T_TYPE T_IDENT '=' T_PROCESS '(' port_list ')' '=' process_block_list T_END ';'
```

This allows `type T = process (...) = chp { ... } end;` — a concrete
process type with an inline body, NOT via reveal. The manual only
shows process types as opaque (`type T <: process(...)`) with
separate `reveal`. **Undocumented inline process definition form.**

### 1i. `reveal_partial_inst` — partial reveal with instantiation

Grammar line 61:

```
reveal_partial_inst  T_REVEAL T_IDENT T_SUBTYPE qualified_name '(' actual_list ')' '.' T_IDENT ';'
```

This allows `reveal T <: Module(args).T;` — partial reveal with
instantiated qualified name. The manual's grammar (§14.6) does not
include this form; it only shows `reveal T <: ident` or
`reveal T <: ident (port_map)`. **Undocumented.**

### 1j. Task signatures in interfaces

Grammar lines 83-84:

```
task_signature       T_TASK T_IDENT '(' formal_list ')' ':' type_expr ';'
task_signature_void  T_TASK T_IDENT '(' formal_list ')' ';'
```

The manual says interfaces may contain "procedure signatures" and
"task signatures" (§6.2, line 1119), but the grammar section (§14.5)
only shows `proc_decl` and `task_decl`, not task signatures.
**Task signatures present in grammar but missing from grammar section
of manual.**

### 1k. `lvalue` as separate grammar production

The grammar has `lvalue` as a distinct production (lines 478-482)
used in CHP statements. The manual's grammar uses `<lvalue>` in
§14.11 but doesn't include it in postfix/expression forms. The
grammar's `chp_atomic` starts with `lvalue chp_lval_suffix` (line
302), while the manual's grammar has `<assign_stmt>`, `<send_stmt>`,
`<recv_stmt>` as separate productions. The manual's grammar
structure differs from the actual parser, though both describe the
same language. **Structural divergence — not wrong but confusing.**

### 1l. `proc_call` as CHP statement

Grammar line 303: `proc_call  lvalue '(' expr_list ')'`.
Procedure/task calls as standalone CHP statements are not explicitly
shown in the manual's CHP grammar (§14.9). The manual describes
procedures and tasks with bodies but doesn't show standalone call
syntax. **Undocumented in CHP grammar section.**

### 1m. `var_block_item init_assign` — assignment in var block

Grammar line 356: `init_assign  ident_list T_ASSIGN expr ';'`.
In a `var ... begin ... end` block, you can have assignment
statements in the declaration section (before begin):
`x := expr;`. This is not documented. **Undocumented.**

## 2. Manual Features Not in Grammar

### 2a. Port mapping in partial reveal

Manual (§7.3.2, line 1243): `reveal T <: X.T (R => ReadPort);`.
Manual grammar (§14.6): `<port_map> ::= '(' ident '=>' ident ... ')'`.

Grammar: `reveal_partial T_REVEAL T_IDENT T_SUBTYPE qualified_name ';'`
— no port map. **Manual documents port mapping; grammar does not
accept it.** Tests with `=>` have expected-error files.

### 2b. `b2i()` / `i2b()` built-in functions

Manual §11.9 documents `b2i(flag)` and `i2b(n)` for bool/int
conversion. These are not in the grammar as built-in functions.
They would be parsed as regular function calls `ident '(' expr ')'`.
If they're not defined in the standard library, they won't be
available. **Need to verify they're registered as intrinsics.**

### 2c. `min`, `max`, `abs` as built-in functions

Manual §11.10 lists these as inherited from FCSP. Like `b2i`/`i2b`,
they parse as regular calls but need to be registered as intrinsics.
**Grammar-wise fine; availability depends on runtime.**

### 2d. `<; i : N : body>` sequential reduce

Manual §10.8 shows `<; i : N : body>` as a sequential reduce form.
The grammar does not have this form — only `<+ * & | ^>` reduce
operators. The sequential form `<i : N : body>` (without operator)
IS in the grammar as `chp_elab_loop`. The manual says they're
equivalent, but the explicit `<;` form is not in the grammar.
**Minor: undocumented absence of explicit `<;>` form.**

### 2e. Instantiation form `interface X = G(a, b) end X.`

Manual §8.3 shows `interface WordFIFO = FIFO(WordData, 4) end WordFIFO.`
Grammar line 16 shows `T_INTERFACE T_IDENT '=' qualified_name '(' actual_list ')' T_END T_IDENT '.'`
but `qualified_name` in the grammar (line 30-31) is just `T_IDENT`
or `T_IDENT '.' T_IDENT`. It doesn't recurse for instantiation.

The manual grammar (§14.3) says `<interface_inst> ::= 'interface'
<ident> '=' <ident> '(' <actual_list> ')' 'end' <ident> '.'` —
matches the parser. **Consistent.**

## 3. Code Examples That May Not Parse

### 3a. §7.3.2 partial reveal with port mapping (line 1243)

```
reveal T <: X.T (R => ReadPort);
```

**Does not parse.** The `=>` port mapping is not in the grammar.
The manual documents this as a feature, but the grammar doesn't
support it. This is flagged in tests as expected-error.

### 3b. §7.4 exports with instantiated interface (line 1288)

```
module MipsCore exports MipsDecode(W), MipsExecute(W);
```

Verified: this **does not parse**. The grammar's `export_list`
uses `qualified_name`, which is only `T_IDENT` or
`T_IDENT '.' T_IDENT` — no instantiation form. Export entries
can only be plain names, not `Intf(args)`.

**Manual example is wrong.** Use `MipsDecode` (plain name).

Let me verify:

Actually, looking at the grammar again, the `export_list` production
(lines 33-35) uses `qualified_name`, which is:
```
qualified_name:
  plain       T_IDENT
  qualified   T_IDENT '.' T_IDENT
```

So `MipsDecode(W)` is NOT valid in the export list because
`qualified_name` doesn't include the instantiated form.
**Example does not parse.**

### 3c. §7.7 example with `var ... begin ... end` in chp (line 2779)

```
op := unpack(instr, rtype_fields).op;
```

**Does not parse.** Field access on expression result
(`unpack(...).op`) is not supported — `.op` requires an
`lvalue`, not an expression result. Known parser gap.

### 3d. §10.8 `<; i : N : body>` (line 2297)

```
<; i : N : body>
```

**Does not parse.** The sequential reduce form with explicit `;`
is not in the grammar. Use `<i : N : body>` instead.

### 3e. §12.1 channel declaration (line 2929)

```
var mid := new(channel);
```

The `new_instance` subcells production requires `T_NEW qualified_name`,
so `new(channel)` would need `channel` to be a `qualified_name`
(an identifier). But `channel` is a reserved word (`T_CHANNEL`),
not `T_IDENT`. **May or may not parse depending on lexer treatment
of `channel` in this context.**

### 3f. §12.2 instance without `.T()` (line 2930)

```
var s0 : Stage(8).T(L, mid);
```

This uses `qualified_name '(' actual_list ')' '.' T_IDENT '('
port_binding_list ')'` which matches `inst_qual_type` or the
instance production. Should parse via the grammar's
`instance_simple` with `new_inst_tail:qualified`. **Likely parses.**

## 4. Manual-Grammar Alignment Issues

### 4a. `channel` as type expression — manual vs grammar

Manual §14.7 has `'channel'` as a type expression (bare, no
parens). Grammar line 220 has `T_CHANNEL '(' type_expr ')'` —
always with parens. **Discrepancy.** The manual grammar says
`channel` alone is valid; the parser requires `channel(T)`.

### 4b. Parameters separated by commas vs semicolons

Manual §14.3 shows parameter lists separated by commas.
Grammar lines 186-189 accept BOTH comma and semicolons:
```
param_list:
  comma_cons   param_list ',' param
  semi_cons    param_list ';' param
```

The manual examples use semicolons (line 1089: `W : nat; Depth : nat`).
The grammar section uses commas. **Minor inconsistency in manual
between prose examples and grammar section.**

### 4c. `override` reserved word

Line 441 of manual and line 3104 list `override` as a reserved word.
But it has no production in the grammar and was removed from the
language (type-bound methods with override are gone). **Stale
reserved word.** Should be removed or kept for future use.

## 5. Missing Documentation

### 5a. Variable initialization in CHP uses `=` not `:=`

Grammar line 316: `var_decl_init  T_VAR ident_list ':' type_expr '=' expr`.
Manual §10.1 shows `var count : nat[0..99] = 0;` with `=` for
initialization. The grammar uses `'='` for var init in CHP context,
but `T_ASSIGN` (`:=`) for var init at module level (line 56).
**Inconsistency between CHP and module level var init operators.
This is correct behavior but not documented.**

### 5b. `func_body` return-value assignment uses `=`

Grammar line 93: `func_body: assign  T_IDENT '=' expr`.
Inside a function body `= ( ... )`, the return value is set with
`name = expr` (bare `=`, not `:=`). This is documented in the
manual (§9.1.4: "min := a" example uses `:=`) — but the grammar
uses `=`, not `:=`, for the TOP-LEVEL return. The CHP body
alternative uses `:=`. **Potential confusion.** The `= (...)` form
uses `func_body` which allows EITHER `name = expr` (bare assign
return) or CHP body (where `:=` is used).

### 5c. `T_FATARROW` (`=>`) for named port bindings

Grammar line 183: `named  T_IDENT T_FATARROW expr`. Port bindings
in subcells use `=>` for named bindings: `L => c1, R => c2`. The
manual mentions this (§12.2) but the grammar section doesn't list
`=>` in the operators table.

## 6. Summary

| Category | Count | Severity |
|----------|-------|----------|
| Grammar features undocumented in manual | 13 | Medium |
| Manual features not in grammar | 5 | Low-Medium |
| Code examples that don't parse | 4 | High |
| Manual-grammar alignment issues | 3 | Low |
| Missing documentation | 3 | Low |

### Critical items (code examples that don't parse):

1. `reveal T <: X.T (R => ReadPort)` — port mapping not in grammar
2. `module MipsCore exports MipsDecode(W)` — parameterized exports
   not in grammar's `qualified_name`
3. `unpack(instr, rtype_fields).op` — field access on expression
4. `<; i : N : body>` — explicit sequential reduce not in grammar

### Most impactful undocumented features:

1. Modules without `begin...end` (accepted silently)
2. Generic modules with parameter lists (contradicts manual)
3. Module instantiation (`module M = G(args);`)
4. Instance declarations without `new` keyword
5. Module extends (contradicts manual but grammar accepts)
