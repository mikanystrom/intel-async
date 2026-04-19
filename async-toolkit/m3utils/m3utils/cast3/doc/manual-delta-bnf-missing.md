# Manual Delta: BNF Missing Productions

Date: April 19, 2026.
For: doc agent.

---

The BNF chapter (Grammar) is missing productions that exist
in the actual grammar (cast3.y).  Add them.

## Missing production groups

```
<process_block_list> ::= { <process_block> }

<process_block> ::= 'chp' '{' <chp_body> '}'
                  | 'subcells' '{' <subcells_stmt_list> '}'
                  | 'prs' '{' <prs_items> '}'
                  | 'env' '{' <named_env_list> '}'

<subcells_stmt_list> ::= { <subcells_stmt> }

<subcells_stmt> ::= 'var' <ident> ':' <type_expr> ';'
                  | 'var' <ident> ':' <qualified_name>
                    '(' <port_binding_list> ')' [ <new_inst_tail> ] ';'
                  | 'var' <ident> ':' 'new' <qualified_name>
                    '(' <port_binding_list> ')' [ <new_inst_tail> ] ';'
                  | '<' <ident> ':' <range> ':' { <subcells_stmt> } '>'
                  | '[' <expr> '->' { <subcells_stmt> } ']'

<new_inst_tail> ::= '.' <ident> '(' <port_binding_list> ')'

<port_binding_list> ::= <port_binding> { ',' <port_binding> }

<port_binding> ::= <expr>
                 | <ident> '=>' <expr>

<prs_items> ::= { <prs_token> }

<named_env_list> ::= { <named_env> }

<named_env> ::= <ident> '{' <process_block_list> '}'
```

## Missing statement forms

```
<compound_assign> ::= <lvalue> '+=' <expr>
                    | <lvalue> '-=' <expr>
                    | <lvalue> '*=' <expr>
                    | <lvalue> '/=' <expr>
                    | <lvalue> '%=' <expr>
                    | <lvalue> '&=' <expr>
                    | <lvalue> '|=' <expr>
                    | <lvalue> '^=' <expr>
                    | <lvalue> '<<=' <expr>
                    | <lvalue> '>>=' <expr>

<postfix_stmt> ::= <lvalue> '++'
                 | <lvalue> '--'
```

## Missing built-in function productions

```
<primary_expr> ::= ...
                 | 'min' '(' <expr> ',' <expr> ')'
                 | 'max' '(' <expr> ',' <expr> ')'
                 | 'abs' '(' <expr> ')'
                 | 'b2i' '(' <expr> ')'
                 | 'i2b' '(' <expr> ')'
```

## Missing external binding syntax

```
<ext_proc_bind> ::= 'external' 'procedure' <ident>
  '(' <formal_list> ')' [ ':' <type_expr> ]
  '=' <ident> <string_lit> ';'

<ext_task_bind> ::= 'external' 'task' <ident>
  '(' <formal_list> ')' [ ':' <type_expr> ]
  '=' <ident> <string_lit> ';'

<reveal_ext_proc> ::= 'reveal' <ident> '='
  'external' 'process' '=' <ident> <string_lit> ';'
```

The `<ident>` after `=` is the language tag (m3, scheme,
c, python).  The `<string_lit>` is the foreign name.

## Undefined non-terminals to define

```
<var_block_items> ::= { <var_block_item> }

<var_block_item> ::= <ident_list> ':' <type_expr> ';'
                   | <ident_list> ':' <type_expr> ':=' <expr> ';'
                   | 'var' <ident_list> ':' <type_expr> ';'
                   | 'var' <ident_list> ':' <type_expr> ':=' <expr> ';'

<field_list> ::= <field_decl> { ';' <field_decl> } [ ';' ]

<field_decl> ::= <ident_list> ':' <type_expr>
               | <ident_list> ':' <type_expr> ':=' <expr>

<enum_list> ::= <ident> { ',' <ident> }

<encoding> ::= 'onehot' | 'ord' | 'gray'
             | '{' <enum_binding_list> '}'

<enum_binding_list> ::= <enum_binding> { ',' <enum_binding> }

<enum_binding> ::= <ident> '=' <integer>

<expr_list> ::= [ <expr> { ',' <expr> } ]

<range> ::= <expr> '..' <expr>
          | <expr>

<pragma_arg_list> ::= <expr> { ',' <expr> }
```

## Also fix

- Index entries using bare `|` character: replace with
  `\textbar` in index sort keys to avoid makeindex errors.
  Affected entries: `<|` (or reduce), `|` (bitwise or),
  `||` (short-circuit or).
