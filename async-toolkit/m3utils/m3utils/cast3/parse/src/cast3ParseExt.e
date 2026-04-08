%source cast3.t cast3.y
%import cast3LexExt cast3Parse
%module {
IMPORT Text, Fmt;

VAR
  result : TEXT := "";

PROCEDURE Q(s : TEXT) : TEXT =
  BEGIN
    RETURN "\"" & s & "\""
  END Q;

PROCEDURE Seq(a, b : TEXT) : TEXT =
  BEGIN
    IF Text.Empty(a) THEN RETURN b
    ELSIF Text.Empty(b) THEN RETURN a
    ELSE RETURN a & " " & b
    END
  END Seq;

PROCEDURE StripQuotes(s : TEXT) : TEXT =
  VAR len := Text.Length(s);
  BEGIN
    IF len >= 2 THEN RETURN Text.Sub(s, 1, len - 2)
    ELSE RETURN s
    END
  END StripQuotes;

PROCEDURE IntLit(src : TEXT) : TEXT =
  BEGIN
    RETURN "(int-lit " & src & ")"
  END IntLit;

PROCEDURE HexLit(src : TEXT) : TEXT =
  BEGIN
    RETURN "(hex-lit " & src & ")"
  END HexLit;

PROCEDURE ExpandIdentList(names, typeExpr, prefix, suffix : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0; c : CHAR;
  BEGIN
    FOR i := 0 TO len - 1 DO
      c := Text.GetChar(names, i);
      IF c = '\001' THEN
        r := Seq(r, "(" & prefix & " " & Text.Sub(names, start, i - start) & " " & typeExpr & suffix & ")");
        start := i + 1
      END
    END;
    r := Seq(r, "(" & prefix & " " & Text.Sub(names, start) & " " & typeExpr & suffix & ")");
    RETURN r
  END ExpandIdentList;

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

PROCEDURE ExpandVarDeclsInit(names, typeExpr, initExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0; c : CHAR;
  BEGIN
    FOR i := 0 TO len - 1 DO
      c := Text.GetChar(names, i);
      IF c = '\001' THEN
        r := Seq(r, "(var-decl-init " & Text.Sub(names, start, i - start) & " " & typeExpr & " " & initExpr & ")");
        start := i + 1
      END
    END;
    r := Seq(r, "(var-decl-init " & Text.Sub(names, start) & " " & typeExpr & " " & initExpr & ")");
    RETURN r
  END ExpandVarDeclsInit;

PROCEDURE CountSep(s : TEXT) : INTEGER =
  VAR cnt := 1; len := Text.Length(s);
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(s, i) = '\001' THEN INC(cnt) END
    END;
    RETURN cnt
  END CountSep;

}
%interface {
}
%public {
  scmResult : TEXT;
}

file: { val : TEXT; }
  x  {
    self.scmResult := "(cast3-file\n" & $1 & ")";
    result := self.scmResult
  }

top_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

top_level: { val : TEXT; }
  interface    { $$.val := $1 }
  module       { $$.val := $1 }
  generic_intf { $$.val := $1 }
  generic_mod  { $$.val := $1 }
  intf_inst    { $$.val := $1 }
  mod_extends  { $$.val := $1 }

(* ---- Interfaces ---- *)

interface_decl: { val : TEXT; }
  x  {
    $$.val := "  (interface " & Q($1) & "\n" & $2 & $3 & ")"
  }

import_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

intf_decl_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

intf_decl: { val : TEXT; }
  type        { $$.val := $1 }
  const       { $$.val := $1 }
  func        { $$.val := $1 }
  ext_func    { $$.val := $1 }
  assume      { $$.val := $1 }
  guarantee   { $$.val := $1 }
  invariant   { $$.val := $1 }
  ghost_var   { $$.val := $1 }
  reveal      { $$.val := $1 }

(* ---- Modules ---- *)

module_decl: { val : TEXT; }
  with_exports {
    $$.val := "  (module " & Q($1) & " (exports " & $2 & ")\n" & $3 & $4 & ")"
  }
  no_exports {
    $$.val := "  (module " & Q($1) & " (exports " & Q($1) & ")\n" & $2 & $3 & ")"
  }

module_body_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

module_body_item: { val : TEXT; }
  reveal { $$.val := $1 }
  const  { $$.val := $1 }
  type   { $$.val := $1 }
  func   { $$.val := $1 }

(* ---- Generics ---- *)

generic_interface_decl: { val : TEXT; }
  x  {
    $$.val := "  (generic-interface " & Q($1) & " (params " & $2 & ")\n" & $3 & $4 & ")"
  }

generic_module_decl: { val : TEXT; }
  with_exports {
    $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & $3 & ")\n" & $4 & $5 & ")"
  }
  no_exports {
    $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & Q($1) & ")\n" & $3 & $4 & ")"
  }

interface_inst: { val : TEXT; }
  x  {
    $$.val := "  (interface-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))"
  }

param_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

param: { val : TEXT; }
  intf { $$.val := "(param-interface " & Q($1) & ")" }
  nat  { $$.val := "(param-nat " & Q($1) & ")" }
  int  { $$.val := "(param-int " & Q($1) & ")" }
  bool { $$.val := "(param-bool " & Q($1) & ")" }
  func { $$.val := "(param-function " & Q($1) & " (formals " & $2 & ") " & $3 & ")" }

actual_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

actual: { val : TEXT; }
  x  { $$.val := $1 }

(* ---- Extends ---- *)

module_extends: { val : TEXT; }
  x  {
    $$.val := "  (module-extends " & Q($1) & " " & Q($2) & "\n" & $3 & ")"
  }

extends_body_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

extends_body_item: { val : TEXT; }
  replace   { $$.val := $1 }
  elab_loop { $$.val := $1 }
  elab_if   { $$.val := $1 }

replace_stmt: { val : TEXT; }
  x  { $$.val := "(replace " & Q($1) & " " & $2 & ")" }

(* ---- Imports ---- *)

import_stmt: { val : TEXT; }
  import  { $$.val := $1 }
  from    { $$.val := "    (from-import " & Q($1) & " " & Q($2) & ")" }
  from_as { $$.val := "    (from-import-as " & Q($1) & " " & Q($2) & " " & Q($3) & ")" }

import_ident_list: { val : TEXT; }
  simple { $$.val := "    (import " & Q($1) & ")" }
  as     { $$.val := "    (import-as " & Q($1) & " " & Q($2) & ")" }
  multi  { $$.val := $1 & "\n    (import " & Q($2) & ")" }

(* ---- Declarations ---- *)

type_decl: { val : TEXT; }
  def    { $$.val := "    (type-def " & Q($1) & " " & $2 & ")" }
  opaque { $$.val := "    (type-opaque " & Q($1) & " " & $2 & ")" }

const_decl: { val : TEXT; }
  x  { $$.val := "    (const-def " & Q($1) & " " & $2 & ")" }

func_decl: { val : TEXT; }
  x  { $$.val := "    (func-def " & Q($1) & " (formals " & $2 & ") " & $3 & " " & $4 & ")" }

external_func_decl: { val : TEXT; }
  x  { $$.val := "    (func-external " & Q($1) & " (formals " & $2 & ") " & $3 & ")" }

assume_decl: { val : TEXT; }
  x  { $$.val := "    (assume " & Q($1) & " " & $2 & ")" }

guarantee_decl: { val : TEXT; }
  x  { $$.val := "    (guarantee " & Q($1) & " " & $2 & ")" }

invariant_decl: { val : TEXT; }
  x  { $$.val := "    (invariant " & Q($1) & " " & $2 & ")" }

ghost_var_decl: { val : TEXT; }
  x  { $$.val := "    (ghost-var " & Q($1) & " " & $2 & ")" }

(* ---- Reveal ---- *)

reveal_stmt: { val : TEXT; }
  type_eq     { $$.val := "    (reveal " & Q($1) & " " & $2 & ")" }
  type_opaque { $$.val := "    (reveal-partial " & Q($1) & " " & $2 & ")" }
  process     { $$.val := "    (reveal " & Q($1) & " (process\n" & $2 & "))" }

(* ---- Formals ---- *)

formal_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

formal: { val : TEXT; }
  x  {
    $$.val := ExpandIdentList($1, $3, "formal", " " & $2)
  }

direction: { val : TEXT; }
  input  { $$.val := "-" }
  output { $$.val := "+" }
  inout  { $$.val := "+-" }
  none   { $$.val := "" }

ident_list: { val : TEXT; }
  single { $$.val := Q($1) }
  cons   { $$.val := $1 & "\001" & Q($2) }

(* ---- Type Expressions ---- *)

type_expr: { val : TEXT; }
  nat_sugar    { $$.val := "(nat-sugar-type " & $1 & ")" }
  nat_range    { $$.val := "(nat-type " & $1 & " " & $2 & ")" }
  int_sugar    { $$.val := "(int-sugar-type " & $1 & ")" }
  int_range    { $$.val := "(int-type " & $1 & " " & $2 & ")" }
  bits         { $$.val := "(bits-type " & $1 & ")" }
  sbits        { $$.val := "(sbits-type " & $1 & ")" }
  bool         { $$.val := "(bool-type)" }
  int_unb      { $$.val := "(int-unbounded)" }
  nat_unb      { $$.val := "(nat-unbounded)" }
  process      { $$.val := "(process-type\n" & $1 & ")" }
  record       { $$.val := "(record-type\n" & $1 & ")" }
  enum         { $$.val := "(enum-type " & $1 & ")" }
  set          { $$.val := "(set-type " & $1 & ")" }
  array        { $$.val := "(array-type " & $1 & " " & $2 & " " & $3 & ")" }
  channel      { $$.val := "(channel-type " & $1 & ")" }
  represents   { $$.val := "(represents-type " & $1 & " " & $2 & ")" }
  branded      { $$.val := "(branded-type " & $1 & ")" }
  named        { $$.val := "(named-type " & Q($1) & ")" }
  qualified    { $$.val := "(qualified-type " & Q($1) & " " & Q($2) & ")" }

port_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n" & $2 }

port_decl: { val : TEXT; }
  x  {
    $$.val := ExpandIdentList($1, $3, "port", " " & $2)
  }

field_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n" & $2 }

field_decl: { val : TEXT; }
  x  {
    $$.val := ExpandIdentList($1, $2, "field", "")
  }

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

(* ---- Process Body ---- *)

process_body: { val : TEXT; }
  x  { $$.val := $1 }

process_block_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

process_block: { val : TEXT; }
  chp      { $$.val := $1 }
  subcells { $$.val := $1 }
  prs      { $$.val := $1 }
  env      { $$.val := $1 }

chp_block: { val : TEXT; }
  x  { $$.val := "      (chp\n        " & $1 & ")" }

subcells_block: { val : TEXT; }
  x  { $$.val := "      (subcells\n" & $1 & ")" }

prs_block: { val : TEXT; }
  x  { $$.val := "      (prs " & Q($1) & ")" }

env_block: { val : TEXT; }
  x  { $$.val := "      (env " & $1 & ")" }

named_env_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

named_env: { val : TEXT; }
  x  { $$.val := "(named-env " & Q($1) & " " & $2 & ")" }

prs_body: { val : TEXT; }
  x  { $$.val := $1 }

prs_tokens: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

prs_token: { val : TEXT; }
  ident     { $$.val := $1 }
  integer   { $$.val := $1 }
  hex       { $$.val := $1 }
  string    { $$.val := $1 }
  arrow     { $$.val := "->" }
  assign    { $$.val := ":=" }
  plus      { $$.val := "+" }
  minus     { $$.val := "-" }
  tilde     { $$.val := "~" }
  amp       { $$.val := "&" }
  pipe      { $$.val := "|" }
  caret     { $$.val := "^" }
  lparen    { $$.val := "(" }
  rparen    { $$.val := ")" }
  lbracket  { $$.val := "[" }
  rbracket  { $$.val := "]" }
  semi      { $$.val := ";" }
  colon     { $$.val := ":" }
  comma     { $$.val := "," }
  lt        { $$.val := "<" }
  gt        { $$.val := ">" }
  eq        { $$.val := "=" }
  hash      { $$.val := "#" }
  star      { $$.val := "*" }
  bang      { $$.val := "!" }
  quest     { $$.val := "?" }
  dot       { $$.val := "." }
  dot_ident { $$.val := $1 }

(* ---- Subcells Statements ---- *)

subcells_stmt_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

subcells_stmt: { val : TEXT; }
  chan_decl   { $$.val := "        (chan-decl " & Q($1) & " " & $2 & ")" }
  instance    {
    $$.val := "        (instance " & Q($1) & "\n          " & $2 & "\n          (actuals " & $3 & ")\n          (bindings " & $4 & "))"
  }
  array_inst  {
    $$.val := "        (instance-array " & Q($1) & " " & $2 & " " & $3 & "\n          (actuals " & $4 & ")\n          (bindings " & $5 & "))"
  }
  elab_loop   { $$.val := $1 }
  elab_if     { $$.val := $1 }
  alias       { $$.val := "        (alias " & Q($1) & " " & Q($2) & ")" }

port_binding_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

port_binding: { val : TEXT; }
  expr     { $$.val := $1 }
  set      { $$.val := "(set " & $1 & ")" }

elab_loop: { val : TEXT; }
  x  { $$.val := "(elab-loop " & Q($1) & " " & $2 & " " & $3 & ")" }

elab_loop_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

elab_loop_item: { val : TEXT; }
  subcell { $$.val := $1 }
  replace { $$.val := $1 }
  chp     { $$.val := $1 }

elab_if: { val : TEXT; }
  x  { $$.val := "(elab-if " & $1 & " " & $2 & ")" }

elab_if_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

elab_if_item: { val : TEXT; }
  subcell { $$.val := $1 }
  replace { $$.val := $1 }
  chp     { $$.val := $1 }

(* ---- CHP Statements ---- *)

chp_body: { val : TEXT; cnt : INTEGER; }
  empty { $$.val := "(skip)"; $$.cnt := 1 }
  yes   { $$.val := $1; $$.cnt := $1.cnt }

chp_stmt_seq: { val : TEXT; cnt : INTEGER; }
  single {
    $$.val := $1; $$.cnt := 1
  }
  cons   {
    (* Wrap multiple sequential statements in (seq ...) *)
    IF $1.cnt = 1 THEN
      $$.val := "(seq " & $1 & " " & $2 & ")";
    ELSE
      (* $1 is already a (seq ...), extend it *)
      (* Strip trailing ) and append *)
      VAR s := $1;
          len := Text.Length(s);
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
  cons {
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
  var_decl {
    $$.val := ExpandVarDecls($1, $2);
    $$.cnt := 1
  }
  var_decl_init {
    $$.val := ExpandVarDeclsInit($1, $2, $3);
    $$.cnt := 1
  }
  ghost_var_decl {
    $$.val := ExpandIdentList($1, $2, "ghost-var-decl", "");
    $$.cnt := 1
  }
  ghost_var_decl_init {
    $$.val := ExpandIdentList($1, $2, "ghost-var-decl-init", " " & $3);
    $$.cnt := 1
  }
  lval_action {
    CASE $2.cnt OF
    | 1 => $$.val := "(assign " & $1 & " " & $2 & ")"
    | 2 => $$.val := "(send " & $1 & " " & $2 & ")"
    | 3 => $$.val := "(recv " & $1 & " " & $2 & ")"
    ELSE <* ASSERT FALSE *>
    END;
    $$.cnt := 1
  }
  ghost_assign {
    $$.val := "(ghost-assign " & $1 & " " & $2 & ")";
    $$.cnt := 1
  }
  skip {
    $$.val := "(skip)";
    $$.cnt := 1
  }
  assert {
    $$.val := "(assert " & $1 & ")";
    $$.cnt := 1
  }
  print {
    $$.val := "(print " & $1 & ")";
    $$.cnt := 1
  }
  sel {
    $$.val := "(sel\n" & $1 & ")";
    $$.cnt := 1
  }
  loop {
    $$.val := "(loop\n" & $1 & ")";
    $$.cnt := 1
  }
  paren {
    $$.val := $1;
    $$.cnt := 1
  }
  elab_loop {
    $$.val := $1;
    $$.cnt := 1
  }
  elab_par_loop {
    $$.val := $1;
    $$.cnt := 1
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
    IF $2.cnt > 1 THEN
      $$.val := "                (guard " & $1 & "\n                  " & $2 & ")"
    ELSE
      $$.val := "                (guard " & $1 & "\n                  " & $2 & ")"
    END
  }

chp_elab_loop: { val : TEXT; cnt : INTEGER; }
  x  {
    $$.val := "(elab-loop " & Q($1) & " " & $2 & " " & $3 & ")"
  }

chp_elab_par_loop: { val : TEXT; cnt : INTEGER; }
  x  {
    $$.val := "(elab-par-loop " & Q($1) & " " & $2 & " " & $3 & ")"
  }

(* ---- Expressions ---- *)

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
  pos    { $$.val := "(pos " & $1 & ")" }
  neg    { $$.val := "(neg " & $1 & ")" }
  not    { $$.val := "(not " & $1 & ")" }

exp_expr: { val : TEXT; }
  single { $$.val := $1 }
  exp    { $$.val := "(exp " & $1 & " " & $2 & ")" }

postfix_expr: { val : TEXT; }
  single   { $$.val := $1 }
  lvalue   { $$.val := $1 }

primary_expr: { val : TEXT; }
  integer    { $$.val := IntLit($1) }
  hex        { $$.val := HexLit($1) }
  true       { $$.val := "(bool-lit true)" }
  false      { $$.val := "(bool-lit false)" }
  string_lit { $$.val := "(string-lit " & $1 & ")" }
  qualified  { $$.val := "(qualified " & Q($1) & " " & Q($2) & ")" }
  call       { $$.val := "(call " & Q($1) & " " & $2 & ")" }
  qual_call  { $$.val := "(call-qualified " & Q($1) & " " & Q($2) & " " & $3 & ")" }
  probe      { $$.val := "(probe " & $1 & ")" }
  bitsize    { $$.val := "(bitsize " & $1 & ")" }
  bytesize   { $$.val := "(bytesize " & $1 & ")" }
  first      { $$.val := "(first " & $1 & ")" }
  last       { $$.val := "(last " & $1 & ")" }
  succ       { $$.val := "(succ " & $1 & ")" }
  pred       { $$.val := "(pred " & $1 & ")" }
  ord        { $$.val := "(ord " & $1 & ")" }
  val        { $$.val := "(val " & $1 & " " & $2 & ")" }
  rep        { $$.val := "(rep " & $1 & " " & $2 & ")" }
  abstract   { $$.val := "(abstract " & $1 & ")" }
  decode     { $$.val := "(decode " & $1 & " " & $2 & ")" }
  anon_array { $$.val := "(anon-array " & $1 & ")" }
  paren      { $$.val := $1 }
  reduce_add { $$.val := "(reduce-add " & Q($1) & " " & $2 & " " & $3 & ")" }
  reduce_mul { $$.val := "(reduce-mul " & Q($1) & " " & $2 & " " & $3 & ")" }
  reduce_and { $$.val := "(reduce-and " & Q($1) & " " & $2 & " " & $3 & ")" }
  reduce_or  { $$.val := "(reduce-or " & Q($1) & " " & $2 & " " & $3 & ")" }
  reduce_xor { $$.val := "(reduce-xor " & Q($1) & " " & $2 & " " & $3 & ")" }

expr_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

(* ---- Lvalue ---- *)

lvalue: { val : TEXT; }
  ident     { $$.val := "(ident " & Q($1) & ")" }
  dcolon    { $$.val := "(field-access " & $1 & " " & Q($2) & ")" }
  array     { $$.val := "(array-access " & $1 & " " & $2 & ")" }
  bitrange  { $$.val := "(bit-range " & $1 & " " & $2 & " " & $3 & ")" }

(* ---- Range ---- *)

range: { val : TEXT; }
  range { $$.val := "(range " & $1 & " " & $2 & ")" }
  sugar { $$.val := "(range (int-lit 0) (sub " & $1 & " (int-lit 1)))" }
