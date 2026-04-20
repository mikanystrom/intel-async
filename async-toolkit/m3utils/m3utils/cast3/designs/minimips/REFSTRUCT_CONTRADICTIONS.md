# REFSTRUCT_CONTRADICTIONS.md

Contradictions between the manual (`cast3/doc/cast3-manual.tex`) and the
parser (`cast3/parse/ARM64_DARWIN/cast3fe`) found while updating
`REFERENCE_STRUCTURE.cast3`.

## 1. Derived interfaces with parameters

**Manual says** (BNF, line 3258-3261; examples at lines 1410, 1459):

    <derived_intf> ::= 'interface' <ident>
      '=' <qualified_name> '(' <actual_list> ')' ';'
      { <intf_decl> }
      'end' <ident> '.'

Example from manual:

    interface WordFIFO = FIFO(WordData, 4);
    end WordFIFO.

**Parser rejects** the `(` after the parent interface name. The grammar
rule is:

    derived_intf: T_INTERFACE T_IDENT '=' lvalue ';' decl_list T_END T_IDENT '.'

where `lvalue` is `ident | lvalue '.' ident | lvalue '[' expr ']' | ...`.
There is no production for `lvalue '(' actual_list ')'`.

**Consequence**: parameterized derived interfaces cannot be written.
`interface MipsArith = ArithOps(MipsTypes.wordsize); end MipsArith.`
fails at the `(`.

**Workaround applied**: replaced the derived interface with a plain
(non-parameterized) interface that manually re-declares the constants
and procedure signatures.

## 2. Field access on expression results (dot on non-lvalue)

**Manual says** (Blocks section, line 2865):

    op := unpack(instr, rtype_fields).op;

This accesses field `.op` on the result of `unpack(...)`.

**Parser rejects** the `.` because field access (`lvalue '.' T_IDENT`)
requires the left operand to be an `lvalue`, and `unpack(expr, expr)`
is an expression, not an lvalue.

**Consequence**: `unpack(x, T).field` cannot be written as a single
expression.

**Workaround applied**: introduced a temporary variable to hold the
unpack result, then accessed the field on the variable:

    var tmp_r : MipsTypes.rtype_fields;
    begin
      tmp_r := unpack(instr, MipsTypes.rtype_fields);
      op := tmp_r.op
    end;
