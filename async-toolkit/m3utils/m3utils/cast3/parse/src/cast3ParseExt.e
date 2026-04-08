%source cast3.t cast3.y
%import cast3LexExt cast3Parse
%module {
IMPORT Text;

PROCEDURE Q(s : TEXT) : TEXT =
  BEGIN
    RETURN "\"" & s & "\""
  END Q;

PROCEDURE StripQuotes(s : TEXT) : TEXT =
  VAR len := Text.Length(s);
  BEGIN
    IF len >= 2 THEN RETURN Text.Sub(s, 1, len - 2)
    ELSE RETURN s
    END
  END StripQuotes;

PROCEDURE Seq(a, b : TEXT) : TEXT =
  BEGIN
    IF Text.Empty(a) THEN RETURN b
    ELSIF Text.Empty(b) THEN RETURN a
    ELSE RETURN a & " " & b
    END
  END Seq;

PROCEDURE NlSeq(a, b : TEXT) : TEXT =
  BEGIN
    IF Text.Empty(a) THEN RETURN b
    ELSIF Text.Empty(b) THEN RETURN a
    ELSE RETURN a & "\n" & b
    END
  END NlSeq;

PROCEDURE ExpandPorts(names, dir, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0; c : CHAR;
  BEGIN
    FOR i := 0 TO len - 1 DO
      c := Text.GetChar(names, i);
      IF c = '\001' THEN
        r := Seq(r, "(port " & Text.Sub(names, start, i - start) & " " & dir & " " & typeExpr & ")");
        start := i + 1
      END
    END;
    r := Seq(r, "(port " & Text.Sub(names, start) & " " & dir & " " & typeExpr & ")");
    RETURN r
  END ExpandPorts;

PROCEDURE ExpandFields(names, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0; c : CHAR;
  BEGIN
    FOR i := 0 TO len - 1 DO
      c := Text.GetChar(names, i);
      IF c = '\001' THEN
        r := Seq(r, "(field " & Text.Sub(names, start, i - start) & " " & typeExpr & ")");
        start := i + 1
      END
    END;
    r := Seq(r, "(field " & Text.Sub(names, start) & " " & typeExpr & ")");
    RETURN r
  END ExpandFields;

PROCEDURE ExpandFormals(names, dir, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0; c : CHAR;
  BEGIN
    FOR i := 0 TO len - 1 DO
      c := Text.GetChar(names, i);
      IF c = '\001' THEN
        r := Seq(r, "(formal " & Text.Sub(names, start, i - start) & " " & dir & " " & typeExpr & ")");
        start := i + 1
      END
    END;
    r := Seq(r, "(formal " & Text.Sub(names, start) & " " & dir & " " & typeExpr & ")");
    RETURN r
  END ExpandFormals;

PROCEDURE ExpandVarDecls(names, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0; c : CHAR;
  BEGIN
    FOR i := 0 TO len - 1 DO
      c := Text.GetChar(names, i);
      IF c = '\001' THEN
        r := Seq(r, "(var-decl " & Text.Sub(names, start, i - start) & " " & typeExpr & ")");
        start := i + 1
      END
    END;
    r := Seq(r, "(var-decl " & Text.Sub(names, start) & " " & typeExpr & ")");
    RETURN r
  END ExpandVarDecls;

PROCEDURE PrsJoin(prev, tok : TEXT) : TEXT =
  VAR plen := Text.Length(prev); lastch : CHAR;
  BEGIN
    IF Text.Empty(prev) THEN RETURN tok END;
    lastch := Text.GetChar(prev, plen - 1);
    (* no space after ~ *)
    IF lastch = '~' THEN RETURN prev & tok END;
    (* no space before +/- when preceded by letter *)
    IF (Text.Equal(tok, "+") OR Text.Equal(tok, "-")) AND
       ((lastch >= 'a' AND lastch <= 'z') OR
        (lastch >= 'A' AND lastch <= 'Z') OR
        (lastch >= '0' AND lastch <= '9') OR
        lastch = '_') THEN
      RETURN prev & tok
    END;
    (* newline after rule-ending +/- when next token starts new rule *)
    IF (lastch = '+' OR lastch = '-') AND
       Text.Length(tok) > 0 AND
       ((Text.GetChar(tok, 0) >= 'A' AND Text.GetChar(tok, 0) <= 'Z') OR
        (Text.GetChar(tok, 0) >= 'a' AND Text.GetChar(tok, 0) <= 'z') OR
        Text.GetChar(tok, 0) = '~') THEN
      RETURN prev & "\\n" & tok
    END;
    RETURN prev & " " & tok
  END PrsJoin;

PROCEDURE MakeExports(name, exports : TEXT) : TEXT =
  BEGIN
    IF Text.Empty(exports) THEN
      RETURN "(exports " & Q(name) & ")"
    ELSE
      RETURN "(exports " & exports & ")"
    END
  END MakeExports;

}
%interface {
}
%public {
  scmResult : TEXT;
}

file: { val : TEXT; }
  x  {
    self.scmResult := "(cast3-file\n" & $1 & ")";
  }

top_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

top_level: { val : TEXT; }
  interface {
    $$.val := "  (interface " & Q($1) & "\n" & $2 & ")"
  }
  module {
    $$.val := "  (module " & Q($1) & " (exports " & Q($1) & ")\n" & $2 & ")"
  }
  module_exp {
    (* $1=name, $2=ident_list(exports), $3=decl_list *)
    $$.val := "  (module " & Q($1) & " (exports " & $2 & ")\n" & $3 & ")"
  }
  generic_intf {
    $$.val := "  (generic-interface " & Q($1) & " (params " & $2 & ")\n" & $3 & ")"
  }
  generic_mod {
    $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & Q($1) & ")\n" & $3 & ")"
  }
  generic_mod_exp {
    (* $1=name, $2=param_list, $3=ident_list(exports), $4=decl_list *)
    $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & $3 & ")\n" & $4 & ")"
  }
  intf_inst {
    $$.val := "  (interface-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))"
  }
  mod_extends {
    (* $1=name, $2=parent, $3=extends_body *)
    $$.val := "  (module-extends " & Q($1) & " " & Q($2) & "\n" & $3 & ")"
  }

extends_body: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

extends_item: { val : TEXT; }
  replace { $$.val := "    (replace " & Q($1) & " " & $2 & ")" }

decl_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

decl: { val : TEXT; }
  import      { $$.val := $1 }
  type_def    { $$.val := "    (type-def " & Q($1) & " " & $2 & ")" }
  type_opaque { $$.val := "    (type-opaque " & Q($1) & " " & $2 & ")" }
  type_branded { $$.val := "    (type-branded " & Q($1) & " " & $2 & ")" }
  const       { $$.val := "    (const-def " & Q($1) & " " & $2 & ")" }
  reveal_proc { $$.val := "    (reveal " & Q($1) & " (process\n" & $2 & "))" }
  assume      {
    (* $1=T_IDENT, $2=T_STRING_LIT *)
    $$.val := "    (assume " & Q($1) & " " & $2 & ")"
  }
  guarantee   {
    $$.val := "    (guarantee " & Q($1) & " " & $2 & ")"
  }
  ext_func    {
    (* $1=T_IDENT, $2=formal_list, $3=type_expr *)
    $$.val := "    (func-external " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")"
  }

formal_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

formal: { val : TEXT; }
  x  { $$.val := ExpandFormals($1, $2, $3) }

process_block_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

process_block: { val : TEXT; }
  chp      { $$.val := "      (chp\n        " & $1 & ")" }
  subcells { $$.val := "      (subcells\n" & $1 & ")" }
  prs      { $$.val := "      (prs " & Q($1) & ")" }

prs_items: { val : TEXT; }
  empty { $$.val := "" }
  ident { $$.val := PrsJoin($1, $2) }
  arrow { $$.val := PrsJoin($1, "->") }
  amp   { $$.val := PrsJoin($1, "&") }
  pipe  { $$.val := PrsJoin($1, "|") }
  tilde { $$.val := PrsJoin($1, "~") }
  plus  { $$.val := PrsJoin($1, "+") }
  minus { $$.val := PrsJoin($1, "-") }

subcells_stmt_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

subcells_stmt: { val : TEXT; }
  chan_decl {
    (* $1=T_IDENT, $2=type_expr *)
    $$.val := "        (chan-decl " & Q($1) & " " & $2 & ")"
  }
  instance {
    (* $1=T_IDENT, $2=type_expr, $3=actual_list, $4=port_binding_list *)
    $$.val := "        (instance " & Q($1) & "\n          " & $2 & "\n          (actuals " & $3 & ")\n          (bindings " & $4 & "))"
  }
  array_inst {
    (* $1=T_IDENT, $2=T_IDENT(index var), $3=type_expr, $4=actual_list, $5=port_binding_list *)
    $$.val := "        (instance " & Q($1) & "\n          " & $3 & "\n          (actuals " & $4 & ")\n          (bindings " & $5 & "))"
  }
  elab_loop {
    (* $1=T_IDENT, $2=range, $3=elab_body *)
    $$.val := "        (elab-loop " & Q($1) & " " & $2 & "\n" & $3 & ")"
  }

elab_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := NlSeq($1, $2) }

port_binding_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

port_binding: { val : TEXT; }
  x  { $$.val := $1 }

import_ident_list: { val : TEXT; }
  simple { $$.val := "    (import " & Q($1) & ")" }
  multi  { $$.val := $1 & "\n    (import " & Q($2) & ")" }

param_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

param: { val : TEXT; }
  nat  { $$.val := "(param-nat " & Q($1) & ")" }
  int  { $$.val := "(param-int " & Q($1) & ")" }
  bool { $$.val := "(param-bool " & Q($1) & ")" }
  intf { $$.val := "(param-interface " & Q($1) & ")" }

actual_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

actual: { val : TEXT; }
  x  { $$.val := $1 }

type_expr: { val : TEXT; }
  nat_sugar  { $$.val := "(nat-sugar-type " & $1 & ")" }
  nat_range  { $$.val := "(nat-type " & $1 & " " & $2 & ")" }
  bits       { $$.val := "(bits-type " & $1 & ")" }
  sbits      { $$.val := "(sbits-type " & $1 & ")" }
  bool       { $$.val := "(bool-type)" }
  process    {
    IF Text.Empty($1) THEN $$.val := "(process-type)"
    ELSE $$.val := "(process-type\n        " & $1 & ")"
    END
  }
  record     { $$.val := "(record-type\n        " & $1 & ")" }
  channel    { $$.val := "(channel-type " & $1 & ")" }
  enum       { $$.val := "(enum-type " & $1 & ")" }
  set        { $$.val := "(set-type " & $1 & ")" }
  array      { $$.val := "(array-type " & $1 & " " & $2 & " " & $3 & ")" }
  represents { $$.val := "(represents-type " & $1 & " " & $2 & ")" }
  int_unb    { $$.val := "(int-unbounded)" }
  nat_unb    { $$.val := "(nat-unbounded)" }
  int_sugar  { $$.val := "(int-sugar-type " & $1 & ")" }
  int_range  { $$.val := "(int-type " & $1 & " " & $2 & ")" }
  named      { $$.val := "(named-type " & Q($1) & ")" }
  qualified  { $$.val := "(qualified-type " & Q($1) & " " & Q($2) & ")" }

port_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n        " & $2 }

port_decl: { val : TEXT; }
  x  { $$.val := ExpandPorts($1, $2, $3) }

ident_list: { val : TEXT; }
  single { $$.val := Q($1) }
  cons   { $$.val := $1 & "\001" & Q($2) }

direction: { val : TEXT; }
  input  { $$.val := "-" }
  output { $$.val := "+" }
  inout  { $$.val := "+-" }
  none   { $$.val := "" }

field_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n        " & $2 }
  trail  { $$.val := $1 }

field_decl: { val : TEXT; }
  x  { $$.val := ExpandFields($1, $2) }

enum_list: { val : TEXT; }
  single { $$.val := Q($1) }
  cons   { $$.val := $1 & " " & Q($2) }

encoding: { val : TEXT; }
  onehot   { $$.val := "(encoding-named \"onehot\")" }
  ord      { $$.val := "(encoding-named \"ord\")" }
  gray     { $$.val := "(encoding-named \"gray\")" }
  explicit { $$.val := "(encoding-explicit " & $1 & ")" }

enum_binding_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

enum_binding: { val : TEXT; }
  x  { $$.val := "(" & Q($1) & " " & $2 & ")" }

chp_body: { val : TEXT; cnt : INTEGER; }
  empty { $$.val := "(skip)"; $$.cnt := 1 }
  yes   { $$.val := $1; $$.cnt := $1.cnt }

chp_stmt_seq: { val : TEXT; cnt : INTEGER; }
  single {
    $$.val := $1; $$.cnt := 1
  }
  seq {
    IF $1.cnt = 1 THEN
      $$.val := "(seq " & $1 & " " & $2 & ")";
    ELSE
      VAR s := $1; len := Text.Length(s);
      BEGIN
        $$.val := Text.Sub(s, 0, len - 1) & " " & $2 & ")";
      END;
    END;
    $$.cnt := $1.cnt + 1
  }

chp_par_group: { val : TEXT; cnt : INTEGER; }
  single {
    $$.val := $1; $$.cnt := 1
  }
  par {
    IF $1.cnt = 1 THEN
      $$.val := "(par " & $1 & " " & $2 & ")";
    ELSE
      VAR s := $1; len := Text.Length(s);
      BEGIN
        $$.val := Text.Sub(s, 0, len - 1) & " " & $2 & ")";
      END;
    END;
    $$.cnt := $1.cnt + 1
  }

chp_atomic: { val : TEXT; cnt : INTEGER; }
  lval_action {
    CASE $2.cnt OF
    | 1 => $$.val := "(assign " & $1 & " " & $2 & ")"
    | 2 => $$.val := "(send " & $1 & " " & $2 & ")"
    | 3 => $$.val := "(recv " & $1 & " " & $2 & ")"
    ELSE <* ASSERT FALSE *>
    END;
    $$.cnt := 1
  }
  skip {
    $$.val := "(skip)"; $$.cnt := 1
  }
  assert {
    $$.val := "(assert " & $1 & ")"; $$.cnt := 1
  }
  print {
    $$.val := "(print " & $1 & ")"; $$.cnt := 1
  }
  sel {
    $$.val := "(sel\n" & $1 & ")"; $$.cnt := 1
  }
  loop {
    $$.val := "(loop\n          " & $1 & ")"; $$.cnt := 1
  }
  paren {
    $$.val := $1; $$.cnt := 1
  }
  var_decl {
    $$.val := ExpandVarDecls($1, $2); $$.cnt := 1
  }
  var_decl_init {
    $$.val := "(var-decl-init " & $1 & " " & $2 & " " & $3 & ")"; $$.cnt := 1
  }
  ghost_var_decl {
    $$.val := "(ghost-var-decl " & $1 & " " & $2 & ")"; $$.cnt := 1
  }
  ghost_var_decl_init {
    $$.val := "(ghost-var-decl-init " & $1 & " " & $2 & " " & $3 & ")"; $$.cnt := 1
  }
  ghost_assign {
    $$.val := "(ghost-assign " & $1 & " " & $2 & ")"; $$.cnt := 1
  }

chp_lval_suffix: { val : TEXT; cnt : INTEGER; }
  assign { $$.val := $1; $$.cnt := 1 }
  send   { $$.val := $1; $$.cnt := 2 }
  recv   { $$.val := $1; $$.cnt := 3 }

guard_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n" & $2 }

guard: { val : TEXT; }
  x  {
    $$.val := "                (guard " & $1 & "\n                  " & $2 & ")"
  }

expr: { val : TEXT; }
  x  { $$.val := $1 }

or_expr: { val : TEXT; }
  single { $$.val := $1 }
  or     { $$.val := "(or " & $1 & " " & $2 & ")" }

xor_expr: { val : TEXT; }
  single { $$.val := $1 }
  xor    { $$.val := "(xor " & $1 & " " & $2 & ")" }

and_expr: { val : TEXT; }
  single { $$.val := $1 }
  and    { $$.val := "(and " & $1 & " " & $2 & ")" }

rel_expr: { val : TEXT; }
  single { $$.val := $1 }
  eq     { $$.val := "(eq " & $1 & " " & $2 & ")" }
  ne     { $$.val := "(ne " & $1 & " " & $2 & ")" }
  lt     { $$.val := "(lt " & $1 & " " & $2 & ")" }
  gt     { $$.val := "(gt " & $1 & " " & $2 & ")" }
  le     { $$.val := "(le " & $1 & " " & $2 & ")" }
  ge     { $$.val := "(ge " & $1 & " " & $2 & ")" }

shift_expr: { val : TEXT; }
  single { $$.val := $1 }
  lshift { $$.val := "(lshift " & $1 & " " & $2 & ")" }
  rshift { $$.val := "(rshift " & $1 & " " & $2 & ")" }

add_expr: { val : TEXT; }
  single { $$.val := $1 }
  add    { $$.val := "(add " & $1 & " " & $2 & ")" }
  sub    { $$.val := "(sub " & $1 & " " & $2 & ")" }

mul_expr: { val : TEXT; }
  single { $$.val := $1 }
  mul    { $$.val := "(mul " & $1 & " " & $2 & ")" }
  div    { $$.val := "(div " & $1 & " " & $2 & ")" }
  mod    { $$.val := "(mod " & $1 & " " & $2 & ")" }

unary_expr: { val : TEXT; }
  single { $$.val := $1 }
  neg    { $$.val := "(neg " & $1 & ")" }
  not    { $$.val := "(not " & $1 & ")" }

exp_expr: { val : TEXT; }
  single { $$.val := $1 }
  exp    { $$.val := "(exp " & $1 & " " & $2 & ")" }

postfix_expr: { val : TEXT; }
  single { $$.val := $1 }
  lvalue { $$.val := $1 }

primary_expr: { val : TEXT; }
  integer    { $$.val := "(int-lit " & $1 & ")" }
  hex        { $$.val := "(hex-lit " & $1 & ")" }
  true       { $$.val := "(bool-lit true)" }
  false      { $$.val := "(bool-lit false)" }
  string_lit { $$.val := "(string-lit " & $1 & ")" }
  qualified  { $$.val := "(qualified " & Q($1) & " " & Q($2) & ")" }
  call       { $$.val := "(call " & Q($1) & " " & $2 & ")" }
  qual_call  { $$.val := "(call-qualified " & Q($1) & " " & Q($2) & " " & $3 & ")" }
  probe      { $$.val := "(probe " & $1 & ")" }
  paren      { $$.val := $1 }
  anon_array {
    IF Text.Empty($1) THEN $$.val := "(anon-array)"
    ELSE $$.val := "(anon-array " & $1 & ")"
    END
  }
  ord        { $$.val := "(ord " & $1 & ")" }
  val        { $$.val := "(val " & $1 & " " & $2 & ")" }
  rep        { $$.val := "(rep " & $1 & " " & $2 & ")" }
  abstract   { $$.val := "(abstract " & $1 & ")" }

expr_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

lvalue: { val : TEXT; }
  ident    { $$.val := "(ident " & Q($1) & ")" }
  dcolon   { $$.val := "(field-access " & $1 & " " & Q($2) & ")" }
  array    { $$.val := "(array-access " & $1 & " " & $2 & ")" }
  bitrange { $$.val := "(bit-range " & $1 & " " & $2 & " " & $3 & ")" }

range: { val : TEXT; }
  range { $$.val := "(range " & $1 & " " & $2 & ")" }
  sugar { $$.val := "(range (int-lit 0) (sub " & $1 & " (int-lit 1)))" }
