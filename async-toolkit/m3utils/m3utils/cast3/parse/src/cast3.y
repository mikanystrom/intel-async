%right T_EXP

%start file

file:
  x                        top_list

top_list:
  empty
  cons                     top_list top_level

top_level:
  interface                T_INTERFACE T_IDENT ';' decl_list T_END T_IDENT '.'
  module                   T_MODULE T_IDENT ';' decl_list T_BEGIN T_END T_IDENT '.'
  generic_intf             T_GENERIC T_INTERFACE T_IDENT '(' param_list ')' ';' decl_list T_END T_IDENT '.'
  generic_mod              T_GENERIC T_MODULE T_IDENT '(' param_list ')' ';' decl_list T_BEGIN T_END T_IDENT '.'
  intf_inst                T_INTERFACE T_IDENT '=' T_IDENT '(' actual_list ')' T_END T_IDENT '.'

decl_list:
  empty
  cons                     decl_list decl

decl:
  import                   T_IMPORT import_ident_list ';'
  type_def                 T_TYPE T_IDENT '=' type_expr ';'
  type_opaque              T_TYPE T_IDENT '<' ':' type_expr ';'
  const                    T_CONST T_IDENT '=' expr ';'
  reveal_proc              T_REVEAL T_IDENT '=' T_PROCESS process_block_list T_END ';'

process_block_list:
  empty
  cons                     process_block_list process_block

process_block:
  chp                      T_CHP '{' chp_body '}'
  subcells                 T_SUBCELLS '{' subcells_stmt_list '}'

subcells_stmt_list:
  empty
  cons                     subcells_stmt_list subcells_stmt

subcells_stmt:
  chan_decl                 T_VAR T_IDENT ':' T_CHANNEL '(' type_expr ')' ';'
  instance                 T_VAR T_IDENT ':' type_expr '(' actual_list ')' '(' port_binding_list ')' ';'

port_binding_list:
  single                   port_binding
  cons                     port_binding_list ',' port_binding

port_binding:
  x                        expr

import_ident_list:
  simple                   T_IDENT
  multi                    import_ident_list ',' T_IDENT

param_list:
  single                   param
  cons                     param_list ',' param

param:
  nat                      T_IDENT ':' T_NAT
  int                      T_IDENT ':' T_INT
  bool                     T_IDENT ':' T_BOOL

actual_list:
  single                   actual
  cons                     actual_list ',' actual

actual:
  x                        expr

type_expr:
  nat_sugar                T_NAT '[' expr ']'
  nat_range                T_NAT '[' expr T_DOTDOT expr ']'
  bits                     T_BITS '[' expr ']'
  bool                     T_BOOL
  process                  T_PROCESS '(' port_list ')'
  record                   T_RECORD '(' field_list ')'
  channel                  T_CHANNEL '(' type_expr ')'
  named                    T_IDENT
  qualified                T_IDENT '.' T_IDENT

port_list:
  empty
  single                   port_decl
  cons                     port_list ';' port_decl

port_decl:
  x                        ident_list ':' direction type_expr

ident_list:
  single                   T_IDENT
  cons                     ident_list ',' T_IDENT

direction:
  input                    '-'
  output                   '+'
  inout                    '+' '-'
  none

field_list:
  single                   field_decl
  cons                     field_list ';' field_decl
  trail                    field_list ';'

field_decl:
  x                        ident_list ':' type_expr

chp_body:
  empty
  yes                      chp_stmt_seq

chp_stmt_seq:
  single                   chp_atomic
  seq                      chp_stmt_seq ';' chp_atomic

chp_atomic:
  lval_action              lvalue chp_lval_suffix
  skip                     T_SKIP
  print                    T_PRINT '(' expr ')'
  sel                      '[' guard_list ']'
  loop                     '*' '[' chp_body ']'
  var_decl                 T_VAR T_IDENT ':' type_expr
  var_decl_init            T_VAR T_IDENT ':' type_expr '=' expr

chp_lval_suffix:
  assign                   T_ASSIGN expr
  send                     '!' expr
  recv                     '?' lvalue

guard_list:
  single                   guard
  cons                     guard_list ':' guard

guard:
  x                        expr T_ARROW chp_stmt_seq

expr:
  x                        or_expr

or_expr:
  single                   xor_expr
  or                       or_expr '|' xor_expr

xor_expr:
  single                   and_expr
  xor                      xor_expr '^' and_expr

and_expr:
  single                   rel_expr
  and                      and_expr '&' rel_expr

rel_expr:
  single                   shift_expr
  eq                       rel_expr '=' shift_expr
  ne                       rel_expr '#' shift_expr
  lt                       rel_expr '<' shift_expr
  gt                       rel_expr '>' shift_expr
  le                       rel_expr T_LEQ shift_expr
  ge                       rel_expr T_GEQ shift_expr

shift_expr:
  single                   add_expr
  lshift                   shift_expr T_LSHIFT add_expr
  rshift                   shift_expr T_RSHIFT add_expr

add_expr:
  single                   mul_expr
  add                      add_expr '+' mul_expr
  sub                      add_expr '-' mul_expr

mul_expr:
  single                   unary_expr
  mul                      mul_expr '*' unary_expr
  div                      mul_expr T_DIV unary_expr
  mod                      mul_expr T_MOD unary_expr

unary_expr:
  single                   exp_expr
  neg                      '-' unary_expr
  not                      '~' unary_expr

exp_expr:
  single                   postfix_expr
  exp                      postfix_expr T_EXP exp_expr

postfix_expr:
  single                   primary_expr
  lvalue                   lvalue

primary_expr:
  integer                  T_INTEGER
  hex                      T_HEX_LIT
  true                     T_TRUE
  false                    T_FALSE
  string_lit               T_STRING_LIT
  qualified                T_IDENT '.' T_IDENT
  call                     T_IDENT '(' expr_list ')'
  qual_call                T_IDENT '.' T_IDENT '(' expr_list ')'
  probe                    '#' expr
  paren                    '(' expr ')'

expr_list:
  empty
  single                   expr
  cons                     expr_list ',' expr

lvalue:
  ident                    T_IDENT
  dcolon                   lvalue T_DCOLON T_IDENT
  array                    lvalue '[' expr ']'
  bitrange                 lvalue '{' expr ':' expr '}'
