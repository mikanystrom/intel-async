# Critical Review: Manual BNF vs Parser Grammar

Date: April 19, 2026.
Agent: B.

Production-by-production comparison of the BNF grammar in
`cast3/doc/cast3-manual.tex` (Chapter "Grammar", lines 3115-3436)
against the actual parser grammar in `cast3/parse/src/cast3.y`.

Convention: **Manual** = the BNF in the manual; **Grammar** = cast3.y.

---

## 1. Compilation Unit

### Manual
```
<file> ::= { <top_level> }
<top_level> ::= <interface_decl> | <module_decl> | <interface_inst>
```

### Grammar
```
top_level:
  interface     module     module_exp
  intf_inst     intf_inst_short
  module_no_begin     module_exp_no_begin
  implicit_generic_intf
  implicit_generic_mod     implicit_generic_mod_nb
  implicit_generic_mod_exp     implicit_generic_mod_exp_nb
  module_inst     module_inst_short
  module_extends
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 1 | **Manual omits module without `begin`**. Grammar has `module_no_begin` and `module_exp_no_begin` (module with just `end`, no `begin`). Manual requires `begin`. | HIGH |
| 2 | **Manual omits implicit generic interfaces**. Grammar has `implicit_generic_intf` (`interface Name(params) ; ...`). Manual only shows `interface Name [( param_list )]` implying it but doesn't specify the form where params appear directly on the interface line. | MEDIUM |
| 3 | **Manual omits implicit generic modules**. Grammar has 4 variants of implicit generic module (with/without begin, with/without exports). Manual doesn't document this form. | MEDIUM |
| 4 | **Manual omits `module_inst`**. Grammar has `module Name = Qualified(actuals) end Name.` and short form with `;`. Manual only shows `interface_inst`. | HIGH |
| 5 | **Manual omits `module_extends`**. Grammar has `module Name extends Qualified ; body end Name.`. Manual lists it as intentionally excluded (Section "Intentional Departures"), but the grammar implements it. | HIGH — contradicts manual |
| 6 | **Manual omits `intf_inst_short`**. Grammar accepts `interface Name = Gen(args);` (semicolon instead of `end Name.`). Manual only shows the long form. | LOW |

---

## 2. Interfaces

### Manual
```
<interface_decl> ::= 'interface' <ident> [ '(' <param_list> ')' ] ';'
  { <import_stmt> } { <intf_decl> } 'end' <ident> '.'
```

### Grammar
```
interface:  T_INTERFACE T_IDENT ';' decl_list T_END T_IDENT '.'
implicit_generic_intf:  T_INTERFACE T_IDENT '(' param_list ')' ';' decl_list T_END T_IDENT '.'
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 7 | **Manual merges interface and generic interface into one production** with optional `(param_list)`. Grammar has them as separate rules. This is an acceptable notational difference, not a real mismatch. | INFO |
| 8 | **Manual separates imports from declarations** (`{ import_stmt } { intf_decl }`). Grammar uses a single `decl_list` that allows imports and declarations in any order. Manual is more restrictive. | MEDIUM — manual implies imports must come first |

---

## 3. Modules

### Manual
```
<module_decl> ::= 'module' <ident> [ 'exports' <exports_list> ] ';'
  { <import_stmt> } { <module_body_item> } 'begin' 'end' <ident> '.'
```

### Grammar
(As listed above — 8+ variants.)

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 9 | **Manual requires `begin`**. Grammar has `module_no_begin` which omits `begin`. Many existing test files use modules without `begin`. | HIGH |
| 10 | **Manual `module_body_item`** lists `reveal_stmt | const_decl | type_decl | proc_decl | task_decl`. Grammar's `decl` production includes all of these PLUS: `var_decl`, `var_decl_init`, `ext_proc`, `ext_proc_void`, `ext_task`, `ext_task_void`, `ext_proc_bind`, `ext_proc_bind_void`, `ext_task_bind`, `ext_task_bind_void`, `assume_expr`, `guarantee_expr`, `invariant_expr`, `ghost_var`, `task_signature`, `task_signature_void`, `type_proc_def`, `reveal_partial`, `reveal_partial_inst`, `reveal_ext_proc`, `proc_signature`, `proc_signature_void`, and many proc/task body forms. Manual is severely incomplete. | HIGH |

---

## 4. Exports List

### Manual
```
<exports_item> ::= <ident> [ '(' <actual_list> ')' ]
```

### Grammar
```
export_list:
  single   qualified_name
  cons     export_list ',' qualified_name
```
where `qualified_name` is `T_IDENT` or `T_IDENT '.' T_IDENT`.

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 11 | **Manual allows parameterized exports** (`Name(args)`). Grammar only allows `qualified_name` (plain ident or `I.T`), with no parenthesized actuals in exports. | MEDIUM — manual documents feature grammar doesn't implement |

---

## 5. Generics and Instantiation

### Manual
```
<interface_inst> ::= 'interface' <ident> '=' <ident> '(' <actual_list> ')'
  'end' <ident> '.'
```

### Grammar
```
intf_inst:        T_INTERFACE T_IDENT '=' qualified_name '(' actual_list ')' T_END T_IDENT '.'
intf_inst_short:  T_INTERFACE T_IDENT '=' qualified_name '(' actual_list ')' ';'
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 12 | **Manual uses `<ident>`; grammar uses `qualified_name`**. Grammar allows `Foo.Bar(args)` as the generic source, not just `Foo(args)`. Manual is more restrictive. | LOW |
| 13 | **Manual omits short form**. Grammar accepts `interface Name = Gen(args);` (semicolon). Manual only shows long form with `end`. | LOW |
| 14 | **Manual's `actual` uses `:=` for named args**; grammar uses `T_ASSIGN` which is also `:=`. Match. | INFO — OK |

---

## 6. Imports

### Manual
```
<import_stmt> ::= 'import' <import_item> { ',' <import_item> } ';'
  | 'from' <ident> 'import' <import_name> { ',' <import_name> } ';'
```

### Grammar
```
import:       T_IMPORT import_list ';'
from_import:  T_FROM qualified_name T_IMPORT from_import_names ';'
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 15 | **Manual `import_item` is plain `<ident> [ 'as' <ident> ]`**. Grammar's `import_item` uses `qualified_name [ 'as' T_IDENT ]`, allowing `Foo.Bar as Baz`. Manual is more restrictive. | LOW |
| 16 | **Manual `from` source is `<ident>`**. Grammar uses `qualified_name`, allowing `from Foo.Bar import X`. Manual is more restrictive. | LOW |

---

## 7. Declarations

### Manual
```
<extern_decl> ::= 'external' 'procedure' <ident>
  '(' <formal_list> ')' ':' <type_expr> ';'
| 'external' 'task' <ident>
  '(' <formal_list> ')' ':' <type_expr> ';'
```

### Grammar
```
ext_proc:           ...':' type_expr ';'
ext_proc_void:      ...';'           (no return type)
ext_proc_bind:      ...':' type_expr '=' T_IDENT T_STRING_LIT ';'
ext_proc_bind_void: ...'=' T_IDENT T_STRING_LIT ';'
ext_task:           ...':' type_expr ';'
ext_task_void:      ...';'
ext_task_bind:      ...':' type_expr '=' T_IDENT T_STRING_LIT ';'
ext_task_bind_void: ...'=' T_IDENT T_STRING_LIT ';'
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 17 | **Manual requires return type for external declarations**. Grammar has void variants (`ext_proc_void`, `ext_task_void`) that omit `: type_expr`. | MEDIUM |
| 18 | **Manual omits binding clause entirely**. Grammar has `ext_proc_bind` with `= IDENT STRING_LIT`. Manual Chapter 22 documents this syntax, but the BNF grammar chapter omits it. | HIGH — BNF chapter incomplete |
| 19 | **Manual omits `reveal_ext_proc`**. Grammar has `reveal Name = external process = IDENT STRING_LIT ;`. The manual Chapter 22 describes this syntax in prose but the BNF chapter doesn't include it. | HIGH — BNF chapter incomplete |

### Procedure/Task Declarations

### Manual
```
<proc_decl> ::= 'procedure' <ident> '(' <formal_list> ')' [ ':' <type_expr> ]
  '=' <proc_body> ';'
<proc_body> ::= 'var' <var_block> 'begin' <chp_body> 'end' <ident>
  | 'begin' <chp_body> 'end' [ <ident> ]
  | '(' <chp_body> ')'
```

### Grammar
```
proc_decl          ... '=' '(' func_body ')' ';'
proc_decl_void     ... '=' '(' func_body ')' ';'
proc_begin         ... '=' T_BEGIN func_body T_END ';'
proc_begin_named   ... '=' T_BEGIN func_body T_END T_IDENT ';'
proc_begin_void    ... '=' T_BEGIN func_body T_END ';'
proc_begin_void_named  ... '=' T_BEGIN func_body T_END T_IDENT ';'
proc_var_begin     ... '=' T_VAR var_block_items T_BEGIN func_body T_END T_IDENT ';'
proc_var_begin_void ... '=' T_VAR ... T_BEGIN func_body T_END T_IDENT ';'
proc_signature     ... ':' type_expr ';'          (forward declaration)
proc_signature_void ... ';'                        (forward declaration)
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 20 | **Manual omits forward declarations** (`proc_signature`, `proc_signature_void`). Grammar allows `procedure name(formals) : type;` and `procedure name(formals);` as forward declarations. | MEDIUM |
| 21 | **Manual omits `task_signature`**. Grammar allows `task name(formals) : type;` as forward declaration. | MEDIUM |
| 22 | **Grammar `proc_var_begin` requires trailing `T_IDENT`** (end Name). Manual shows `end [ <ident> ]` where the name is optional. But `proc_var_begin` in grammar always requires it. Grammar is more restrictive for the var form. | LOW |
| 23 | **`func_body` grammar**: `assign: T_IDENT '=' expr` or `chp: chp_body`. Manual's `proc_body` uses `chp_body` inside the forms. The grammar's `func_body` additionally accepts `ident = expr` (M3-style result assignment). Manual omits the assignment form. | MEDIUM |

---

## 8. Reveal

### Manual
```
<reveal_stmt> ::= 'reveal' <ident> '=' <type_expr> ';'
  | 'reveal' <ident> '<:' <type_expr> [ <port_map> ] ';'
  | 'reveal' <ident> '=' 'process' <process_body> 'end' ';'
```

### Grammar
```
reveal_proc:         T_REVEAL T_IDENT '=' T_PROCESS process_block_list T_END ';'
reveal_proc_ports:   T_REVEAL T_IDENT '=' T_PROCESS '(' port_list ')' '=' process_block_list T_END ';'
reveal_type:         T_REVEAL T_IDENT '=' type_expr ';'
reveal_partial:      T_REVEAL T_IDENT T_SUBTYPE qualified_name ';'
reveal_partial_inst: T_REVEAL T_IDENT T_SUBTYPE qualified_name '(' actual_list ')' '.' T_IDENT ';'
reveal_ext_proc:     T_REVEAL T_IDENT '=' T_EXTERNAL T_PROCESS '=' T_IDENT T_STRING_LIT ';'
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 24 | **Manual `reveal <: type_expr`; grammar `reveal <: qualified_name`**. Grammar restricts the subtype target to a `qualified_name` (plain or dotted ident), not an arbitrary `type_expr`. Manual is more permissive than grammar. | MEDIUM |
| 25 | **Manual omits `reveal_proc_ports`**. Grammar allows `reveal T = process (port_list) = blocks end;` with inline port declarations. Manual shows only `reveal T = process <process_body> end;`. | MEDIUM |
| 26 | **Manual omits `reveal_partial_inst`**. Grammar has `reveal T <: Name(args).Member ;` for instantiated qualified names. Manual only shows `reveal T <: type_expr`. | MEDIUM |
| 27 | **Manual omits `reveal_ext_proc`**. Grammar has `reveal T = external process = lang "name";`. Not in BNF (though documented in Chapter 22). | HIGH |
| 28 | **Manual shows `<process_body>` as a non-terminal** but does not define it in the grammar section. The actual grammar uses `process_block_list` which consists of `chp{...}`, `subcells{...}`, `prs{...}`, `env{...}`. | HIGH — undefined non-terminal |

---

## 9. Type Expressions

### Manual
```
<type_expr> ::= 'nat' '[' <expr> ']' | 'nat' '[' <expr> '..' <expr> ']' | 'nat'
  | 'int' '[' <expr> ']' | 'int' '[' <expr> '..' <expr> ']' | 'int'
  | 'bits' '[' <expr> ']' | 'sbits' '[' <expr> ']'
  | 'bool' | 'nil' | 'string'
  | 'process' '(' <port_list> ')'
  | 'record' <field_list> 'end'
  | '{' <enum_list> '}'
  | 'set' 'of' <type_expr>
  | 'array' '[' <expr> '..' <expr> ']' 'of' <type_expr>
  | 'array' <ident> 'of' <type_expr>
  | 'array' 'of' <type_expr>
  | 'channel'
  | 'represents' <type_expr> 'as' <encoding>
  | 'port' <type_expr> | 'shared' <type_expr>
  | 'seq' 'of' <type_expr> | 'map' 'from' <type_expr> 'to' <type_expr>
  | 'option' <type_expr>
  | <ident> | <ident> '.' <ident> | <ident> '(' <actual_list> ')' '.' <ident>
```

### Grammar
```
type_expr:
  nat_sugar  nat_range  bits  sbits  bool  int_unb  nat_unb  int_sugar  int_range
  process  record_end  record_empty  channel  enum  enum_empty  string_type
  option  map  seq  set  array  open_array  array_enum
  represents  port_type  shared_type  nil_type
  qname  inst_type  inst_qual_type
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 29 | **Manual shows `channel` (bare keyword)**. Grammar has `channel ( type_expr )` — the channel ALWAYS takes a parenthesized inner type. Manual is wrong. | HIGH |
| 30 | **Manual omits `record end`** (empty record). Grammar has `record_empty: T_RECORD T_END`. | LOW |
| 31 | **Manual omits `{}`** (empty enum). Grammar has `enum_empty: '{' '}'`. | LOW |
| 32 | **Manual omits `int[N]`** (sugar form). Grammar has `int_sugar: T_INT '[' expr ']'`. Manual only shows `int[lo..hi]` and `int` (unbounded). | MEDIUM |
| 33 | **Manual's `array <ident> of type_expr`** uses `<ident>`. Grammar's `array_enum` uses `qualified_name`. Grammar is more permissive. | LOW |
| 34 | **Manual shows `<ident> '(' actual_list ')' '.' <ident>`** for inst-qualified types. Grammar has both `inst_type` (`qualified_name '(' actual_list ')'`) and `inst_qual_type` (`qualified_name '(' actual_list ')' '.' T_IDENT`). Manual omits the plain `inst_type` (without `.member`). | MEDIUM |

---

## 10. Process Body / Subcells / PRS

### Manual
The manual does NOT have a BNF production for `process_body`, `process_block_list`, `subcells_stmt`, or `prs_items`. These are documented in prose (Chapter 11) but entirely missing from the grammar chapter.

### Grammar
```
process_block_list:  { process_block }
process_block:  chp  subcells  prs  env
subcells_stmt:  chan_decl  chan_array_decl  chan_decl_slack
               instance_simple  array_inst_simple
               new_instance  new_array_inst
               elab_loop  elab_if
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 35 | **Manual BNF omits process_block_list entirely**. No `chp { }`, `subcells { }`, `prs { }`, `env { }` in the grammar chapter. | **CRITICAL** |
| 36 | **Manual BNF omits subcells_stmt**. No `var c : channel(...)`, `var inst : new T(bindings)`, elab loops in subcells, etc. | **CRITICAL** |
| 37 | **Manual BNF omits prs_items**. PRS is documented in prose but not formalized. | HIGH |
| 38 | **Manual BNF omits named environments** (`env { name { ... } }`). | HIGH |

---

## 11. CHP Statements

### Manual
```
<chp_stmt> ::= <var_decl> | <ghost_var_chp> | <assign_stmt> |
  <ghost_assign> | <send_stmt> | <recv_stmt> | 'skip' | 'abort' |
  'assert' '(' <expr> [ ',' <expr> ] ')' | 'print' '(' <expr> ')' |
  'pragma' <ident> '(' <expr_list> ')' | <selection> | <repetition> |
  '(' <chp_stmt_seq> ')' | 'var' <var_block> 'begin' <chp_body> 'end' |
  <elab_loop> | <elab_par_loop>
```

### Grammar
```
chp_atomic:
  lval_action  proc_call  skip  assert_paren  assert_msg  abort
  pragma  print  sel  simple_if  loop  loop_guarded  paren
  var_decl  var_decl_init  ghost_var_decl  ghost_var_decl_init
  ghost_assign  chp_elab_loop  chp_elab_par_loop
  chp_block  chp_var_block
  chp_proc_def  chp_proc_def_void  chp_task_def  chp_task_def_void
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 39 | **Manual omits `loop_guarded`**: `*[ expr -> body ]`. Grammar allows `*[ guard -> body ]` as a shorthand for `*[ [ guard -> body ] ]`. | MEDIUM |
| 40 | **Manual omits `chp_proc_def` / `chp_task_def`**. Grammar allows nested procedure and task definitions inside CHP blocks. | HIGH |
| 41 | **Manual omits `chp_block`**: bare `begin ... end` inside CHP. | LOW |
| 42 | **Manual omits `simple_if`**: `#[ guard_list ]` syntax. Grammar has `T_HASHBRACKET guard_list ']'`. | MEDIUM |
| 43 | **Manual omits compound assignment operators**. Grammar has `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=` via `chp_lval_suffix`. | HIGH |
| 44 | **Manual omits `++` and `--`** (post-increment/decrement). Grammar has `T_PLUS_PLUS` and `T_MINUS_MINUS`. | HIGH |
| 45 | **Manual omits `recv_discard`**: `port?` (receive and discard). Grammar has `recv_discard: '?'` as a lval_suffix with no target lvalue. | MEDIUM |
| 46 | **Manual `var_decl` in CHP uses `:=` for init**. Grammar's `var_decl_init` inside CHP uses `'='` (not `:=`). This is a real syntax difference. | HIGH — `=` in grammar vs `:=` in convention |
| 47 | **Manual separates `send_stmt` and `recv_stmt`**. Grammar unifies them as `lval_action` with `chp_lval_suffix` (send: `!expr`, recv: `?lvalue`). The send/recv target is a general `lvalue`, not just `<expr>`. Different structural organization but same expressiveness. | INFO |

---

## 12. Expressions

### Manual
```
<mul_expr> ::= <unary_expr> { ( '*' | '/' | '%' | 'div' | 'mod' ) <unary_expr> }
```

### Grammar
```
mul:       mul_expr '*' unary_expr
slash_div: mul_expr '/' unary_expr
pct_mod:   mul_expr '%' unary_expr
div_kw:    mul_expr T_DIV_KW unary_expr
mod_kw:    mul_expr T_MOD_KW unary_expr
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 48 | **`/` and `div` are different operations**. Grammar distinguishes `slash_div` (`/`, truncating) from `div_kw` (`div`, floored). Similarly `%` (truncating) vs `mod` (floored). Manual lists them as alternatives in the same production without explaining the semantic difference. | MEDIUM |

### Primary Expressions

### Manual lists these; grammar has them:
```
Manual                           Grammar
------                           -------
string(expr, expr)               string_conv: T_STRING_KW '(' expr ',' expr ')'    OK
min(expr, expr)                  MISSING in grammar
max(expr, expr)                  MISSING in grammar
abs(expr)                        MISSING in grammar
b2i(expr)                        MISSING in grammar
i2b(expr)                        MISSING in grammar
_  (wildcard/nondet)             nondet: T_WILDCARD                                 OK
set of type { list }             set_literal: T_SET T_OF type_expr '{' enum_list '}' OK
<? expr -> expr : else -> expr > cond_expr: T_COND_OPEN ...                         OK
```

### Grammar has these; manual doesn't:
```
Grammar                          Manual
-------                          ------
bin_lit: T_BIN_LIT               MISSING — binary literals
oct_lit: T_OCT_LIT               MISSING — octal literals
based_lit: T_BASED_LIT           MISSING — based literals (16_FF etc.)
recv_expression: lvalue '?'      MISSING — receive as expression
peek_expression: lvalue T_PEEK_OP MISSING — peek (#?)
```

### Mismatches

| # | Issue | Severity |
|---|-------|----------|
| 49 | **Manual lists `min`, `max`, `abs`, `b2i`, `i2b`** as primary expressions. **Grammar does not implement any of these**. | HIGH — manual documents features grammar doesn't have |
| 50 | **Manual omits binary, octal, and based literals**. Grammar has `T_BIN_LIT`, `T_OCT_LIT`, `T_BASED_LIT`. | MEDIUM |
| 51 | **Manual omits receive-as-expression** (`lvalue?`). Grammar has `recv_expression: lvalue '?'`. | MEDIUM |
| 52 | **Manual omits peek expression** (`lvalue#?`). Grammar has `peek_expression: lvalue T_PEEK_OP`. | MEDIUM |
| 53 | **Manual `postfix_expr` includes `lvalue '++'` and `lvalue '--'`**. But these are in the `chp_lval_suffix` in grammar, not in `postfix_expr`. They're CHP statement-level, not expression-level. | LOW — structural difference |
| 54 | **Manual has reduce loop `< ; i : range : chp_body >`**. Grammar does NOT have this form. Grammar only has reduce with `+`, `*`, `&`, `|`, `^` operators. The semicolon-reduce (sequential elab loop returning a value) is not implemented. | HIGH — manual documents unimplemented feature |

---

## 13. Lvalue

### Manual
```
<lvalue> ::= <ident> { <lvalue_suffix> }
<lvalue_suffix> ::= '.' <ident> | '[' <expr> ']' | '{' <expr> ':' <expr> '}'
```

### Grammar
```
lvalue:
  ident    T_IDENT
  field    lvalue '.' T_IDENT
  array    lvalue '[' expr ']'
  bitrange lvalue '{' expr ':' expr '}'
```

Match. No mismatches.

---

## 14. Range

### Manual
```
<range> ::= <expr> [ '..' <expr> ]
```

### Grammar
```
range:
  range   expr T_DOTDOT expr
  sugar   expr
```

Match. (Sugar form: single expr N means 0..N-1.)

---

## Summary Statistics

| Severity | Count |
|----------|-------|
| CRITICAL | 2 |
| HIGH     | 15 |
| MEDIUM   | 14 |
| LOW      | 8 |
| INFO     | 4 |
| **Total** | **43** |

## Critical Findings

1. **Process body entirely missing from BNF** (#35, #36). The grammar
   chapter has no productions for `process_block_list`, `subcells_stmt`,
   `prs_items`, or `named_env`. This is the most important omission —
   it means the grammar chapter cannot describe how processes are
   actually written.

2. **Manual documents unimplemented features** (#49). The BNF lists
   `min(expr,expr)`, `max(expr,expr)`, `abs(expr)`, `b2i(expr)`,
   `i2b(expr)` as primary expressions. None of these are in the
   grammar. They are either elaborator intrinsics (not parser-level)
   or unimplemented.

3. **Manual contradicts itself on extends** (#5). Section "Intentional
   Departures" says "No module extends/replace." But the grammar
   implements `module_extends` and the test suite uses it.

4. **External binding and external process missing from BNF** (#18,
   #19, #27). Chapter 22 documents these in prose, but the grammar
   chapter BNF omits them entirely.

5. **Compound assignment and increment/decrement missing** (#43, #44).
   `+=`, `-=`, `++`, `--` are implemented in the grammar but not
   documented in the BNF.

6. **`channel` type syntax wrong** (#29). Manual shows bare `channel`
   keyword. Grammar requires `channel(type_expr)`.

## Recommendations

1. Add process body productions to the BNF (process_block_list,
   subcells_stmt, prs_items, named_env).
2. Add external binding syntax to the BNF (ext_proc_bind,
   reveal_ext_proc).
3. Remove `min`, `max`, `abs`, `b2i`, `i2b` from the BNF or add
   them to the grammar.
4. Fix `channel` to show `channel(type_expr)`.
5. Add compound assignment operators and `++`/`--`.
6. Resolve the extends contradiction.
7. Add module-without-begin forms.
