# Manual Delta: BNF Missing Productions (revised)

Date: April 19, 2026.
For: doc agent.
Revised per bnf-contradictions.md — all forms match prose.

---

## Process blocks

```
<process_block_list> ::= { <process_block> }

<process_block> ::= 'chp' '{' <chp_body> '}'
                  | 'subcells' '{' <subcells_stmt_list> '}'
                  | 'prs' '{' <prs_items> '}'
                  | 'env' '{' <named_env_list> '}'
```

## Subcells

Channels are untyped handles.  Instances require `new`.

```
<subcells_stmt_list> ::= { <subcells_stmt> }

<subcells_stmt> ::= 'var' <ident> ':=' 'new' '(' 'channel' ')'
                    [ 'slack' <expr> ] ';'
                  | 'var' <ident> ':=' 'new' <qualified_name>
                    '(' <port_binding_list> ')' ';'
                  | '<' <ident> ':' <range> ':' { <subcells_stmt> } '>'
                  | '[' <expr> '->' { <subcells_stmt> } ']'

<port_binding_list> ::= <port_binding> { ',' <port_binding> }

<port_binding> ::= <expr>
                 | <ident> '=>' <expr>
```

## PRS and env

```
<prs_items> ::= { <prs_token> }

<named_env_list> ::= { <named_env> }

<named_env> ::= <ident> '{' <process_block_list> '}'
```

## Compound assignments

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

<postfix_sugar> ::= <lvalue> '++'
                  | <lvalue> '--'
```

## Built-in functions

```
<primary_expr> ::= ...
                 | 'min' '(' <expr> ',' <expr> ')'
                 | 'max' '(' <expr> ',' <expr> ')'
                 | 'abs' '(' <expr> ')'
                 | 'b2i' '(' <expr> ')'
                 | 'i2b' '(' <expr> ')'
```

## External bindings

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

## Block declarations (replaces var_block_items)

Per manual Ch. 12 (Blocks): any mix of var, procedure,
type, const.

```
<block_decls> ::= { <block_decl> }

<block_decl> ::= <var_decl>
               | <proc_decl>
               | <task_decl>
               | <type_decl>
               | <const_decl>
```

## Other undefined non-terminals

```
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
