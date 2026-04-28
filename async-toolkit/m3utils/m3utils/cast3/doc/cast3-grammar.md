# CAST-3 / CHP-3 Grammar Specification

## Conventions

- `KEYWORD` — a reserved keyword (lowercase in source)
- `'x'` — a literal character or operator
- `ident` — an identifier
- `[ x ]` — optional
- `{ x }` — zero or more repetitions
- `x | y` — alternative
- `( x )` — grouping
- Comments: `(* ... *)` and `// ...`

## 1. Compilation Unit

```
file = { top_level } .

top_level =
    interface_decl
  | module_decl
  | generic_interface_decl
  | generic_module_decl
  | interface_inst
  | module_inst
```

## 2. Interfaces

```
interface_decl =
    INTERFACE ident ';'
      { import_stmt }
      { intf_decl }
    END ident '.' .
```

## 3. Modules

```
module_decl =
    MODULE ident [ EXPORTS ident_list ] ';'
      { import_stmt }
      { module_body_item }
    BEGIN
    END ident '.' .

module_body_item =
    reveal_stmt
  | const_decl
  | type_decl
  | func_decl .
```

## 4. Generics

```
generic_interface_decl =
    GENERIC INTERFACE ident '(' param_list ')' ';'
      { import_stmt }
      { intf_decl }
    END ident '.' .

generic_module_decl =
    GENERIC MODULE ident '(' param_list ')' [ EXPORTS ident_list ] ';'
      { import_stmt }
      { module_body_item }
    BEGIN
    END ident '.' .

interface_inst =
    INTERFACE ident '=' ident '(' actual_list ')' END ident '.' .

module_inst =
    MODULE ident '=' ident '(' actual_list ')' END ident '.' .

param_list = param { ',' param } .

param =
    ident ':' INTERFACE
  | ident ':' NAT
  | ident ':' INT
  | ident ':' BOOL
  | ident ':' FUNCTION '(' formal_list ')' ':' type_expr .

actual_list = actual { ',' actual } .

actual = expr | ident .
```

## 5. Imports

```
import_stmt =
    IMPORT ident [ AS ident ] ';'
  | FROM ident IMPORT ident [ AS ident ] ';' .
```

## 6. Interface Declarations

```
intf_decl =
    type_decl
  | const_decl
  | func_decl
  | external_func_decl
  | assume_decl
  | guarantee_decl
  | invariant_decl
  | ghost_var_decl
  | reveal_stmt .

type_decl =
    TYPE ident '=' type_expr ';'
  | TYPE ident '<' ':' type_expr ';' .

const_decl =
    CONST ident '=' expr ';' .

func_decl =
    FUNCTION ident '(' formal_list ')' [ ':' type_expr ]
      '=' '(' chp_body ')' ';' .

external_func_decl =
    EXTERNAL FUNCTION ident '(' formal_list ')' [ ':' type_expr ] ';' .

(* A procedure/task declaration with no return-type annotation is a
   void-returning procedure (manual §7.4 "Return Value").  Output is
   communicated exclusively via '+' or '+-' formal parameters. *)

assume_decl =
    ASSUME ident ':' string_lit ';' .

guarantee_decl =
    GUARANTEE ident ':' string_lit ';' .

invariant_decl =
    INVARIANT ident ':' string_lit ';' .

ghost_var_decl =
    GHOST VAR ident ':' type_expr ';' .
```

## 7. Reveal

```
reveal_stmt =
    REVEAL ident '=' type_expr ';'
  | REVEAL ident '<' ':' type_expr ';'
  | REVEAL ident '=' PROCESS process_body END ';' .
```

## 8. Formal Parameters (in functions)

```
formal_list = [ formal { ';' formal } ] .

formal =
    ident_list ':' direction type_expr
  | ident_list ':' direction type_expr ':' '=' expr .

(* Default parameter values are only allowed on input ('-')
   formals.  Output ('+') and inout ('+-') formals cannot
   have defaults. *)

direction = '-' | '+' | '+' '-' | (* empty *) .

ident_list = ident { ',' ident } .
```

## 9. Type Expressions

```
type_expr =
    NAT '[' expr ']'
  | NAT '[' expr '..' expr ']'
  | INT '[' expr ']'
  | INT '[' expr '..' expr ']'
  | BITS '[' expr ']'
  | SBITS '[' expr ']'
  | BOOL
  | INT
  | NAT
  | PROCESS '(' port_list ')'
  | RECORD field_list END
  | RECORD END                    (* empty record, zero cardinality *)
  | '{' enum_list '}'
  | SET OF type_expr
  | ARRAY '[' expr '..' expr ']' OF type_expr
  | CHANNEL '(' type_expr ')'
  | REPRESENTS type_expr AS encoding
  | ident
  | ident '.' ident .

port_list = [ port_decl { ';' port_decl } ] .

port_decl = ident_list ':' direction type_expr .

field_list = field_decl { ';' field_decl } .

field_decl = ident_list ':' type_expr .

enum_list = ident { ',' ident } .

encoding =
    ONEHOT
  | ORD
  | GRAY
  | '{' enum_binding { ',' enum_binding } '}' .

enum_binding = ident '=' expr .
```

## 10. Process Body

```
process_body =
    { process_block } .

process_block =
    chp_block
  | subcells_block
  | prs_block
  | env_block .

chp_block =
    CHP '{' { chp_top_decl } chp_body '}' .

chp_top_decl =
    PROCEDURE ident '(' formal_list ')' [ ':' type_expr ]
      '=' BEGIN chp_body END ';'
  | TASK ident '(' formal_list ')' [ ':' type_expr ]
      '=' BEGIN chp_body END ';' .

(* Task and procedure declarations must appear at the very top of a
   chp{} body, before any variable declarations or executable code.
   They cannot reference runtime variables from the enclosing scope;
   they can see ports, generic parameters, and module-level constants. *)

subcells_block =
    SUBCELLS '{' { subcells_stmt } '}' .

prs_block =
    PRS '{' prs_body '}' .

env_block =
    ENV '{' { named_env } '}' .

named_env =
    ident '{' { process_block } '}' .
```

## 11. Subcells Statements

```
subcells_stmt =
    VAR ident ':' CHANNEL '(' type_expr ')' [ SLACK expr ] ';'
  | VAR ident '[' ident ']' ':' CHANNEL '(' type_expr ')' ';'
  | VAR ident ':' type_expr '(' actual_list ')' '(' port_binding_list ')' ';'
  | VAR ident '[' expr ']' ':' type_expr '(' actual_list ')' '(' port_binding_list ')' ';'
  | VAR ident ':' NEW type_expr '(' port_binding_list ')' [ '.' ident '(' port_binding_list ')' ] ';'
  | VAR ident '[' expr ']' ':' NEW type_expr '(' port_binding_list ')' [ '.' ident '(' port_binding_list ')' ] ';'
  | elab_loop
  | elab_if
  | ident '=' ident ';' .

(* `var c[i] : channel(...)` declares element i of a channel array
   in elaboration-time loops, e.g.,
       <i : N : var c[i] : channel(bits[8]); >
   The complement form `var c : array [0..N-1] of channel(...)` declares
   the whole array in one go and is preferred when the array is dense. *)

(* The optional `.ident '(' port_binding_list ')'` tail enables inline
   generic instantiation: `var b : new Buf(8).T(c, d);`.  When present,
   the leading port_binding_list is reinterpreted as the actuals to
   the generic, and the second port_binding_list holds the actual
   port bindings.  Without the tail it is a plain new instance. *)

(* Slack follows FCSP semantics (see csp/doc/csp/csp.tex §Slack):
   for a channel with slack Σ, the difference between completed sends
   and completed receives must satisfy 0 ≤ cS - cR ≤ Σ.  When omitted,
   slack defaults to 1, matching cspc's cspbuild.scm.  Σ = 0 makes the
   channel slack-zero (fully synchronous rendezvous). *)

port_binding_list = port_binding { ',' port_binding } .

port_binding = expr | '{' expr_list '}' | '_' .

elab_loop =
    '<' ident ':' range ':' { subcells_stmt | chp_stmt } '>' .

elab_if =
    '[' expr '-' '>' { subcells_stmt | chp_stmt } ']' .
```

## 12. CHP Statements

```
chp_body = [ chp_stmt_seq ] .

chp_stmt_seq = chp_stmt { ';' chp_stmt } .

chp_par = chp_stmt { ',' chp_stmt } .

chp_stmt =
    var_decl
  | ghost_var_chp_decl
  | assign_stmt
  | ghost_assign_stmt
  | send_stmt
  | recv_stmt
  | SKIP
  | assert_stmt
  | print_stmt
  | selection
  | repetition
  | '(' chp_stmt_seq ')'
  | chp_elab_loop
  | chp_elab_par_loop .

var_decl =
    VAR ident_list ':' type_expr [ '=' expr ] .

ghost_var_chp_decl =
    GHOST VAR ident_list ':' type_expr [ '=' expr ] .

(* Constants may appear in CHP var blocks (VAR ... BEGIN ... END).
   The value must be a compile-time constant expression.
   Assignment to a constant is a semantic error. *)

assign_stmt =
    lvalue ':' '=' expr
  | lvalue compound_assign_op expr .

compound_assign_op =
    '+' '=' | '-' '=' | '*' '=' | '/' '=' | '%' '='
  | '&' '=' | '|' '=' | '^' '=' | '<' '<' '=' | '>' '>' '=' .

(* Compound assignment follows FCSP exactly (csp/doc/csp/csp.tex
   §Assignment by operation shorthands): the statement
     v Op= e
   is equivalent to
     v := v Op e
   with the caveat that v is notionally evaluated only once.  CHP-3
   lvalues are side-effect-free, so this is desugared at parse time
   (no distinct AST node is produced). *)

ghost_assign_stmt =
    GHOST lvalue ':' '=' expr .

send_stmt =
    expr '!' expr .

recv_stmt =
    expr '?' lvalue .

assert_stmt =
    ASSERT expr .

print_stmt =
    PRINT '(' expr ')' .

selection =
    '[' guard { ':' guard } ']' .

guard =
    expr ARROW chp_stmt_seq .

repetition =
    '*' '[' chp_body ']' .

chp_elab_loop =
    '<' ident ':' range ':' chp_body '>' .

chp_elab_par_loop =
    '<' ',' ident ':' range ':' chp_body '>' .
```

## 13. Expressions

```
expr = or_expr .

or_expr = xor_expr { '|' xor_expr } .

xor_expr = and_expr { '^' and_expr } .

and_expr = rel_expr { '&' rel_expr } .

rel_expr = add_expr [ rel_op add_expr ] .

rel_op = '=' | '#' | '<' | '>' | '<' '=' | '>' '=' .

add_expr = mul_expr { add_op mul_expr } .

add_op = '+' | '-' .

mul_expr = unary_expr { mul_op unary_expr } .

mul_op = '*' | DIV | MOD .

unary_expr =
    '+' unary_expr
  | '-' unary_expr
  | '~' unary_expr
  | exp_expr .

exp_expr = postfix_expr [ '*' '*' exp_expr ] .

postfix_expr = primary_expr { postfix_op } .

postfix_op =
    ':' ':' ident
  | '[' expr ']'
  | '{' expr ':' expr '}' .

primary_expr =
    integer_lit
  | hex_lit
  | TRUE
  | FALSE
  | string_lit
  | ident
  | ident '.' ident
  | ident '(' expr_list ')'
  | ident '.' ident '(' expr_list ')'
  | '#' expr
  | BITSIZE '(' type_expr ')'
  | BYTESIZE '(' type_expr ')'
  | FIRST '(' type_expr ')'
  | LAST '(' type_expr ')'
  | SUCC '(' expr ')'
  | PRED '(' expr ')'
  | ORD '(' expr ')'
  | VAL '(' expr ',' type_expr ')'
  | REP '(' expr ',' type_expr ')'
  | ABSTRACT '(' expr ')'
  | DECODE '(' expr ',' type_expr ')'
  | RECV '(' lvalue ')'                 (* receive expression *)
  | PEEK '(' lvalue ')'                 (* peek expression *)
  | '{' expr_list '}'
  | '(' expr ')'
  | reduce_loop .

reduce_loop =
    '<' '+' ident ':' range ':' expr '>'
  | '<' '*' ident ':' range ':' expr '>'
  | '<' '&' ident ':' range ':' expr '>'
  | '<' '|' ident ':' range ':' expr '>'
  | '<' '^' ident ':' range ':' expr '>' .

expr_list = [ expr { ',' expr } ] .
```

## 14. Lvalue

```
lvalue = ident { lvalue_suffix } .

lvalue_suffix =
    ':' ':' ident
  | '[' expr ']'
  | '{' expr ':' expr '}'
  | '.' ident .
```

## 15. Range

```
range = expr [ '..' expr ] .
```

When a single expression is given, the range is `0 .. expr-1`.

## 16. PRS Body

PRS body is consumed as an opaque string (brace-matched) and
passed to a separate PRS parser. The CAST-3 grammar does not
define PRS productions.

## 17. Reserved Words

```
abstract   array      as         assert     assume
begin      bits       bool       bytesize
channel    chp        const      decode
div        end        env        exports
external   false      first      from       function
generic    ghost      gray       guarantee
import     int        interface  invariant
last       mod        module     nat
of         onehot     ord
peek       pred       print      process    prs
record     recv       rep        represents reveal
sbits      set        skip       slack      subcells   succ
true       type       val        var
```

## 18. Operators (by precedence, low to high)

```
|                    bitwise/logical or
^                    bitwise/logical xor
&                    bitwise/logical and
= # < > <= >=       relational
+ -                  additive
* div mod            multiplicative
+ - ~ (unary)       unary
**                   exponentiation (right-associative)
:: [] {} .           postfix (field, array, bit-range, qualified)
```

## 19. Lexical Notes

- Identifiers: `[a-zA-Z_][a-zA-Z_0-9]*`
- Integer literals: decimal or `0x` hex
- String literals: double-quoted (in CHP) or single-quoted (in CAST-3 structural)
- `.ident` is lexed as a single `DOT_IDENT` token to avoid ambiguity with `..`
- `:=` is lexed as a single `ASSIGN` token
- `<:` is NOT a token — it is `'<' ':'` (two tokens), used in `type T <: ...`
- `**` is lexed as a single `EXP` token
- `::` is lexed as a single `DCOLON` token
- `<=`, `>=` are single tokens
- `->` is lexed as a single `ARROW` token
- `[]` inside selections is `'[' ']'` (two tokens, for nondeterministic selection)
- Comments: `(* ... *)` (nestable) and `// ... newline`
