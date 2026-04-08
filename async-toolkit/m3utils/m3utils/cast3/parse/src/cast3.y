%right T_EXP
%left postfix_prec

%start file

file:
  x                        top_list

top_list:
  empty
  cons                     top_list top_level

top_level:
  interface                interface_decl
  module                   module_decl
  generic_intf             generic_interface_decl
  generic_mod              generic_module_decl
  intf_inst                interface_inst
  mod_extends              module_extends

(* ---- Interfaces ---- *)

interface_decl:
  x                        T_INTERFACE T_IDENT ';' import_list intf_decl_list T_END T_IDENT '.'

import_list:
  empty
  cons                     import_list import_stmt

intf_decl_list:
  empty
  cons                     intf_decl_list intf_decl

intf_decl:
  type                     type_decl
  const                    const_decl
  func                     func_decl
  ext_func                 external_func_decl
  assume                   assume_decl
  guarantee                guarantee_decl
  invariant                invariant_decl
  ghost_var                ghost_var_decl
  reveal                   reveal_stmt

(* ---- Modules ---- *)

module_decl:
  with_exports             T_MODULE T_IDENT T_EXPORTS ident_list ';' import_list module_body_list T_BEGIN T_END T_IDENT '.'
  no_exports               T_MODULE T_IDENT ';' import_list module_body_list T_BEGIN T_END T_IDENT '.'

module_body_list:
  empty
  cons                     module_body_list module_body_item

module_body_item:
  reveal                   reveal_stmt
  const                    const_decl
  type                     type_decl
  func                     func_decl

(* ---- Generics ---- *)

generic_interface_decl:
  x                        T_GENERIC T_INTERFACE T_IDENT '(' param_list ')' ';' import_list intf_decl_list T_END T_IDENT '.'

generic_module_decl:
  with_exports             T_GENERIC T_MODULE T_IDENT '(' param_list ')' T_EXPORTS ident_list ';' import_list module_body_list T_BEGIN T_END T_IDENT '.'
  no_exports               T_GENERIC T_MODULE T_IDENT '(' param_list ')' ';' import_list module_body_list T_BEGIN T_END T_IDENT '.'

interface_inst:
  x                        T_INTERFACE T_IDENT '=' T_IDENT '(' actual_list ')' T_END T_IDENT '.'

param_list:
  single                   param
  cons                     param_list ',' param

param:
  intf                     T_IDENT ':' T_INTERFACE
  nat                      T_IDENT ':' T_NAT
  int                      T_IDENT ':' T_INT
  bool                     T_IDENT ':' T_BOOL
  func                     T_IDENT ':' T_FUNCTION '(' formal_list ')' ':' type_expr

actual_list:
  single                   actual
  cons                     actual_list ',' actual

actual:
  x                        expr

(* ---- Extends / Replace ---- *)

module_extends:
  x                        T_MODULE T_IDENT T_EXTENDS T_IDENT ';' extends_body_list T_END T_IDENT '.'

extends_body_list:
  empty
  cons                     extends_body_list extends_body_item

extends_body_item:
  replace                  replace_stmt
  elab_loop                elab_loop
  elab_if                  elab_if

replace_stmt:
  x                        T_REPLACE T_IDENT ':' type_expr ';'

(* ---- Imports ---- *)

import_stmt:
  import                   T_IMPORT import_ident_list ';'
  from                     T_FROM T_IDENT T_IMPORT T_IDENT ';'
  from_as                  T_FROM T_IDENT T_IMPORT T_IDENT T_AS T_IDENT ';'

import_ident_list:
  simple                   T_IDENT
  as                       T_IDENT T_AS T_IDENT
  multi                    import_ident_list ',' T_IDENT

(* ---- Declarations ---- *)

type_decl:
  def                      T_TYPE T_IDENT '=' type_expr ';'
  opaque                   T_TYPE T_IDENT '<' ':' type_expr ';'

const_decl:
  x                        T_CONST T_IDENT '=' expr ';'

func_decl:
  x                        T_FUNCTION T_IDENT '(' formal_list ')' ':' type_expr '=' '(' chp_body ')' ';'

external_func_decl:
  x                        T_EXTERNAL T_FUNCTION T_IDENT '(' formal_list ')' ':' type_expr ';'

assume_decl:
  x                        T_ASSUME T_IDENT ':' T_STRING_LIT ';'

guarantee_decl:
  x                        T_GUARANTEE T_IDENT ':' T_STRING_LIT ';'

invariant_decl:
  x                        T_INVARIANT T_IDENT ':' T_STRING_LIT ';'

ghost_var_decl:
  x                        T_GHOST T_VAR T_IDENT ':' type_expr ';'

(* ---- Reveal ---- *)

reveal_stmt:
  type_eq                  T_REVEAL T_IDENT '=' type_expr ';'
  type_opaque              T_REVEAL T_IDENT '<' ':' type_expr ';'
  process                  T_REVEAL T_IDENT '=' T_PROCESS process_body T_END ';'

(* ---- Formals ---- *)

formal_list:
  empty
  single                   formal
  cons                     formal_list ';' formal

formal:
  x                        ident_list ':' direction type_expr

direction:
  input                    '-'
  output                   '+'
  inout                    '+' '-'
  none

ident_list:
  single                   T_IDENT
  cons                     ident_list ',' T_IDENT

(* ---- Type Expressions ---- *)

type_expr:
  nat_sugar                T_NAT '[' expr ']'
  nat_range                T_NAT '[' expr T_DOTDOT expr ']'
  int_sugar                T_INT '[' expr ']'
  int_range                T_INT '[' expr T_DOTDOT expr ']'
  bits                     T_BITS '[' expr ']'
  sbits                    T_SBITS '[' expr ']'
  bool                     T_BOOL
  int_unb                  T_INT
  nat_unb                  T_NAT
  process                  T_PROCESS '(' port_list ')'
  record                   T_RECORD '(' field_list ')'
  enum                     '{' enum_list '}'
  set                      T_SET T_OF type_expr
  array                    T_ARRAY '[' expr T_DOTDOT expr ']' T_OF type_expr
  channel                  T_CHANNEL '(' type_expr ')'
  represents               T_REPRESENTS type_expr T_AS encoding
  branded                  T_BRANDED type_expr
  named                    T_IDENT
  qualified                T_IDENT '.' T_IDENT

port_list:
  empty
  single                   port_decl
  cons                     port_list ';' port_decl

port_decl:
  x                        ident_list ':' direction type_expr

field_list:
  single                   field_decl
  cons                     field_list ';' field_decl

field_decl:
  x                        ident_list ':' type_expr

enum_list:
  single                   T_IDENT
  cons                     enum_list ',' T_IDENT

encoding:
  onehot                   T_ONEHOT
  ord                      T_ORD
  gray                     T_GRAY
  explicit                 '{' enum_binding_list '}'

enum_binding_list:
  single                   enum_binding
  cons                     enum_binding_list ',' enum_binding

enum_binding:
  x                        T_IDENT '=' expr

(* ---- Process Body ---- *)

process_body:
  x                        process_block_list

process_block_list:
  empty
  cons                     process_block_list process_block

process_block:
  chp                      chp_block
  subcells                 subcells_block
  prs                      prs_block
  env                      env_block

chp_block:
  x                        T_CHP '{' chp_body '}'

subcells_block:
  x                        T_SUBCELLS '{' subcells_stmt_list '}'

prs_block:
  x                        T_PRS '{' prs_body '}'

env_block:
  x                        T_ENV '{' named_env_list '}'

named_env_list:
  empty
  cons                     named_env_list named_env

named_env:
  x                        T_IDENT '{' process_block_list '}'

prs_body:
  x                        prs_tokens

prs_tokens:
  empty
  cons                     prs_tokens prs_token

prs_token:
  ident                    T_IDENT
  integer                  T_INTEGER
  hex                      T_HEX_LIT
  string                   T_STRING_LIT
  arrow                    T_ARROW
  assign                   T_ASSIGN
  plus                     '+'
  minus                    '-'
  tilde                    '~'
  amp                      '&'
  pipe                     '|'
  caret                    '^'
  lparen                   '('
  rparen                   ')'
  lbracket                 '['
  rbracket                 ']'
  semi                     ';'
  colon                    ':'
  comma                    ','
  lt                       '<'
  gt                       '>'
  eq                       '='
  hash                     '#'
  star                     '*'
  bang                     '!'
  quest                    '?'
  dot                      '.'
  dot_ident                T_DOT_IDENT

(* ---- Subcells Statements ---- *)

subcells_stmt_list:
  empty
  cons                     subcells_stmt_list subcells_stmt

subcells_stmt:
  chan_decl                 T_VAR T_IDENT ':' T_CHANNEL '(' type_expr ')' ';'
  instance                 T_VAR T_IDENT ':' type_expr '(' actual_list ')' '(' port_binding_list ')' ';'
  array_inst               T_VAR T_IDENT '[' expr ']' ':' type_expr '(' actual_list ')' '(' port_binding_list ')' ';'
  elab_loop                elab_loop
  elab_if                  elab_if
  alias                    T_IDENT '=' T_IDENT ';'

port_binding_list:
  single                   port_binding
  cons                     port_binding_list ',' port_binding

port_binding:
  expr                     expr
  set                      '{' expr_list '}'

elab_loop:
  x                        '<' T_IDENT ':' range ':' elab_loop_body '>'

elab_loop_body:
  single                   elab_loop_item
  cons                     elab_loop_body elab_loop_item

elab_loop_item:
  subcell                  subcells_stmt
  replace                  replace_stmt
  chp                      chp_atomic

elab_if:
  x                        '[' expr T_ARROW elab_if_body ']'

elab_if_body:
  single                   elab_if_item
  cons                     elab_if_body elab_if_item

elab_if_item:
  subcell                  subcells_stmt
  replace                  replace_stmt
  chp                      chp_atomic

(* ---- CHP Statements ---- *)

chp_body:
  empty
  yes                      chp_stmt_seq

chp_stmt_seq:
  single                   chp_par_group
  cons                     chp_stmt_seq ';' chp_par_group

chp_par_group:
  single                   chp_atomic
  cons                     chp_par_group ',' chp_atomic

chp_atomic:
  var_decl                 T_VAR ident_list ':' type_expr
  var_decl_init            T_VAR ident_list ':' type_expr '=' expr
  ghost_var_decl           T_GHOST T_VAR ident_list ':' type_expr
  ghost_var_decl_init      T_GHOST T_VAR ident_list ':' type_expr '=' expr
  lval_action              lvalue chp_lval_suffix
  ghost_assign             T_GHOST lvalue T_ASSIGN expr
  skip                     T_SKIP
  assert                   T_ASSERT expr
  print                    T_PRINT '(' expr ')'
  sel                      '[' guard_list ']'
  loop                     '*' '[' chp_body ']'
  paren                    '(' chp_stmt_seq ')'
  elab_loop                chp_elab_loop
  elab_par_loop            chp_elab_par_loop

chp_lval_suffix:
  assign                   T_ASSIGN expr
  send                     '!' expr
  recv                     '?' lvalue

guard_list:
  single                   guard
  cons                     guard_list ':' guard

guard:
  x                        expr T_ARROW chp_stmt_seq

chp_elab_loop:
  x                        '<' T_IDENT ':' range ':' chp_body '>'

chp_elab_par_loop:
  x                        '<' ',' T_IDENT ':' range ':' chp_body '>'

(* ---- Expressions ---- *)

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
  pos                      '+' unary_expr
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
  bitsize                  T_BITSIZE '(' type_expr ')'
  bytesize                 T_BYTESIZE '(' type_expr ')'
  first                    T_FIRST '(' type_expr ')'
  last                     T_LAST '(' type_expr ')'
  succ                     T_SUCC '(' expr ')'
  pred                     T_PRED '(' expr ')'
  ord                      T_ORD '(' expr ')'
  val                      T_VAL '(' expr ',' type_expr ')'
  rep                      T_REP '(' expr ',' type_expr ')'
  abstract                 T_ABSTRACT '(' expr ')'
  decode                   T_DECODE '(' expr ',' type_expr ')'
  anon_array               '{' expr_list '}'
  paren                    '(' expr ')'
  reduce_add               '<' '+' T_IDENT ':' range ':' expr '>'
  reduce_mul               '<' '*' T_IDENT ':' range ':' expr '>'
  reduce_and               '<' '&' T_IDENT ':' range ':' expr '>'
  reduce_or                '<' '|' T_IDENT ':' range ':' expr '>'
  reduce_xor               '<' '^' T_IDENT ':' range ':' expr '>'

expr_list:
  empty
  single                   expr
  cons                     expr_list ',' expr

(* ---- Lvalue ---- *)

lvalue:
  ident                    T_IDENT
  dcolon                   lvalue T_DCOLON T_IDENT
  array                    lvalue '[' expr ']'
  bitrange                 lvalue '{' expr ':' expr '}'

(* ---- Range ---- *)

range:
  range                    expr T_DOTDOT expr
  sugar                    expr
