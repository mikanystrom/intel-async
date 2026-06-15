%left T_OR_OR
%left T_AND_AND
%left '|'
%left '^'
%left '&'
%nonassoc '=' '#' T_LEQ T_GEQ T_IN '<' '>'
%left T_LSHIFT T_RSHIFT
%left '+' '-'
%left '*' '/' '%' T_DIV_KW T_MOD_KW
%right T_EXP
%left lvalue_postfix_expr named_type_type_expr
%left '(' '[' '{' '.'

%start file

file:
  x                        top_list

top_list:
  empty
  cons                     top_list top_level

top_level:
  interface                T_INTERFACE T_IDENT opt_params ';' decl_list T_END T_IDENT '.'
  module                   T_MODULE T_IDENT opt_exports ';' decl_list T_BEGIN opt_func_body T_END T_IDENT '.'
  derived_intf             T_INTERFACE T_IDENT '=' type_expr ';' decl_list T_END T_IDENT '.'

opt_params:
  empty
  params                   '(' param_list ')'

opt_exports:
  empty
  exports                  T_EXPORTS export_list

export_list:
  single                   lvalue
  cons                     export_list ',' lvalue

decl_list:
  empty
  cons                     decl_list decl

decl:
  import                   T_IMPORT import_list ';'
  from_import              T_FROM lvalue T_IMPORT from_import_names ';'
  type_def                 T_TYPE T_IDENT '=' type_expr ';'
  type_proc_def            T_TYPE T_IDENT '=' T_PROCESS '(' port_list ')' '=' process_block_list T_END ';'
  type_opaque              T_TYPE T_IDENT T_SUBTYPE type_expr ';'
  const                    T_CONST T_IDENT '=' expr ';'
  const_typed              T_CONST T_IDENT ':' type_expr '=' expr ';'
  var_decl                 T_VAR ident_list ':' type_expr ';'
  var_decl_init            T_VAR ident_list ':' type_expr T_ASSIGN expr ';'
  reveal_proc              T_REVEAL type_expr '=' T_PROCESS process_block_list T_END ';'
  reveal_proc_ports        T_REVEAL type_expr '=' T_PROCESS '(' port_list ')' '=' process_block_list T_END ';'
  reveal_type              T_REVEAL type_expr '=' type_expr ';'
  reveal_partial           T_REVEAL type_expr T_SUBTYPE type_expr ';'
  reveal_ext_proc          T_REVEAL type_expr '=' T_EXTERNAL T_PROCESS '=' T_IDENT T_STRING_LIT ';'
  assume_expr              T_ASSUME T_IDENT ':' expr ';'
  guarantee_expr           T_GUARANTEE T_IDENT ':' expr ';'
  invariant_expr           T_INVARIANT T_IDENT ':' expr ';'
  ghost_var                T_GHOST T_VAR T_IDENT ':' type_expr ';'
  proc_sig                 T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type ';'
  proc_def                 T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type '=' proc_body ';'
  task_sig                 T_TASK T_IDENT '(' formal_list ')' opt_return_type ';'
  task_def                 T_TASK T_IDENT '(' formal_list ')' opt_return_type '=' proc_body ';'
  ext_proc                 T_EXTERNAL T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type ';'
  ext_proc_bind            T_EXTERNAL T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type '=' T_IDENT T_STRING_LIT ';'

opt_return_type:
  empty
  typed                    ':' type_expr

proc_body:
  block_named              T_BEGIN func_body T_END T_IDENT
  var_block                T_VAR var_block_items T_BEGIN func_body T_END T_IDENT

func_body:
  chp                      chp_body

opt_func_body:
  empty
  body                     func_body

import_list:
  single                   import_item
  cons                     import_list ',' import_item

import_item:
  plain                    lvalue
  renamed                  lvalue T_AS T_IDENT

from_import_names:
  single                   from_import_name
  multi                    from_import_names ',' from_import_name

from_import_name:
  plain                    T_IDENT
  renamed                  T_IDENT T_AS T_IDENT

formal_list:
  empty
  single                   formal
  semi_cons                formal_list ';' formal

formal:
  dir_before_ident         formal_direction ident_list ':' type_expr
  dir_before_ident_default formal_direction ident_list ':' type_expr T_ASSIGN expr

process_block_list:
  empty
  cons                     process_block_list process_block

process_block:
  chp                      T_CHP '{' chp_top_decls chp_body '}'
  subcells                 T_SUBCELLS '{' subcells_stmt_list '}'
  prs                      T_PRS '{' prs_items '}'
  env                      T_ENV '{' named_env_list '}'

named_env_list:
  empty
  cons                     named_env_list named_env

named_env:
  x                        T_IDENT '{' process_block_list '}'

prs_items:
  empty
  ident                    prs_items T_IDENT
  integer                  prs_items T_INTEGER
  arrow                    prs_items T_ARROW
  amp                      prs_items '&'
  pipe                     prs_items '|'
  tilde                    prs_items '~'
  plus                     prs_items '+'
  minus                    prs_items '-'
  colon                    prs_items ':'
  langle                   prs_items '<'
  rangle                   prs_items '>'
  lbracket                 prs_items '['
  rbracket                 prs_items ']'
  lparen                   prs_items '('
  rparen                   prs_items ')'
  semi                     prs_items ';'
  comma                    prs_items ','
  caret                    prs_items '^'
  hash                     prs_items '#'

subcells_stmt_list:
  empty
  cons                     subcells_stmt_list subcells_stmt

subcells_stmt:
  chan_decl                 T_VAR T_IDENT T_ASSIGN T_NEW '(' T_CHANNEL '(' expr ')' ')' ';'
  chan_array_decl           T_VAR T_IDENT '[' T_IDENT ']' T_ASSIGN T_NEW '(' T_CHANNEL '(' expr ')' ')' ';'
  new_instance             T_VAR T_IDENT T_ASSIGN T_NEW '(' type_expr ')' ';'
  new_array_inst           T_VAR T_IDENT '[' T_IDENT ']' T_ASSIGN T_NEW '(' type_expr ')' ';'
  typed_decl               T_VAR T_IDENT ':' type_expr ';'
  elab_loop                '(' ';' T_IDENT ':' range ':' elab_body ')'
  elab_if                  '[' expr T_ARROW elab_if_body ']'

elab_body:
  single                   subcells_stmt
  cons                     elab_body subcells_stmt

elab_if_body:
  single                   subcells_stmt
  cons                     elab_if_body subcells_stmt

param_list:
  empty
  single                   param
  semi_cons                param_list ';' param

param:
  nat                      T_IDENT ':' T_NAT
  int                      T_IDENT ':' T_INT
  bool                     T_IDENT ':' T_BOOL
  intf                     T_IDENT ':' T_INTERFACE
  enum                     T_IDENT ':' T_ENUM
  nat_bounded              T_IDENT ':' T_NAT '[' expr T_DOTDOT expr ']'
  int_bounded              T_IDENT ':' T_INT '[' expr T_DOTDOT expr ']'

actual_list:
  single                   actual
  cons                     actual_list ',' actual

actual:
  x                        expr
  named                    T_IDENT T_ASSIGN expr
  mapped                   T_IDENT T_FATARROW expr

type_expr:
  nat_sugar                T_NAT '[' expr ']'
  nat_range                T_NAT '[' expr T_DOTDOT expr ']'
  bits                     T_BITS '[' expr ']'
  sbits                    T_SBITS '[' expr ']'
  bool                     T_BOOL
  int_unb                  T_INT
  nat_unb                  T_NAT
  int_sugar                T_INT '[' expr ']'
  int_range                T_INT '[' expr T_DOTDOT expr ']'
  process                  T_PROCESS '(' port_list ')'
  record_end               T_RECORD field_list T_END
  record_empty             T_RECORD T_END
  channel                  T_CHANNEL '(' type_expr ')'
  enum                     '{' enum_list '}'
  enum_empty               '{' '}'
  string_type              T_STRING_KW
  option                   T_OPTION type_expr
  map                      T_MAP T_FROM type_expr T_TO type_expr
  seq                      T_SEQ T_OF type_expr
  set                      T_SET T_OF type_expr
  ghost_option             T_GHOST T_OPTION type_expr
  ghost_map                T_GHOST T_MAP T_FROM type_expr T_TO type_expr
  ghost_seq                T_GHOST T_SEQ T_OF type_expr
  ghost_set                T_GHOST T_SET T_OF type_expr
  array                    T_ARRAY type_expr T_OF type_expr
  open_array               T_ARRAY T_OF type_expr
  subrange                 '[' expr T_DOTDOT expr ']'
  represents               T_REPRESENTS type_expr T_AS encoding
  port_type                T_PORT type_expr
  shared_type              T_SHARED type_expr
  nil_type                 T_NIL
  named_type               type_name
  inst_type                type_name '(' actual_list ')'
  inst_type_empty          type_name '(' ')'
  inst_qual_type           type_name '(' actual_list ')' '.' T_IDENT
  inst_qual_call           type_name '(' actual_list ')' '.' T_IDENT '(' actual_list ')'

port_list:
  empty
  single                   port_decl
  cons                     port_list ';' port_decl

port_decl:
  port_binding             port_direction T_IDENT ':' type_expr

ident_list:
  single                   T_IDENT
  cons                     ident_list ',' T_IDENT

port_direction:
  port_input               '-'
  port_output              '+'
  port_inout               '+' '-'

formal_direction:
  formal_input             '-'
  formal_output            '+'
  formal_var               '+' '-'

field_list:
  single                   field_decl
  cons                     field_list ';' field_decl
  trail                    field_list ';'

field_decl:
  x                        ident_list ':' type_expr
  init                     ident_list ':' type_expr T_ASSIGN expr

enum_list:
  single                   T_IDENT
  cons                     enum_list ',' T_IDENT
  q_single                 T_IDENT '.' T_IDENT
  q_cons                   enum_list ',' T_IDENT '.' T_IDENT

encoding:
  named                    T_IDENT
  explicit                 '{' enum_binding_list '}'

enum_binding_list:
  single                   enum_binding
  cons                     enum_binding_list ',' enum_binding

enum_binding:
  int_val                  T_IDENT '=' T_INTEGER
  hex_val                  T_IDENT '=' T_HEX_LIT
  based_val                T_IDENT '=' T_BASED_LIT
  q_int_val                T_IDENT '.' T_IDENT '=' T_INTEGER
  q_hex_val                T_IDENT '.' T_IDENT '=' T_HEX_LIT
  q_based_val              T_IDENT '.' T_IDENT '=' T_BASED_LIT

chp_top_decls:
  empty
  cons                     chp_top_decls chp_top_decl

chp_top_decl:
  proc_def                 T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type '=' T_BEGIN func_body T_END T_IDENT ';'
  proc_var_def             T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type '=' T_VAR var_block_items T_BEGIN func_body T_END T_IDENT ';'
  task_def                 T_TASK T_IDENT '(' formal_list ')' opt_return_type '=' T_BEGIN func_body T_END T_IDENT ';'
  task_var_def             T_TASK T_IDENT '(' formal_list ')' opt_return_type '=' T_VAR var_block_items T_BEGIN func_body T_END T_IDENT ';'
  type_def                 T_TYPE T_IDENT '=' type_expr ';'
  const_def                T_CONST T_IDENT '=' expr ';'
  const_typed_def          T_CONST T_IDENT ':' type_expr '=' expr ';'

chp_body:
  empty
  yes                      chp_stmt_seq

chp_stmt_seq:
  single                   chp_par_group
  seq                      chp_stmt_seq ';' chp_par_group

chp_par_group:
  single                   chp_atomic
  par                      chp_par_group ',' chp_atomic

chp_atomic:
  lval_action              lvalue chp_lval_suffix
  discard_assign           T_WILDCARD T_ASSIGN expr
  skip                     T_SKIP
  assert_paren             T_ASSERT '(' expr ')'
  assert_msg               T_ASSERT '(' expr ',' expr ')'
  abort                    T_ABORT
  pragma                   T_PRAGMA T_IDENT '(' pragma_arg_list ')'
  print                    T_PRINT '(' expr ')'
  sel                      '[' guard_list ']'
  simple_if                T_HASHBRACKET simple_guard_list ']'
  loop                     '*' '[' chp_body ']'
  loop_guarded             '*' '[' guard_list ']'
  paren                    '(' chp_stmt_seq ')'
  ghost_var_decl           T_GHOST T_VAR ident_list ':' type_expr
  ghost_var_decl_init      T_GHOST T_VAR ident_list ':' type_expr T_ASSIGN expr
  ghost_assign             T_GHOST lvalue T_ASSIGN expr
  chp_elab_loop            '(' ';' T_IDENT ':' range ':' chp_body ')'
  chp_elab_par_loop        '(' ',' T_IDENT ':' range ':' chp_body ')'
  chp_block                T_BEGIN chp_body T_END
  chp_var_block            T_VAR var_block_items T_BEGIN chp_body T_END

chp_lval_suffix:
  assign                   T_ASSIGN expr
  plus_assign              T_PLUS_ASSIGN expr
  minus_assign             T_MINUS_ASSIGN expr
  mul_assign               T_MUL_ASSIGN expr
  div_assign               T_DIV_ASSIGN expr
  mod_assign               T_MOD_ASSIGN expr
  and_assign               T_AND_ASSIGN expr
  or_assign                T_OR_ASSIGN expr
  xor_assign               T_XOR_ASSIGN expr
  lshift_assign            T_LSHIFT_ASSIGN expr
  rshift_assign            T_RSHIFT_ASSIGN expr
  send                     '!' expr
  send_nil                 '!'
  recv                     '?' lvalue
  recv_discard             '?'
  recv_wildcard            '?' T_WILDCARD
  inc                      T_PLUS_PLUS
  dec                      T_MINUS_MINUS
  call                     '(' expr_list ')'

var_block_items:
  single                   var_block_item
  cons                     var_block_items var_block_item

var_block_item:
  plain                    ident_list ':' type_expr ';'
  init                     ident_list ':' type_expr T_ASSIGN expr ';'
  infer                    ident_list T_ASSIGN expr ';'
  with_var                 T_VAR ident_list ':' type_expr ';'
  with_var_init            T_VAR ident_list ':' type_expr T_ASSIGN expr ';'
  with_var_infer           T_VAR ident_list T_ASSIGN expr ';'
  ghost                    T_GHOST T_VAR ident_list ':' type_expr ';'
  ghost_init               T_GHOST T_VAR ident_list ':' type_expr T_ASSIGN expr ';'
  ghost_infer              T_GHOST T_VAR ident_list T_ASSIGN expr ';'
  const_decl               T_CONST T_IDENT '=' expr ';'
  const_typed_decl         T_CONST T_IDENT ':' type_expr '=' expr ';'
  type_def                 T_TYPE T_IDENT '=' type_expr ';'
  proc_def                 T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type '=' T_BEGIN func_body T_END T_IDENT ';'
  proc_var_def             T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type '=' T_VAR var_block_items T_BEGIN func_body T_END T_IDENT ';'
  task_def                 T_TASK T_IDENT '(' formal_list ')' opt_return_type '=' T_BEGIN func_body T_END T_IDENT ';'
  task_var_def             T_TASK T_IDENT '(' formal_list ')' opt_return_type '=' T_VAR var_block_items T_BEGIN func_body T_END T_IDENT ';'

guard_list:
  single                   guard_element
  nondet_cons              guard_list ':' guard_element
  det_cons                 guard_list T_DBRACKET guard_element

guard_element:
  plain                    guard
  repl_det                 '(' T_DBRACKET T_IDENT ':' range ':' guard ')'
  repl_nondet              '(' ':' T_IDENT ':' range ':' guard ')'

guard:
  x                        expr T_ARROW chp_stmt_seq
  wait                     expr
  else_guard               T_ELSE T_ARROW chp_stmt_seq

simple_guard_list:
  single                   simple_guard_element
  nondet_cons              simple_guard_list ':' simple_guard_element
  det_cons                 simple_guard_list T_DBRACKET simple_guard_element

simple_guard_element:
  plain                    simple_guard
  repl_det                 '(' T_DBRACKET T_IDENT ':' range ':' simple_guard ')'
  repl_nondet              '(' ':' T_IDENT ':' range ':' simple_guard ')'

simple_guard:
  x                        expr T_ARROW chp_stmt_seq
  wait                     expr

expr:
  x                        lor_expr

lor_expr:
  single                   land_expr
  lor                      lor_expr T_OR_OR land_expr

land_expr:
  single                   or_expr
  land                     land_expr T_AND_AND or_expr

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
  eq                       shift_expr '=' shift_expr
  ne                       shift_expr '#' shift_expr
  lt                       shift_expr '<' shift_expr
  gt                       shift_expr '>' shift_expr
  le                       shift_expr T_LEQ shift_expr
  ge                       shift_expr T_GEQ shift_expr
  set_in                   shift_expr T_IN shift_expr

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
  slash_div                mul_expr '/' unary_expr
  pct_mod                  mul_expr '%' unary_expr
  div_kw                   mul_expr T_DIV_KW unary_expr
  mod_kw                   mul_expr T_MOD_KW unary_expr

unary_expr:
  single                   exp_expr
  pos                      '+' unary_expr
  neg                      '-' unary_expr
  not                      '~' unary_expr

exp_expr:
  single                   postfix_expr
  exp                      postfix_expr T_EXP unary_expr

postfix_expr:
  single                   primary_expr
  lvalue                   lvalue
  call                     lvalue '(' expr_list ')'
  call_field               lvalue '(' expr_list ')' '.' T_IDENT
  recv_expression          lvalue '?'
  peek_expression          lvalue T_PEEK_OP

primary_expr:
  integer                  T_INTEGER
  hex                      T_HEX_LIT
  bin_lit                  T_BIN_LIT
  oct_lit                  T_OCT_LIT
  based_lit                T_BASED_LIT
  true                     T_TRUE
  false                    T_FALSE
  string_lit               T_STRING_LIT
  nondet                   T_WILDCARD
  probe                    '#' expr
  cond_expr                '(' '?' expr T_ARROW expr ':' expr ')'
  paren                    '(' expr ')'
  val                      T_VAL '(' expr ',' expr ')'
  rep                      T_REP '(' expr ',' expr ')'
  decode                   T_DECODE '(' expr ',' expr ')'
  first                    T_FIRST '(' expr ')'
  last                     T_LAST '(' expr ')'
  bitsize                  T_BITSIZE '(' type_expr ')'
  bytesize                 T_BYTESIZE '(' type_expr ')'
  abstract                 T_ABSTRACT '(' expr ')'
  number                   T_NUMBER '(' expr ')'
  unpack_typed             T_UNPACK '(' expr ',' expr ')'
  none                     T_NONE
  reduce_add               '(' '+' T_IDENT ':' range ':' expr ')'
  reduce_mul               '(' '*' T_IDENT ':' range ':' expr ')'
  reduce_and               '(' '&' T_IDENT ':' range ':' expr ')'
  reduce_or                '(' '|' T_IDENT ':' range ':' expr ')'
  reduce_xor               '(' '^' T_IDENT ':' range ':' expr ')'
  set_literal              T_SET T_OF type_expr '{' enum_list '}'
  array_constructor        T_ARRAY type_expr T_OF type_expr '{' expr_list '}'
  string_conv              T_STRING_KW '(' expr ',' expr ')'
  record_constructor       lvalue '{' field_init_list '}'
  record_constructor_pos   lvalue '{' expr_list '}'

field_init_list:
  single                   T_IDENT T_ASSIGN expr
  cons                     field_init_list ',' T_IDENT T_ASSIGN expr

expr_list:
  empty
  single                   expr
  cons                     expr_list ',' expr

type_name:
  ident                    T_IDENT
  qualified                type_name '.' T_IDENT

lvalue:
  ident                    T_IDENT
  field                    lvalue '.' T_IDENT
  array                    lvalue '[' expr ']'
  range_slice              lvalue '[' expr T_DOTDOT expr ']'
  bitrange                 lvalue '{' expr ':' expr '}'

pragma_arg_list:
  single                   expr
  cons                     pragma_arg_list ',' expr

range:
  range                    expr T_DOTDOT expr
  sugar                    expr
