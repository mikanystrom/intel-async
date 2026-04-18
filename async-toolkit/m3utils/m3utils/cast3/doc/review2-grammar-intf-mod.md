# Review 2: Grammar Consistency — Interfaces, Modules, Structural

Reviewer: Agent D
Date: April 17, 2026
Source documents:
- CHP-3 manual: `cast3/doc/cast3-manual.tex` (April 17, 2026 draft)
- Parser grammar: `cast3/parse/src/cast3.y`
- Triage: `cast3/doc/review-triage-findings.md`

This review compares every structural production in the parser grammar
against the CHP-3 manual (prose chapters, manual grammar, triage
decisions).

---

## Part A: Top-Level Declarations

### A-1: Interface declaration — parser more flexible than manual

**Manual grammar** (§18.1, line 2574):
```
<interface_decl> ::= 'interface' <ident> [ '(' <param_list> ')' ] ';'
  { <import_stmt> }
  { <intf_decl> }
  'end' <ident> '.'
```

**Parser grammar** (line 13):
```
interface    T_INTERFACE T_IDENT ';' decl_list T_END T_IDENT '.'
```
And (line 21):
```
implicit_generic_intf    T_INTERFACE T_IDENT '(' param_list ')' ';'
                         decl_list T_END T_IDENT '.'
```

**Comparison**: Both are consistent in structure.  The parser uses
two productions (with and without params); the manual uses one with
optional params.  Both use `decl_list` for the body.

**Gap**: The parser's `decl_list` is a single flat list that accepts
all declaration types: imports, types, consts, reveals, procedures,
tasks, externals, ghost vars, contracts, and abstractions.  The
manual says imports come first (`{ <import_stmt> }` then
`{ <intf_decl> }`), implying ordering.  But since the parser's
`decl_list` allows any interleaving, imports and declarations can
be mixed freely.

**Proposed fix**: Either (a) the manual should state that imports and
declarations may be freely interleaved (matching the parser), or
(b) the manual's ordered presentation should be noted as stylistic
convention, not a grammar requirement.

---

### A-2: Module declaration — parser has parameters, manual doesn't

**Manual grammar** (§18.2, line 2583):
```
<module_decl> ::= 'module' <ident>
  [ 'exports' <exports_list> ] ';'
  { <import_stmt> }
  { <module_body_item> }
  'begin'
  'end' <ident> '.'
```
No parameter list on modules.

**Parser grammar** (lines 14–24):
```
module                T_MODULE T_IDENT ';' decl_list T_BEGIN T_END T_IDENT '.'
module_no_begin       T_MODULE T_IDENT ';' decl_list T_END T_IDENT '.'
module_exp            T_MODULE T_IDENT T_EXPORTS ident_list ';' decl_list
                      T_BEGIN T_END T_IDENT '.'
implicit_generic_mod  T_MODULE T_IDENT '(' param_list ')' ';' decl_list
                      T_BEGIN T_END T_IDENT '.'
implicit_gmod_no_begin T_MODULE T_IDENT '(' param_list ')' ';' decl_list
                      T_END T_IDENT '.'
implicit_gmod_exp     T_MODULE T_IDENT '(' param_list ')' T_EXPORTS ident_list
                      ';' decl_list T_BEGIN T_END T_IDENT '.'
```

**Gap 1**: The parser accepts modules with parameter lists
(`implicit_generic_mod`, `implicit_gmod_exp`).  Triage M15 says
"Modules have no parameter list."  The manual's grammar agrees
(no param_list on modules).  The parser hasn't been updated to
remove module parameters.

**Gap 2**: The parser accepts `module_no_begin` (module without
`begin...end`).  The manual grammar requires `begin...end`.

**Gap 3**: The parser's `module_exp` uses `ident_list` for the
exports clause (comma-separated identifiers without parameters).
The manual grammar uses `<exports_list>` where each item can have
parameters: `<exports_item> ::= <ident> [ '(' <actual_list> ')' ]`.
The parser doesn't support parameterized exports.

**Proposed fix**:
1. Remove `implicit_generic_mod`, `implicit_gmod_no_begin`, and
   `implicit_gmod_exp` from the parser (modules have no params).
2. Either require `begin...end` always, or document that it's
   optional.
3. Change `module_exp` to use a proper exports list that accepts
   parameterized interface names.

---

### A-3: Module extends — parser accepts, manual forbids

**Manual** (§1.4, line 270): "No module extends/replace."
Listed in intentional departures.

**Triage** (L3): "Already decided — remove from manual and
reserved words.  Also remove from parser."

**Parser grammar** (line 20):
```
mod_extends    T_MODULE T_IDENT T_EXTENDS T_IDENT ';' extends_body
               T_END T_IDENT '.'
```
Plus `extends_body`, `extends_item`, `extends_elab_body`,
`extends_elab_item` (lines 26–42).

**Gap**: The parser still accepts `module extends` despite the
manual and triage both saying it should be removed.

**Proposed fix**: Remove the `mod_extends` production and all
associated `extends_*` productions from the parser.

---

### A-4: Interface instantiation — short form in parser only

**Manual grammar** (§18.3, line 2611):
```
<interface_inst> ::= 'interface' <ident>
  '=' <ident> '(' <actual_list> ')'
  'end' <ident> '.'
```

**Parser grammar** (lines 17–18):
```
intf_inst        T_INTERFACE T_IDENT '=' T_IDENT '(' actual_list ')'
                 T_END T_IDENT '.'
intf_inst_short  T_INTERFACE T_IDENT '=' T_IDENT '(' actual_list ')' ';'
```

**Gap**: The parser accepts a short form ending with `;` instead of
`end Name.`.  The manual doesn't document this.

**Proposed fix**: Either document the short form or remove it from
the parser.  The short form `interface Foo = Bar(8);` is convenient
and less verbose than `interface Foo = Bar(8) end Foo.`.

---

### A-5: Module instantiation — in parser, not in manual

**Parser grammar** (line 19):
```
mod_inst    T_MODULE T_IDENT '=' T_IDENT '(' actual_list ')'
            T_END T_IDENT '.'
```

**Manual**: No module instantiation syntax.  Per triage M15, modules
have no parameters and are instantiated implicitly when their
like-named interface is instantiated.

**Gap**: The parser accepts explicit module instantiation, which
contradicts the manual and triage.

**Proposed fix**: Remove `mod_inst` from the parser.

---

### A-6: Abstraction declarations — in parser, not in manual

**Parser grammar** (lines 92–93):
```
abstraction_full      T_ABSTRACTION type_name T_ARROW type_name T_BY
                      T_PROCEDURE ... T_PROCEDURE ... abs_contract_list
                      T_END ';'
abstraction_forward   T_ABSTRACTION type_name T_ARROW type_name T_BY
                      T_PROCEDURE ... T_PROCEDURE ... abs_contract_list
                      T_END ';'
```

**Manual**: No mention of `abstraction` declarations.  The keyword
`abstraction` is not in the reserved words list (line 2547 says
`abstraction` is NOT reserved).  But the parser accepts it.

**Gap**: The parser has a complex abstraction syntax (with
bidirectional refinement procedures and contracts) that is
completely undocumented and apparently deprecated.

**Proposed fix**: Remove `abstraction_full` and `abstraction_forward`
from the parser, along with `abs_contract_list` and `abs_contract`.

---

## Part B: Import Statements

### B-1: Qualified import (simple) — consistent

**Manual grammar** (§18.5, line 2624):
`'import' <import_item> { ',' <import_item> } ';'`

**Parser grammar** (line 57):
`import    T_IMPORT import_ident_list ';'`

Where `import_ident_list` (lines 118–121):
```
simple    T_IDENT
as        T_IDENT T_AS T_IDENT
multi     import_ident_list ',' T_IDENT
```

**Verdict**: Both support multi-module import.  Consistent.

---

### B-2: Import with renaming — parser partially supports

**Manual grammar** (§18.5, line 2627):
`<import_item> ::= <ident> [ 'as' <ident> ]`

**Parser** (`import_ident_list`, lines 118–121):
- `simple: T_IDENT` — plain import
- `as: T_IDENT T_AS T_IDENT` — import with renaming
- `multi: import_ident_list ',' T_IDENT` — multi-import (plain only)

**Gap**: The `multi` production only adds plain identifiers (no
`as` clause).  So `import A, B as C;` would NOT parse —
the renaming only works on the first import or when importing
one name.  To import A and B-as-C, you need two statements.

**Proposed fix**: Change the `multi` production to accept
`import_ident_list ',' import_ident_item` where
`import_ident_item` can have the `as` clause.

---

### B-3: Selective import (FROM) — parser lacks multi-name

**Manual grammar** (§18.5, line 2625):
`'from' <ident> 'import' <import_name> { ',' <import_name> } ';'`
Multi-name: `from I import x, y;`

**Parser grammar** (lines 58–59):
```
from_import      T_FROM T_IDENT T_IMPORT T_IDENT ';'
from_import_as   T_FROM T_IDENT T_IMPORT T_IDENT T_AS T_IDENT ';'
```

**Gap**: The parser only accepts one name per `from` statement.
`from I import x, y;` will NOT parse.  The manual and triage (L7)
say multi-name is supported.

**Proposed fix**: Add a production for multi-name selective import:
```
from_import_multi    T_FROM T_IDENT T_IMPORT import_name_list ';'
```

---

### B-4: Import placement — parser allows anywhere in decl_list

**Manual grammar**: Shows imports before declarations in both
interfaces and modules.

**Parser grammar**: Both interfaces and modules use `decl_list`
(line 52), which freely interleaves imports with all other
declaration types.

**Verdict**: The parser is more permissive than the manual's
presentation.  This is fine — the manual's ordering is stylistic,
and free interleaving is consistent with M3's unordered declarations.

---

## Part C: Generic Parameters

### C-1: Parameter kinds — consistent with addition

**Manual grammar** (§18.3, lines 2606–2609):
```
<param> ::= <ident> ':' 'interface'
         |  <ident> ':' 'nat' [ '[' <expr> '..' <expr> ']' ]
         |  <ident> ':' 'int' [ '[' <expr> '..' <expr> ']' ]
         |  <ident> ':' 'bool'
```

**Parser grammar** (lines 206–211):
```
nat       T_IDENT ':' T_NAT
int       T_IDENT ':' T_INT
bool      T_IDENT ':' T_BOOL
intf      T_IDENT ':' T_INTERFACE
proc      T_IDENT ':' T_PROCEDURE '(' formal_list ')' ':' type_expr
```

**Gap**: The parser accepts a `procedure` parameter kind (line 211):
`T_IDENT ':' T_PROCEDURE '(' formal_list ')' ':' type_expr`.
This allows passing procedure signatures as generic parameters.
The manual does not document this.

The parser also doesn't support bounded nat/int parameters
(`nat[1..64]`) — there are no range-bracket productions on the
`nat`/`int` parameter kinds.

**Proposed fix**: Either (a) document procedure parameters as a
generic parameter kind, or (b) remove from the parser.  Also add
bounded nat/int support to the parser if the manual documents it.

---

### C-2: Parameter list separator — parser accepts both , and ;

**Manual grammar** (§18.3, line 2604):
`<param_list> ::= <param> { ',' <param> }`
Comma-separated.

**Parser grammar** (lines 200–204):
```
empty
single         param
comma_cons     param_list ',' param
semi_cons      param_list ';' param
```

**Gap**: The parser accepts both comma and semicolon separators.
The manual shows only comma.  M3 uses semicolons in parameter
lists.

**Proposed fix**: Document that both separators are accepted, or
choose one and remove the other from the parser.  Currently the
manual is inconsistent: the interface example (line 938) uses
semicolons (`param1 : nat; param2 : interface`), but the grammar
uses commas.

---

## Part D: Procedure and Task Declarations

### D-1: Procedure body forms — parser more flexible

**Manual grammar** (§18.6, lines 2640–2648):
```
<proc_decl> ::= 'procedure' <ident> '(' <formal_list> ')' [ ':' <type_expr> ]
  '=' <proc_body> ';'

<proc_body> ::= 'var' <var_block> 'begin' <chp_body> 'end' <ident>
             |  'begin' <chp_body> 'end' [ <ident> ]
             |  '(' <chp_body> ')'
```

**Parser grammar** (lines 74–83): Eight procedure productions:
```
proc_decl              ... '=' '(' func_body ')' ';'
proc_decl_void         ... '=' '(' func_body ')' ';'
proc_begin             ... '=' T_BEGIN func_body T_END ';'
proc_begin_named       ... '=' T_BEGIN func_body T_END T_IDENT ';'
proc_begin_void        ... '=' T_BEGIN func_body T_END ';'
proc_begin_void_named  ... '=' T_BEGIN func_body T_END T_IDENT ';'
proc_var_begin         ... '=' T_VAR var_block_items T_BEGIN func_body
                       T_END T_IDENT ';'
proc_var_begin_void    ... '=' T_VAR var_block_items T_BEGIN func_body
                       T_END T_IDENT ';'
```

**Verdict**: The parser covers all three body forms from the manual
(paren, begin/end, var/begin/end), split into separate productions
for with/without return type and with/without trailing name.  This
is more detailed but functionally equivalent.

**Gap**: The manual shows `[ ':' <type_expr> ]` making the return
type optional in one production.  The parser uses separate `_void`
productions.  No functional difference.

---

### D-2: Forward declarations — in parser, not in manual

**Parser grammar** (lines 76–77):
```
forward_proc       T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr ';'
forward_proc_void  T_PROCEDURE T_IDENT '(' formal_list ')' ';'
```
And (lines 88–89) for tasks.

**Manual**: No mention of forward declarations.  §11.7 says
"All declarations in a scope are visible throughout that scope
regardless of textual order (M3 rule)" — which eliminates the need
for forward declarations.

**Gap**: The parser accepts procedure/task signatures without bodies
(identical to interface signature syntax).  These parse as forward
declarations.  The manual says forward declarations are unnecessary.

**Proposed fix**: These are harmless in the parser (they parse like
interface signatures in a module context) and could serve as
documentation or type annotations.  Either (a) document them as
optional signature declarations, or (b) leave them undocumented
(they won't cause problems).

---

### D-3: Formal parameter direction — parser allows omission

**Manual** (§1.4, line 273): "Direction markers (-, +, +-) are
required on all parameters and ports.  Omitting the direction is a
parse error."

**Manual grammar** (§18.7, line 2719):
`<direction> ::= '-' | '+' | '+-'`
No epsilon — direction is required.

**Parser grammar** (lines 283–287):
```
formal_direction:
  formal_input     '-'
  formal_output    '+'
  formal_var       '+' '-'
  formal_none
```

**Gap**: The parser has `formal_none` (line 287) — an empty
production allowing omitted direction.  The manual says omission is
a parse error.  The triage (L9) says omission should be an error.

**Proposed fix**: Remove `formal_none` from the parser.

---

### D-4: Formal parameter syntax — two forms in parser

**Manual grammar** (§18.7, line 2717):
`<formal> ::= <direction> <ident_list> ':' <type_expr>`
Direction before identifier.

**Parser grammar** (lines 129–131):
```
formal:
  dir_after_colon      ident_list ':' formal_direction type_expr
  dir_before_ident     formal_direction ident_list ':' type_expr
```

**Gap**: The parser accepts BOTH `ident : -T` (direction after
colon) and `-ident : T` (direction before identifier).  The manual
shows only direction-before-identifier.

**Proposed fix**: Remove `dir_after_colon` from the parser.  Only
the direction-before-identifier form is documented.

---

### D-5: Formal parameter separator — parser accepts both , and ;

**Parser grammar** (lines 123–127):
```
formal_list:
  empty
  single           formal
  semi_cons         formal_list ';' formal
  comma_cons        formal_list ',' formal
```

**Manual grammar** (§18.7, line 2715):
`<formal_list> ::= [ <formal> { ';' <formal> } ]`
Semicolon-separated (following M3).

**Gap**: The parser also accepts commas.  The manual shows only
semicolons.

**Proposed fix**: Remove `comma_cons` from `formal_list`, or
document that both separators are accepted.

---

## Part E: Type Expressions

### E-1: Channel type — parser has parameter, manual doesn't

**Manual grammar** (§18.8, line 2694):
`'channel'`
No parameter.  Per triage 3, channels are untyped handles.

**Parser grammar** (line 236):
`channel    T_CHANNEL '(' type_expr ')'`
Parameterized: `channel(bits[8])`.

**Gap**: The parser requires a type parameter on channel; the manual
says channels are untyped.

**Proposed fix**: Change the parser to accept `channel` without a
type parameter, or accept both forms.

---

### E-2: Option, map, seq types — in parser, not in manual grammar

**Parser grammar** (lines 238–240):
```
option     T_OPTION type_expr
map        T_MAP T_FROM type_expr T_TO type_expr
seq        T_SEQ T_OF type_expr
```

**Manual grammar**: `option`, `map`, `seq` are not in the type
expression grammar.  However, the manual does mention these in
§14.1 (ghost types, lines 2449–2462) as ghost-state types.

**Gap**: The parser accepts these as general type expressions in
any context, but the manual restricts them to ghost state.

**Proposed fix**: Document whether these types are restricted to
ghost variables or available generally.

---

### E-3: Process type with methods — in parser, not in manual

**Parser grammar** (lines 232–233):
```
process_methods     T_PROCESS '(' port_list ')' method_decl_list T_END
subtype_process     T_IDENT '.' T_IDENT T_PROCESS method_decl_list T_END
```
Plus `method_decl_list` and `method_decl` (lines 260–272), including
`override_def`.

**Manual grammar** (§18.8, line 2688):
`'process' '(' <port_list> ')'`
No methods.

**Gap**: The parser accepts method declarations and overrides on
process types, which is part of an OOP-like system not documented
in the manual.  The manual says no object types (§1.4, line 268).

**Proposed fix**: Remove `process_methods`, `subtype_process`,
`method_decl_list`, `method_decl`, and related productions from
the parser.  These belong to the removed object/extends system.

---

### E-4: Strap type — in parser, not in manual

**Parser grammar** (line 246): `strap_type    T_STRAP type_expr`

**Manual**: No mention of `strap` type.  The reserved word `strap`
is not in the manual's reserved words list (lines 2531–2544).  The
lexer defines `T_STRAP` as `"strap"` (cast3.l line 85).

**Gap**: The parser accepts `strap T` as a type constructor.

**Proposed fix**: Either document `strap` types or remove from the
parser.  (The AGENTS.md mentions "strap ports for configuration"
in CHP style rule 9, suggesting it may be a planned feature.)

---

### E-5: Instantiated qualified type — in parser, sparse in manual

**Parser grammar** (line 250):
```
inst_qualified    T_IDENT '(' actual_list ')' '.' T_IDENT
```
e.g., `Buffer(8).T`.

**Manual**: Shows this pattern in examples (e.g., line 1301:
`Buffer(W).T`) but doesn't include it in the type expression
grammar (§18.8).

**Gap**: The parser supports instantiated qualified types, the
manual uses them in prose, but the formal grammar doesn't list them.

**Proposed fix**: Add to the manual grammar:
```
<type_expr> ::= ... | <ident> '(' <actual_list> ')' '.' <ident>
```

---

## Part F: Reveal Statements

### F-1: Reveal forms — mostly consistent

**Manual grammar** (§18.9, lines 2667–2671):
```
<reveal_stmt> ::= 'reveal' <ident> '=' <type_expr> ';'
               |  'reveal' <ident> '<:' <type_expr> [ <port_map> ] ';'
               |  'reveal' <ident> '=' 'process' <process_body> 'end' ';'
```

**Parser grammar** (lines 64–67):
```
reveal_proc          T_REVEAL T_IDENT '=' T_PROCESS process_block_list
                     T_END ';'
reveal_proc_ports    T_REVEAL T_IDENT '=' T_PROCESS '(' port_list ')'
                     '=' process_block_list T_END ';'
reveal_type          T_REVEAL T_IDENT '=' type_expr ';'
reveal_partial       T_REVEAL T_IDENT T_SUBTYPE type_expr ';'
```

**Gap 1**: The parser has `reveal_proc_ports` which adds an explicit
port list to the process reveal.  The manual doesn't show this form.

**Gap 2**: The parser's `reveal_partial` doesn't accept a port map.
The manual grammar shows `[ <port_map> ]` on partial reveals.

**Proposed fix**:
1. Document or remove `reveal_proc_ports`.
2. Add port map support to `reveal_partial` in the parser.

---

### F-2: Reveal inside process blocks — in parser, not in manual

**Parser grammar** (lines 142–143):
```
reveal_proc_method    T_REVEAL T_PROCEDURE T_IDENT '=' T_BEGIN func_body
                      T_END ';'
reveal_task_method    T_REVEAL T_TASK T_IDENT '=' T_BEGIN func_body
                      T_END ';'
```
These appear inside `process_block` — reveals of procedures/tasks
within a process body.

**Manual**: Not documented.  Procedure and task method reveals are
part of the object/extends system.

**Proposed fix**: Remove these if the object system is removed;
otherwise document.

---

## Part G: Subcells Blocks

### G-1: Channel declaration — parser has slack, manual matches

**Parser grammar** (lines 173–175):
```
chan_decl        T_VAR T_IDENT ':' type_expr ';'
chan_array_decl  T_VAR T_IDENT '[' T_IDENT ']' ':' type_expr ';'
chan_decl_slack  T_VAR T_IDENT ':' type_expr T_SLACK expr ';'
```

**Manual** (§4.11, lines 815–826): Shows `var c := new(channel)
slack 2;`.  This is a different syntax (uses `new(channel)` and
`:=`, not `:`).

**Gap**: The parser's channel declaration syntax (`var c : type;`)
differs from the manual's (`var c := new(channel);`).  The parser
doesn't accept `new(channel)` in the `chan_decl` productions, but
it does in `new_instance` (line 179).

**Proposed fix**: Reconcile channel declaration syntax between parser
and manual.  The triage (finding 3) says channels are untyped
handles declared as `var c := new(channel)`.

---

### G-2: Instance declarations — consistent with differences

**Parser grammar** (lines 176–180):
```
instance          T_VAR T_IDENT ':' type_expr '(' actual_list ')'
                  '(' port_binding_list ')' ';'
instance_simple   T_VAR T_IDENT ':' type_expr '(' port_binding_list ')'
                  new_inst_tail ';'
new_instance      T_VAR T_IDENT ':' T_NEW type_expr '(' port_binding_list ')'
                  new_inst_tail ';'
```

**Manual** (§11.6, lines 1542–1551): Shows
`var inst : Module(args).T(ports);` and mentions named port bindings.

**Gap**: The parser has multiple instance forms with different
parameter/port passing styles.  The `new_instance` form uses the
`new` keyword.  The manual doesn't document the `new` form for
instances.

---

## Summary

| # | Item | Status |
|---|------|--------|
| A-1 | Interface decl | Parser allows mixed import/decl ordering |
| A-2 | Module decl | Parser has params (should be removed) |
| A-3 | Module extends | Parser accepts, manual forbids |
| A-4 | Interface inst short form | In parser, not in manual |
| A-5 | Module instantiation | In parser, should be removed |
| A-6 | Abstraction declarations | In parser, should be removed |
| B-1 | Qualified import | Consistent |
| B-2 | Import with renaming | Multi-import can't use `as` |
| B-3 | Selective import multi-name | Parser lacks `from I import x, y` |
| B-4 | Import placement | Parser more permissive (fine) |
| C-1 | Parameter kinds | Parser has undocumented `procedure` kind |
| C-2 | Parameter separator | Parser accepts `,` and `;` |
| D-1 | Procedure body forms | Consistent |
| D-2 | Forward declarations | In parser, not in manual |
| D-3 | Formal direction | Parser allows omission (L9 says error) |
| D-4 | Formal syntax | Parser has two direction placements |
| D-5 | Formal separator | Parser accepts `,` and `;` |
| E-1 | Channel type | Parser parameterized, manual untyped |
| E-2 | Option/map/seq types | In parser, ghost-only in manual |
| E-3 | Process methods | In parser, no objects in manual |
| E-4 | Strap type | In parser, not in manual |
| E-5 | Instantiated qualified type | In parser/prose, not in grammar |
| F-1 | Reveal forms | Partial reveal missing port map |
| F-2 | Reveal in process blocks | Part of removed object system |
| G-1 | Channel decl syntax | Parser and manual differ |
| G-2 | Instance decl forms | Parser has `new`, manual doesn't |

**Parser cleanup needed** (should be removed per triage):
- A-3: `mod_extends` and `extends_*` productions
- A-5: `mod_inst` production
- A-6: `abstraction_*` and `abs_contract_*` productions
- D-3: `formal_none` production
- E-3: `process_methods`, `subtype_process`, `method_decl_*`
- F-2: `reveal_proc_method`, `reveal_task_method`

**Parser updates needed** (to match manual):
- A-2: Remove module parameter lists
- B-2: Allow `as` in multi-import
- B-3: Add multi-name `from` import
- D-4: Remove `dir_after_colon`
- E-1: Change channel to untyped
- F-1: Add port map to partial reveal

**Documentation needed** (parser features not in manual):
- A-4: Interface inst short form (`; ` ending)
- C-1: Procedure parameter kind
- E-4: Strap type constructor
- E-5: Instantiated qualified type in grammar
