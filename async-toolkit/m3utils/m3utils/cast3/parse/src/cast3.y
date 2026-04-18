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
  module_no_begin          T_MODULE T_IDENT ';' decl_list T_END T_IDENT '.'
  module_exp               T_MODULE T_IDENT T_EXPORTS ident_list ';' decl_list T_BEGIN T_END T_IDENT '.'
  intf_inst                T_INTERFACE T_IDENT '=' T_IDENT '(' actual_list ')' T_END T_IDENT '.'
  intf_inst_short          T_INTERFACE T_IDENT '=' T_IDENT '(' actual_list ')' ';'
  mod_inst                 T_MODULE T_IDENT '=' T_IDENT '(' actual_list ')' T_END T_IDENT '.'
  mod_extends              T_MODULE T_IDENT T_EXTENDS T_IDENT ';' extends_body T_END T_IDENT '.'
  implicit_generic_intf    T_INTERFACE T_IDENT '(' param_list ')' ';' decl_list T_END T_IDENT '.'
  implicit_generic_mod     T_MODULE T_IDENT '(' param_list ')' ';' decl_list T_BEGIN T_END T_IDENT '.'
  implicit_gmod_no_begin   T_MODULE T_IDENT '(' param_list ')' ';' decl_list T_END T_IDENT '.'
  implicit_gmod_exp        T_MODULE T_IDENT '(' param_list ')' T_EXPORTS ident_list ';' decl_list T_BEGIN T_END T_IDENT '.'

extends_body:
  empty
  cons                     extends_body extends_item

extends_item:
  replace                  T_REPLACE T_IDENT ':' type_expr ';'
  replace_indexed          T_REPLACE T_IDENT '[' T_IDENT ']' ':' type_expr ';'
  extends_elab_loop        '<' T_IDENT ':' range ':' extends_elab_body '>'
  elab_if                  '[' expr T_ARROW elab_if_body ']'

extends_elab_body:
  single                   extends_elab_item
  cons                     extends_elab_body extends_elab_item

extends_elab_item:
  replace                  T_REPLACE T_IDENT ':' type_expr ';'
  replace_indexed          T_REPLACE T_IDENT '[' T_IDENT ']' ':' type_expr ';'

elab_if_body:
  single                   elab_if_item
  cons                     elab_if_body elab_if_item

elab_if_item:
  subcell                  subcells_stmt
  replace                  T_REPLACE T_IDENT ':' type_expr ';'

decl_list:
  empty
  cons                     decl_list decl

decl:
  import                   T_IMPORT import_ident_list ';'
  from_import              T_FROM T_IDENT T_IMPORT T_IDENT ';'
  from_import_as           T_FROM T_IDENT T_IMPORT T_IDENT T_AS T_IDENT ';'
  type_def                 T_TYPE T_IDENT '=' type_expr ';'
  type_proc_def            T_TYPE T_IDENT '=' T_PROCESS '(' port_list ')' '=' process_block_list T_END ';'
  type_opaque              T_TYPE T_IDENT T_SUBTYPE type_expr ';'
  const                    T_CONST T_IDENT '=' expr ';'
  reveal_proc              T_REVEAL T_IDENT '=' T_PROCESS process_block_list T_END ';'
  reveal_proc_ports        T_REVEAL T_IDENT '=' T_PROCESS '(' port_list ')' '=' process_block_list T_END ';'
  reveal_type              T_REVEAL T_IDENT '=' type_expr ';'
  reveal_partial           T_REVEAL T_IDENT T_SUBTYPE type_expr ';'
  assume_expr              T_ASSUME T_IDENT ':' expr ';'
  guarantee_expr           T_GUARANTEE T_IDENT ':' expr ';'
  invariant_expr           T_INVARIANT T_IDENT ':' expr ';'
  ghost_var                T_GHOST T_VAR T_IDENT ':' type_expr ';'
  ext_proc                 T_EXTERNAL T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr ';'
  ext_proc_void            T_EXTERNAL T_PROCEDURE T_IDENT '(' formal_list ')' ';'
  proc_decl                T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr '=' '(' func_body ')' ';'
  proc_decl_void           T_PROCEDURE T_IDENT '(' formal_list ')' '=' '(' func_body ')' ';'
  forward_proc             T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr ';'
  forward_proc_void        T_PROCEDURE T_IDENT '(' formal_list ')' ';'
  proc_begin               T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr '=' T_BEGIN func_body T_END ';'
  proc_begin_named         T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr '=' T_BEGIN func_body T_END T_IDENT ';'
  proc_begin_void          T_PROCEDURE T_IDENT '(' formal_list ')' '=' T_BEGIN func_body T_END ';'
  proc_begin_void_named    T_PROCEDURE T_IDENT '(' formal_list ')' '=' T_BEGIN func_body T_END T_IDENT ';'
  proc_var_begin           T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr '=' T_VAR var_block_items T_BEGIN func_body T_END T_IDENT ';'
  proc_var_begin_void      T_PROCEDURE T_IDENT '(' formal_list ')' '=' T_VAR var_block_items T_BEGIN func_body T_END T_IDENT ';'
  task_decl                T_TASK T_IDENT '(' formal_list ')' ':' type_expr '=' '(' func_body ')' ';'
  task_decl_void           T_TASK T_IDENT '(' formal_list ')' '=' '(' func_body ')' ';'
  task_begin               T_TASK T_IDENT '(' formal_list ')' ':' type_expr '=' T_BEGIN func_body T_END ';'
  task_begin_void          T_TASK T_IDENT '(' formal_list ')' '=' T_BEGIN func_body T_END ';'
  forward_task             T_TASK T_IDENT '(' formal_list ')' ':' type_expr ';'
  forward_task_void        T_TASK T_IDENT '(' formal_list ')' ';'
  ext_task                 T_EXTERNAL T_TASK T_IDENT '(' formal_list ')' ':' type_expr ';'
  ext_task_void            T_EXTERNAL T_TASK T_IDENT '(' formal_list ')' ';'
  abstraction_full         T_ABSTRACTION type_name T_ARROW type_name T_BY T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr '=' T_BEGIN func_body T_END ';' T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr '=' T_BEGIN func_body T_END ';' abs_contract_list T_END ';'
  abstraction_forward      T_ABSTRACTION type_name T_ARROW type_name T_BY T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr ';' T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr ';' abs_contract_list T_END ';'

type_name:
  plain                    T_IDENT
  qualified                T_IDENT '.' T_IDENT

abs_contract_list:
  empty
  cons                     abs_contract_list abs_contract

abs_contract:
  assume                   T_ASSUME T_IDENT ':' expr ';'
  guarantee                T_GUARANTEE T_IDENT ':' expr ';'

port_map_list:
  single                   port_map_entry
  cons                     port_map_list ',' port_map_entry

port_map_entry:
  x                        T_IDENT T_FATARROW T_IDENT

func_body:
  assign                   T_IDENT '=' expr
  chp                      chp_body

import_ident_list:
  simple                   T_IDENT
  as                       T_IDENT T_AS T_IDENT
  multi                    import_ident_list ',' T_IDENT

formal_list:
  empty
  single                   formal
  semi_cons                formal_list ';' formal
  comma_cons               formal_list ',' formal

formal:
  dir_after_colon          ident_list ':' formal_direction type_expr
  dir_before_ident         formal_direction ident_list ':' type_expr

process_block_list:
  empty
  cons                     process_block_list process_block

process_block:
  chp                      T_CHP '{' chp_body '}'
  subcells                 T_SUBCELLS '{' subcells_stmt_list '}'
  prs                      T_PRS '{' prs_items '}'
  env                      T_ENV '{' named_env_list '}'
  reveal_proc_method       T_REVEAL T_PROCEDURE T_IDENT '=' T_BEGIN func_body T_END ';'
  reveal_task_method       T_REVEAL T_TASK T_IDENT '=' T_BEGIN func_body T_END ';'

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

subcells_stmt_list:
  empty
  cons                     subcells_stmt_list subcells_stmt

subcells_stmt:
  chan_decl                 T_VAR T_IDENT ':' type_expr ';'
  chan_array_decl           T_VAR T_IDENT '[' T_IDENT ']' ':' type_expr ';'
  chan_decl_slack           T_VAR T_IDENT ':' type_expr T_SLACK expr ';'
  instance                 T_VAR T_IDENT ':' type_expr '(' actual_list ')' '(' port_binding_list ')' ';'
  instance_simple          T_VAR T_IDENT ':' type_expr '(' port_binding_list ')' new_inst_tail ';'
  array_inst               T_VAR T_IDENT '[' T_IDENT ']' ':' type_expr '(' actual_list ')' '(' port_binding_list ')' ';'
  new_instance             T_VAR T_IDENT ':' T_NEW type_expr '(' port_binding_list ')' new_inst_tail ';'
  new_array_inst           T_VAR T_IDENT '[' T_IDENT ']' ':' T_NEW type_expr '(' port_binding_list ')' new_inst_tail ';'
  elab_loop                '<' T_IDENT ':' range ':' elab_body '>'
  elab_if                  '[' expr T_ARROW elab_if_body ']'

elab_body:
  single                   subcells_stmt
  cons                     elab_body subcells_stmt

new_inst_tail:
  empty
  qualified                '.' T_IDENT '(' port_binding_list ')'

port_binding_list:
  single                   port_binding
  cons                     port_binding_list ',' port_binding

port_binding:
  x                        expr
  named                    T_IDENT T_FATARROW expr

param_list:
  empty
  single                   param
  comma_cons               param_list ',' param
  semi_cons                param_list ';' param

param:
  nat                      T_IDENT ':' T_NAT
  int                      T_IDENT ':' T_INT
  bool                     T_IDENT ':' T_BOOL
  intf                     T_IDENT ':' T_INTERFACE
  proc                     T_IDENT ':' T_PROCEDURE '(' formal_list ')' ':' type_expr
  nat_bounded              T_IDENT ':' T_NAT '[' expr T_DOTDOT expr ']'
  int_bounded              T_IDENT ':' T_INT '[' expr T_DOTDOT expr ']'

actual_list:
  single                   actual
  cons                     actual_list ',' actual

actual:
  x                        expr
  named                    T_IDENT T_ASSIGN expr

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
  process_methods          T_PROCESS '(' port_list ')' method_decl_list T_END
  subtype_process          T_IDENT '.' T_IDENT T_PROCESS method_decl_list T_END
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
  array                    T_ARRAY '[' expr T_DOTDOT expr ']' T_OF type_expr
  open_array               T_ARRAY T_OF type_expr
  represents               T_REPRESENTS type_expr T_AS encoding
  port_type                T_PORT type_expr
  shared_type              T_SHARED type_expr
  strap_compat             T_STRAP type_expr
  nil_type                 T_NIL
  named                    T_IDENT
  qualified                T_IDENT '.' T_IDENT
  inst_qualified           T_IDENT '(' actual_list ')' '.' T_IDENT

port_list:
  empty
  single                   port_decl
  cons                     port_list ';' port_decl

port_decl:
  port_binding             port_direction T_IDENT ':' type_expr

method_decl_list:
  empty
  one                      method_decl
  cons                     method_decl_list method_decl

method_decl:
  proc_method              T_PROCEDURE T_IDENT ':' type_expr ';'
  proc_method_args         T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr ';'
  proc_method_unit         T_PROCEDURE T_IDENT ':' '(' ')' ';'
  task_method              T_TASK T_IDENT ':' type_expr ';'
  task_method_args         T_TASK T_IDENT '(' formal_list ')' ':' type_expr ';'
  task_method_unit         T_TASK T_IDENT ':' '(' ')' ';'
  override_def             T_OVERRIDE T_IDENT '=' T_BEGIN func_body T_END ';'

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
  formal_none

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

encoding:
  onehot                   T_ONEHOT
  ord                      T_ORD
  gray                     T_GRAY
  explicit                 '{' enum_binding_list '}'

enum_binding_list:
  single                   enum_binding
  cons                     enum_binding_list ',' enum_binding

enum_binding:
  int_val                  T_IDENT '=' T_INTEGER
  hex_val                  T_IDENT '=' T_HEX_LIT
  based_val                T_IDENT '=' T_BASED_LIT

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
  proc_call                lvalue '(' expr_list ')'
  skip                     T_SKIP
  assert_paren             T_ASSERT '(' expr ')'
  abort                    T_ABORT
  pragma                   T_PRAGMA T_IDENT '(' pragma_arg_list ')'
  print                    T_PRINT '(' expr ')'
  sel                      '[' guard_list ']'
  simple_if                T_HASHBRACKET guard_list ']'
  loop                     '*' '[' chp_body ']'
  loop_guarded             '*' '[' expr T_ARROW chp_body ']'
  paren                    '(' chp_stmt_seq ')'
  var_decl                 T_VAR ident_list ':' type_expr
  var_decl_init            T_VAR ident_list ':' type_expr '=' expr
  ghost_var_decl           T_GHOST T_VAR ident_list ':' type_expr
  ghost_var_decl_init      T_GHOST T_VAR ident_list ':' type_expr '=' expr
  ghost_assign             T_GHOST lvalue T_ASSIGN expr
  chp_elab_loop            '<' T_IDENT ':' range ':' chp_body '>'
  chp_elab_par_loop        '<' ',' T_IDENT ':' range ':' chp_body '>'
  chp_block                T_BEGIN chp_body T_END
  chp_var_block            T_VAR var_block_items T_BEGIN chp_body T_END
  chp_proc_def             T_PROCEDURE T_IDENT '(' formal_list ')' ':' type_expr '=' T_BEGIN func_body T_END
  chp_proc_def_void        T_PROCEDURE T_IDENT '(' formal_list ')' '=' T_BEGIN func_body T_END
  chp_task_def             T_TASK T_IDENT '(' formal_list ')' ':' type_expr '=' T_BEGIN func_body T_END
  chp_task_def_void        T_TASK T_IDENT '(' formal_list ')' '=' T_BEGIN func_body T_END

chp_lval_suffix:
  assign                   T_ASSIGN expr
  eq_assign                '=' expr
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
  recv                     '?' lvalue
  recv_discard             '?'
  inc                      T_PLUS_PLUS
  dec                      T_MINUS_MINUS

var_block_items:
  single                   var_block_item
  cons                     var_block_items var_block_item

var_block_item:
  plain                    ident_list ':' type_expr ';'
  init                     ident_list ':' type_expr '=' expr ';'
  with_var                 T_VAR ident_list ':' type_expr ';'
  with_var_init            T_VAR ident_list ':' type_expr '=' expr ';'
  init_assign              ident_list T_ASSIGN expr ';'

guard_list:
  single                   guard
  nondet_cons              guard_list ':' guard
  det_cons                 guard_list T_DBRACKET guard

guard:
  x                        expr T_ARROW chp_stmt_seq
  else_guard               T_ELSE T_ARROW chp_stmt_seq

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
  eq                       rel_expr '=' shift_expr
  ne                       rel_expr '#' shift_expr
  lt                       rel_expr '<' shift_expr
  gt                       rel_expr '>' shift_expr
  le                       rel_expr T_LEQ shift_expr
  ge                       rel_expr T_GEQ shift_expr
  set_in                   rel_expr T_IN shift_expr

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
  exp                      postfix_expr T_EXP exp_expr

postfix_expr:
  single                   primary_expr
  lvalue                   lvalue
  call                     lvalue '(' expr_list ')'
  post_inc                 lvalue T_PLUS_PLUS
  post_dec                 lvalue T_MINUS_MINUS
  recv_expression          lvalue '?'
  peek_expression          lvalue T_PEEK_OP
  expr_field               primary_expr '.' T_IDENT

primary_expr:
  integer                  T_INTEGER
  hex                      T_HEX_LIT
  based_lit                T_BASED_LIT
  true                     T_TRUE
  false                    T_FALSE
  string_lit               T_STRING_LIT
  nondet                   T_WILDCARD
  probe                    '#' expr
  cond_expr                T_COND_OPEN expr T_ARROW expr ':' T_ELSE T_ARROW expr '>'
  paren                    '(' expr ')'
  ord                      T_ORD '(' expr ')'
  val                      T_VAL '(' expr ',' type_expr ')'
  rep                      T_REP '(' expr ',' type_expr ')'
  abstract                 T_ABSTRACT '(' expr ')'
  decode                   T_DECODE '(' expr ',' type_expr ')'
  succ                     T_SUCC '(' expr ')'
  pred                     T_PRED '(' expr ')'
  first                    T_FIRST '(' type_expr ')'
  last                     T_LAST '(' type_expr ')'
  bitsize                  T_BITSIZE '(' type_expr ')'
  bytesize                 T_BYTESIZE '(' type_expr ')'
  reduce_add               '<' '+' T_IDENT ':' range ':' expr '>'
  reduce_mul               '<' '*' T_IDENT ':' range ':' expr '>'
  reduce_and               '<' '&' T_IDENT ':' range ':' expr '>'
  reduce_or                '<' '|' T_IDENT ':' range ':' expr '>'
  reduce_xor               '<' '^' T_IDENT ':' range ':' expr '>'
  none                     T_NONE
  some                     T_SOME '(' expr ')'
  pack                     T_PACK '(' expr ')'
  unpack                   T_UNPACK '(' expr ')'
  unpack_typed             T_UNPACK '(' expr ',' type_expr ')'
  log2                     T_LOG2 '(' expr ')'
  set_literal              T_SET T_OF type_expr '{' enum_list '}'

expr_list:
  empty
  single                   expr
  cons                     expr_list ',' expr

lvalue:
  ident                    T_IDENT
  field                    lvalue '.' T_IDENT
  array                    lvalue '[' expr ']'
  bitrange                 lvalue '{' expr ':' expr '}'

pragma_arg_list:
  single                   expr
  cons                     pragma_arg_list ',' expr

range:
  range                    expr T_DOTDOT expr
  sugar                    expr
