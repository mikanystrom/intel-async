%source cast3.t cast3.y
%import cast3LexExt cast3Parse
%module {
IMPORT Text, Word;
IMPORT Atom, SchemeObject, SchemePair, SchemeInt, SchemeString, SchemeBoolean, Mpz;
FROM SchemeUtils IMPORT Cons, List1, List2, List3, List4, List5, List6, First;

PROCEDURE Sym(name : TEXT) : SchemeObject.T =
  BEGIN RETURN Atom.FromText(name) END Sym;

PROCEDURE Append(a, b : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF a = NIL THEN RETURN b END;
    VAR pair := NARROW(a, SchemePair.T);
    BEGIN RETURN Cons(pair.first, Append(pair.rest, b)) END
  END Append;

PROCEDURE MpzToScheme(m : Mpz.T) : SchemeObject.T =
  BEGIN RETURN SchemeInt.MpzToScheme(m) END MpzToScheme;

PROCEDURE ParseDec(s : TEXT) : SchemeObject.T =
  BEGIN RETURN MpzToScheme(Mpz.InitScan(s, 10)) END ParseDec;

PROCEDURE ParseHex(s : TEXT) : SchemeObject.T =
  BEGIN RETURN MpzToScheme(Mpz.InitScan(Text.Sub(s, 2), 16)) END ParseHex;

PROCEDURE ParseBin(s : TEXT) : SchemeObject.T =
  BEGIN RETURN MpzToScheme(Mpz.InitScan(Text.Sub(s, 2), 2)) END ParseBin;

PROCEDURE ParseOct(s : TEXT) : SchemeObject.T =
  BEGIN RETURN MpzToScheme(Mpz.InitScan(Text.Sub(s, 2), 8)) END ParseOct;

PROCEDURE ParseBased(s : TEXT) : SchemeObject.T =
  VAR len := Text.Length(s); base := 0; i := 0;
  BEGIN
    WHILE i < len AND Text.GetChar(s, i) # '_' DO
      base := base * 10 + ORD(Text.GetChar(s, i)) - ORD('0');
      INC(i)
    END;
    IF base < 2 THEN base := 10 END;
    IF base > 36 THEN base := 36 END;
    RETURN MpzToScheme(Mpz.InitScan(Text.Sub(s, i + 1), base))
  END ParseBased;

PROCEDURE TryGetInt(x : SchemeObject.T; VAR val : INTEGER) : BOOLEAN =
  BEGIN
    IF SchemeInt.IsInt(x) THEN
      val := SchemeInt.ToInteger(x);
      RETURN TRUE
    END;
    RETURN FALSE
  END TryGetInt;

PROCEDURE CeilingLog2(n : INTEGER) : INTEGER =
  VAR k := 0; p := 1;
  BEGIN
    IF n <= 1 THEN RETURN 0 END;
    WHILE p < n DO p := p * 2; INC(k) END;
    RETURN k
  END CeilingLog2;

PROCEDURE SignedWidth(lo, hi : INTEGER) : INTEGER =
  VAR bitsLo, bitsHi : INTEGER;
  BEGIN
    IF lo >= 0 THEN bitsLo := CeilingLog2(lo + 1) + 1
    ELSIF lo = -1 THEN bitsLo := 1
    ELSE bitsLo := CeilingLog2(-lo) + 1 END;
    IF hi >= 0 THEN bitsHi := CeilingLog2(hi + 1) + 1
    ELSIF hi = -1 THEN bitsHi := 1
    ELSE bitsHi := CeilingLog2(-hi) + 1 END;
    RETURN MAX(1, MAX(bitsLo, bitsHi))
  END SignedWidth;

PROCEDURE MakeFormals(names, dir, typeExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(List4(Sym("formal"), pair.first, dir, typeExpr),
                  MakeFormals(pair.rest, dir, typeExpr))
    END
  END MakeFormals;

PROCEDURE MakeFormalDefaults(names, dir, typeExpr, defaultExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(List5(Sym("formal"), pair.first, dir, typeExpr, defaultExpr),
                  MakeFormalDefaults(pair.rest, dir, typeExpr, defaultExpr))
    END
  END MakeFormalDefaults;

PROCEDURE MakeFields(names, typeExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(List3(Sym("field"), pair.first, typeExpr),
                  MakeFields(pair.rest, typeExpr))
    END
  END MakeFields;

PROCEDURE MakeFieldInits(names, typeExpr, initExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(List4(Sym("field"), pair.first, typeExpr, initExpr),
                  MakeFieldInits(pair.rest, typeExpr, initExpr))
    END
  END MakeFieldInits;

PROCEDURE MakeVarDecls(names, typeExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(
        List2(Sym("var1"),
              List4(Sym("decl1"), List2(Sym("id"), pair.first),
                    typeExpr, Sym("none"))),
        MakeVarDecls(pair.rest, typeExpr))
    END
  END MakeVarDecls;

PROCEDURE MakeVarDeclInits(names, typeExpr, initExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
        nm := pair.first;
    BEGIN
      RETURN Cons(
        List2(Sym("var1"),
              List4(Sym("decl1"), List2(Sym("id"), nm),
                    typeExpr, Sym("none"))),
        Cons(List3(Sym("assign"), List2(Sym("id"), nm), initExpr),
             MakeVarDeclInits(pair.rest, typeExpr, initExpr)))
    END
  END MakeVarDeclInits;

PROCEDURE MakeVarInfers(names, initExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(List3(Sym("var-decl-infer"), pair.first, initExpr),
                  MakeVarInfers(pair.rest, initExpr))
    END
  END MakeVarInfers;

PROCEDURE MakeGhostVarDeclInits(names, typeExpr, initExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(List4(Sym("ghost-var-decl-init"), pair.first, typeExpr, initExpr),
                  MakeGhostVarDeclInits(pair.rest, typeExpr, initExpr))
    END
  END MakeGhostVarDeclInits;

PROCEDURE MakeGhostVarInfers(names, initExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(List3(Sym("ghost-var-decl-infer"), pair.first, initExpr),
                  MakeGhostVarInfers(pair.rest, initExpr))
    END
  END MakeGhostVarInfers;

PROCEDURE MakeGhostVarDecls(names, typeExpr : SchemeObject.T) : SchemeObject.T =
  BEGIN
    IF names = NIL THEN RETURN NIL END;
    VAR pair := NARROW(names, SchemePair.T);
    BEGIN
      RETURN Cons(List3(Sym("ghost-var-decl"), pair.first, typeExpr),
                  MakeGhostVarDecls(pair.rest, typeExpr))
    END
  END MakeGhostVarDecls;

PROCEDURE StripQuotes(s : TEXT) : TEXT =
  VAR len := Text.Length(s);
  BEGIN
    IF len >= 2 AND Text.GetChar(s, 0) = '"'
       AND Text.GetChar(s, len - 1) = '"' THEN
      RETURN Text.Sub(s, 1, len - 2)
    END;
    RETURN s
  END StripQuotes;

PROCEDURE PrsJoin(prev, tok : TEXT) : TEXT =
  VAR plen := Text.Length(prev); lastch, tokch : CHAR;
  BEGIN
    IF Text.Empty(prev) THEN RETURN tok END;
    lastch := Text.GetChar(prev, plen - 1);
    tokch := Text.GetChar(tok, 0);
    IF lastch = '~' THEN RETURN prev & tok END;
    IF lastch = '<' AND (tokch = '&' OR tokch = '|') THEN RETURN prev & tok END;
    IF Text.Equal(tok, "[") THEN RETURN prev & tok END;
    IF lastch = '[' THEN RETURN prev & tok END;
    IF Text.Equal(tok, "]") THEN RETURN prev & tok END;
    IF (Text.Equal(tok, "+") OR Text.Equal(tok, "-")) AND
       ((lastch >= 'a' AND lastch <= 'z') OR (lastch >= 'A' AND lastch <= 'Z') OR
        (lastch >= '0' AND lastch <= '9') OR lastch = '_' OR lastch = ']') THEN
      RETURN prev & tok END;
    IF (lastch = '+' OR lastch = '-') AND
       (tokch = '<' OR tokch = '~' OR
        (tokch >= 'A' AND tokch <= 'Z') OR (tokch >= 'a' AND tokch <= 'z')) THEN
      RETURN prev & "\\n" & tok END;
    RETURN prev & " " & tok
  END PrsJoin;

<*UNUSED*> PROCEDURE SuppressWord() = BEGIN EVAL Word.Plus(0, 0) END SuppressWord;
}
%interface { IMPORT SchemeObject; }
%public { astResult : SchemeObject.T; }

file: { val : SchemeObject.T; }
  x  { self.astResult := Cons(Sym("cast3-file"), $1) }

top_list: { val : SchemeObject.T; }
  empty { $$.val := NIL }
  cons  { $$.val := Append($1, List1($2)) }

top_level: { val : SchemeObject.T; }
  interface     {
    IF NOT Text.Equal($1, $4) THEN self.getLex().error("end name " & $4 & " does not match interface " & $1) END;
    VAR name := Sym($1);
    BEGIN
      IF $2 = NIL THEN
        $$.val := Cons(Sym("interface"), Cons(name, $3))
      ELSE
        $$.val := Cons(Sym("generic-interface"),
                       Cons(name, Cons(Cons(Sym("params"), $2), $3)))
      END
    END
  }
  module        {
    IF NOT Text.Equal($1, $5) THEN self.getLex().error("end name " & $5 & " does not match module " & $1) END;
    VAR name := Sym($1);
        exports : SchemeObject.T;
    BEGIN
      IF $2 = NIL THEN exports := List1(name)
      ELSE exports := $2 END;
      IF $4 = NIL THEN
        $$.val := Cons(Sym("module"),
                       Cons(name, Cons(Cons(Sym("exports"), exports), $3)))
      ELSE
        $$.val := Cons(Sym("module"),
                       Cons(name, Cons(Cons(Sym("exports"), exports),
                            Append($3, List1(List2(Sym("module-body"), $4))))))
      END
    END
  }
  derived_intf  {
    IF NOT Text.Equal($1, $4) THEN self.getLex().error("end name " & $4 & " does not match interface " & $1) END;
    $$.val := Cons(Sym("interface-inst"), Cons(Sym($1), Cons($2, $3)))
  }

opt_params: { val : SchemeObject.T; }
  empty  { $$.val := NIL }
  params { $$.val := $1 }

opt_exports: { val : SchemeObject.T; }
  empty   { $$.val := NIL }
  exports { $$.val := $1 }

export_list: { val : SchemeObject.T; }
  single { $$.val := List1($1) }
  cons   { $$.val := Append($1, List1($2)) }

elab_if_body: { val : SchemeObject.T; }
  single { $$.val := List1($1) }
  cons   { $$.val := Append($1, List1($2)) }

decl_list: { val : SchemeObject.T; }
  empty { $$.val := NIL }
  cons  { $$.val := Append($1, $2) }

decl: { val : SchemeObject.T; }
  import      { $$.val := $1 }
  from_import { $$.val := List1(Cons(Sym("from-import"), Cons($1, $2))) }
  type_def    { $$.val := List1(List3(Sym("type-def"), Sym($1), $2)) }
  type_proc_def {
    $$.val := List1(List3(Sym("reveal"), Sym($1),
      Cons(Sym("process"), Cons(Cons(Sym("process-type"), $2), $3))))
  }
  type_opaque { $$.val := List1(List3(Sym("type-opaque"), Sym($1), $2)) }
  const       { $$.val := List1(List3(Sym("const-def"), Sym($1), $2)) }
  const_typed { $$.val := List1(List4(Sym("const-def"), Sym($1), $3, $2)) }
  var_decl    { $$.val := MakeVarDecls($1, $2) }
  var_decl_init { $$.val := MakeVarDeclInits($1, $2, $3) }
  reveal_proc { $$.val := List1(List3(Sym("reveal"), $1,
                  Cons(Sym("process"), $2))) }
  reveal_proc_ports {
    $$.val := List1(List3(Sym("reveal"), $1,
      Cons(Sym("process"), Cons(Cons(Sym("process-type"), $2), $3))))
  }
  reveal_type    { $$.val := List1(List3(Sym("reveal"), $1, $2)) }
  reveal_partial { $$.val := List1(List3(Sym("reveal-partial"), $1, $2)) }
  reveal_ext_proc { $$.val := List1(List3(Sym("reveal-ext-proc"), $1,
                      List3(Sym("binding"), Sym($2), SchemeString.FromText(StripQuotes($3))))) }
  assume_expr     { $$.val := List1(List3(Sym("assume"), Sym($1), $2)) }
  guarantee_expr  { $$.val := List1(List3(Sym("guarantee"), Sym($1), $2)) }
  invariant_expr  { $$.val := List1(List3(Sym("invariant"), Sym($1), $2)) }
  ghost_var   { $$.val := List1(List3(Sym("ghost-var"), Sym($1), $2)) }
  ext_proc    { $$.val := List1(List4(Sym("func-external"), Sym($1),
                  Cons(Sym("formals"), $2), $3)) }
  proc_sig    { $$.val := List1(List4(Sym("func-forward"), Sym($1),
                  Cons(Sym("formals"), $2), $3)) }
  proc_def    { $$.val := List1(List5(Sym("func-def"), Sym($1),
                  Cons(Sym("formals"), $2), $3, $4)) }
  task_sig    { $$.val := List1(List4(Sym("task-forward"), Sym($1),
                  Cons(Sym("formals"), $2), $3)) }
  task_def    { $$.val := List1(List5(Sym("task-def"), Sym($1),
                  Cons(Sym("formals"), $2), $3, $4)) }
  ext_proc_bind { $$.val := List1(List5(Sym("func-external"), Sym($1),
                    Cons(Sym("formals"), $2), $3,
                    List3(Sym("binding"), Sym($4), SchemeString.FromText(StripQuotes($5))))) }

opt_return_type: { val : SchemeObject.T; }
  empty { $$.val := List1(Sym("void-type")) }
  typed { $$.val := $1 }

proc_body: { val : SchemeObject.T; }
  block_named { $$.val := $1 }
  var_block  { $$.val := Cons(Sym("sequence"), Append($1, List1($2))) }

func_body: { val : SchemeObject.T; }
  chp    { $$.val := $1 }

opt_func_body: { val : SchemeObject.T; }
  empty  { $$.val := NIL }
  body   { $$.val := $1 }

import_list: { val : SchemeObject.T; }
  single { $$.val := $1 }
  cons   { $$.val := Append($1, $2) }

import_item: { val : SchemeObject.T; }
  plain   { $$.val := List1(List2(Sym("import"), $1)) }
  renamed { $$.val := List1(List3(Sym("import-as"), $1, Sym($2))) }

from_import_names: { val : SchemeObject.T; }
  single { $$.val := List1($1) }
  multi  { $$.val := Append($1, List1($2)) }

from_import_name: { val : SchemeObject.T; }
  plain   { $$.val := Sym($1) }
  renamed { $$.val := List3(Sym("as"), Sym($1), Sym($2)) }

formal_list: { val : SchemeObject.T; }
  empty      { $$.val := NIL }
  single     { $$.val := $1 }
  semi_cons  { $$.val := Append($1, $2) }

formal: { val : SchemeObject.T; }
  dir_before_ident { $$.val := MakeFormals($2, $1, $3) }
  dir_before_ident_default { $$.val := MakeFormalDefaults($2, $1, $3, $4) }

process_block_list: { val : SchemeObject.T; }
  empty { $$.val := NIL }
  cons  { $$.val := Append($1, List1($2)) }

process_block: { val : SchemeObject.T; }
  chp      { $$.val := Cons(Sym("chp"), Append($1, List1($2))) }
  subcells { $$.val := Cons(Sym("subcells"), $1) }
  prs      { $$.val := List2(Sym("prs"), SchemeString.FromText($1)) }
  env      { $$.val := Cons(Sym("env"), $1) }

named_env_list: { val : SchemeObject.T; }
  empty { $$.val := NIL }
  cons  { $$.val := Append($1, List1($2)) }

named_env: { val : SchemeObject.T; }
  x  { $$.val := Cons(Sym("named-env"), Cons(Sym($1), $2)) }

prs_items: { val : TEXT; }
  empty    { $$.val := "" }
  ident    { $$.val := PrsJoin($1, $2) }
  integer  { $$.val := PrsJoin($1, $2) }
  arrow    { $$.val := PrsJoin($1, "->") }
  amp      { $$.val := PrsJoin($1, "&") }
  pipe     { $$.val := PrsJoin($1, "|") }
  tilde    { $$.val := PrsJoin($1, "~") }
  plus     { $$.val := PrsJoin($1, "+") }
  minus    { $$.val := PrsJoin($1, "-") }
  colon    { $$.val := PrsJoin($1, ":") }
  langle   { $$.val := PrsJoin($1, "<") }
  rangle   { $$.val := PrsJoin($1, ">") }
  lbracket { $$.val := PrsJoin($1, "[") }
  rbracket { $$.val := PrsJoin($1, "]") }
  lparen   { $$.val := PrsJoin($1, "(") }
  rparen   { $$.val := PrsJoin($1, ")") }
  semi     { $$.val := PrsJoin($1, ";") }
  comma    { $$.val := PrsJoin($1, ",") }
  caret    { $$.val := PrsJoin($1, "^") }
  hash     { $$.val := PrsJoin($1, "#") }

subcells_stmt_list: { val : SchemeObject.T; }
  empty { $$.val := NIL }
  cons  { $$.val := Append($1, List1($2)) }

subcells_stmt: { val : SchemeObject.T; }
  chan_decl {
    $$.val := List3(Sym("chan-decl"), Sym($1), List2(Sym("slack"), $2))
  }
  chan_array_decl {
    $$.val := List4(Sym("chan-array-decl"), Sym($1), Sym($2), List2(Sym("slack"), $3))
  }
  new_instance {
    $$.val := List3(Sym("instance"), Sym($1), $2)
  }
  new_array_inst {
    $$.val := List4(Sym("instance"), Sym($1), Sym($2), $3)
  }
  typed_decl {
    $$.val := List3(Sym("var-decl"), Sym($1), $2)
  }
  elab_loop  { $$.val := Cons(Sym("elab-loop"), Cons(Sym($1), Cons($2, $3))) }
  elab_if    { $$.val := Cons(Sym("elab-if"), Cons($1, $2)) }

elab_body: { val : SchemeObject.T; }
  single { $$.val := List1($1) }
  cons   { $$.val := Append($1, List1($2)) }

param_list: { val : SchemeObject.T; }
  empty      { $$.val := NIL }
  single     { $$.val := List1($1) }
  semi_cons  { $$.val := Append($1, List1($2)) }

param: { val : SchemeObject.T; }
  nat  { $$.val := List2(Sym("param-nat"), Sym($1)) }
  int  { $$.val := List2(Sym("param-int"), Sym($1)) }
  bool { $$.val := List2(Sym("param-bool"), Sym($1)) }
  intf { $$.val := List2(Sym("param-interface"), Sym($1)) }
  enum { $$.val := List2(Sym("param-enum"), Sym($1)) }
  nat_bounded { $$.val := List4(Sym("param-nat-bounded"), Sym($1), $2, $3) }
  int_bounded { $$.val := List4(Sym("param-int-bounded"), Sym($1), $2, $3) }

actual_list: { val : SchemeObject.T; }
  single { $$.val := List1($1) }
  cons   { $$.val := Append($1, List1($2)) }

actual: { val : SchemeObject.T; }
  x      { $$.val := $1 }
  named  { $$.val := List3(Sym("named-actual"), Sym($1), $2) }
  mapped { $$.val := List3(Sym("port-map"), Sym($1), $2) }

type_expr: { val : SchemeObject.T; }
  nat_sugar  {
    VAR w : INTEGER; BEGIN
      IF TryGetInt($1, w) AND w >= 1 AND w <= 62 THEN
        $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.False(),
                        $1, List2(SchemeInt.Zero, SchemeInt.FromI(Word.Shift(1, w) - 1)))
      ELSE
        $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.False(),
                        $1, NIL)
      END
    END
  }
  nat_range  {
    VAR loVal, hiVal : INTEGER; BEGIN
      IF TryGetInt($1, loVal) AND TryGetInt($2, hiVal) THEN
        $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.False(),
                        SchemeInt.FromI(CeilingLog2(hiVal + 1)),
                        List2($1, $2))
      ELSE
        $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.False(),
                        NIL, List2($1, $2))
      END
    END
  }
  bits       { $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.False(), $1, NIL) }
  sbits      { $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.True(), $1, NIL) }
  bool       { $$.val := List2(Sym("boolean"), SchemeBoolean.False()) }
  int_unb    { $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.True(), NIL, NIL) }
  nat_unb    { $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.False(), NIL, NIL) }
  int_sugar  {
    VAR w : INTEGER; BEGIN
      IF TryGetInt($1, w) AND w >= 2 AND w <= 62 THEN
        VAR half := Word.Shift(1, w - 1); BEGIN
          $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.True(),
                          $1, List2(SchemeInt.FromI(-half), SchemeInt.FromI(half - 1)))
        END
      ELSE
        $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.True(),
                        $1, NIL)
      END
    END
  }
  int_range  {
    VAR loVal, hiVal : INTEGER; BEGIN
      IF TryGetInt($1, loVal) AND TryGetInt($2, hiVal) THEN
        $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.True(),
                        SchemeInt.FromI(SignedWidth(loVal, hiVal)),
                        List2($1, $2))
      ELSE
        $$.val := List5(Sym("integer"), SchemeBoolean.False(), SchemeBoolean.True(),
                        NIL, List2($1, $2))
      END
    END
  }
  process    {
    IF $1 = NIL THEN $$.val := List1(Sym("process-type"))
    ELSE $$.val := Cons(Sym("process-type"), $1) END
  }
  record_end   { $$.val := Cons(Sym("record-type"), $1) }
  record_empty { $$.val := List1(Sym("record-type")) }
  channel      { $$.val := List2(Sym("channel-type"), $1) }
  enum       { $$.val := Cons(Sym("enum-type"), $1) }
  enum_empty { $$.val := List1(Sym("enum-type")) }
  string_type { $$.val := List2(Sym("string"), SchemeBoolean.False()) }
  option     { $$.val := List2(Sym("option-type"), $1) }
  map        { $$.val := List3(Sym("map-type"), $1, $2) }
  seq        { $$.val := List2(Sym("seq-type"), $1) }
  set        { $$.val := List2(Sym("set-type"), $1) }
  ghost_option { $$.val := List2(Sym("option-type"), $1) }
  ghost_map    { $$.val := List3(Sym("map-type"), $1, $2) }
  ghost_seq    { $$.val := List2(Sym("seq-type"), $1) }
  ghost_set    { $$.val := List2(Sym("set-type"), $1) }
  array      { $$.val := List3(Sym("array"), $1, $2) }
  open_array { $$.val := List2(Sym("open-array-type"), $1) }
  subrange   { $$.val := List3(Sym("subrange-type"), $1, $2) }
  represents { $$.val := List3(Sym("represents-type"), $1, $2) }
  port_type  { $$.val := List2(Sym("port-type"), $1) }
  shared_type { $$.val := List2(Sym("shared-type"), $1) }
  nil_type   { $$.val := List1(Sym("nil-type")) }
  named_type { $$.val := $1 }
  inst_type  { $$.val := List3(Sym("instantiated-type"), $1, Cons(Sym("actuals"), $2)) }
  inst_type_empty { $$.val := List3(Sym("instantiated-type"), $1, List1(Sym("actuals"))) }
  inst_qual_type { $$.val := List4(Sym("inst-type"), $1, Cons(Sym("actuals"), $2), Sym($3)) }
  inst_qual_call {
    $$.val := List3(Sym("instantiated-type"),
                    List4(Sym("inst-type"), $1, Cons(Sym("actuals"), $2), Sym($3)),
                    Cons(Sym("actuals"), $4))
  }

port_list: { val : SchemeObject.T; }
  empty  { $$.val := NIL }
  single { $$.val := List1($1) }
  cons   { $$.val := Append($1, List1($2)) }

port_decl: { val : SchemeObject.T; }
  port_binding {
    VAR ty : SchemeObject.T := $3;
        inner : SchemeObject.T := ty;
        tag : TEXT := "port";
    BEGIN
      IF ty # NIL AND ISTYPE(ty, SchemePair.T) THEN
        VAR tpair := NARROW(ty, SchemePair.T);
        BEGIN
          IF tpair.first = Sym("port-type") THEN
            inner := NARROW(tpair.rest, SchemePair.T).first
          ELSIF tpair.first = Sym("shared-type") THEN
            inner := NARROW(tpair.rest, SchemePair.T).first;
            tag := "strap-port"
          END
        END
      END;
      IF Text.Equal(tag, "strap-port") THEN
        $$.val := List4(Sym(tag), Sym($2), Sym("-"), inner)
      ELSE
        $$.val := List4(Sym(tag), Sym($2), $1, inner)
      END
    END
  }

ident_list: { val : SchemeObject.T; }
  single { $$.val := List1(Sym($1)) }
  cons   { $$.val := Append($1, List1(Sym($2))) }

port_direction: { val : SchemeObject.T; }
  port_input   { $$.val := Sym("-") }
  port_output  { $$.val := Sym("+") }
  port_inout   { $$.val := Sym("+-") }

formal_direction: { val : SchemeObject.T; }
  formal_input   { $$.val := Sym("-") }
  formal_output  { $$.val := Sym("+") }
  formal_var     { $$.val := Sym("+-") }

field_list: { val : SchemeObject.T; }
  single { $$.val := $1 }
  cons   { $$.val := Append($1, $2) }
  trail  { $$.val := $1 }

field_decl: { val : SchemeObject.T; }
  x     { $$.val := MakeFields($1, $2) }
  init  { $$.val := MakeFieldInits($1, $2, $3) }

enum_list: { val : SchemeObject.T; }
  single   { $$.val := List1(Sym($1)) }
  cons     { $$.val := Append($1, List1(Sym($2))) }
  q_single { $$.val := List1(Sym($1 & "." & $2)) }
  q_cons   { $$.val := Append($1, List1(Sym($2 & "." & $3))) }

encoding: { val : SchemeObject.T; }
  named    { $$.val := List2(Sym("encoding-named"), Sym($1)) }
  explicit { $$.val := Cons(Sym("encoding-explicit"), $1) }

enum_binding_list: { val : SchemeObject.T; }
  single { $$.val := List1($1) }
  cons   { $$.val := Append($1, List1($2)) }

enum_binding: { val : SchemeObject.T; }
  int_val     { $$.val := List2(Sym($1), ParseDec($2)) }
  hex_val     { $$.val := List2(Sym($1), ParseHex($2)) }
  based_val   { $$.val := List2(Sym($1), ParseBased($2)) }
  q_int_val   { $$.val := List2(List2(Sym($1), Sym($2)), ParseDec($3)) }
  q_hex_val   { $$.val := List2(List2(Sym($1), Sym($2)), ParseHex($3)) }
  q_based_val { $$.val := List2(List2(Sym($1), Sym($2)), ParseBased($3)) }

chp_top_decls: { val : SchemeObject.T; }
  empty { $$.val := NIL }
  cons  { $$.val := Append($1, List1($2)) }

chp_top_decl: { val : SchemeObject.T; }
  proc_def { $$.val := List5(Sym("chp-proc-def"), Sym($1), Cons(Sym("formals"), $2), $3, $4) }
  proc_var_def { $$.val := List5(Sym("chp-proc-def"), Sym($1), Cons(Sym("formals"), $2), $3,
                   Cons(Sym("sequence"), Append($4, List1($5)))) }
  task_def { $$.val := List5(Sym("chp-task-def"), Sym($1), Cons(Sym("formals"), $2), $3, $4) }
  task_var_def { $$.val := List5(Sym("chp-task-def"), Sym($1), Cons(Sym("formals"), $2), $3,
                   Cons(Sym("sequence"), Append($4, List1($5)))) }
  type_def { $$.val := List3(Sym("type-def"), Sym($1), $2) }
  const_def { $$.val := List3(Sym("const-def"), Sym($1), $2) }
  const_typed_def { $$.val := List4(Sym("const-def"), Sym($1), $3, $2) }

chp_body: { val : SchemeObject.T; cnt : INTEGER; }
  empty { $$.val := Sym("skip"); $$.cnt := 1 }
  yes   { $$.val := $1; $$.cnt := $1.cnt }

chp_stmt_seq: { val : SchemeObject.T; cnt : INTEGER; }
  single { $$.val := $1; $$.cnt := 1 }
  seq {
    IF $1.cnt = 1 THEN
      $$.val := List3(Sym("sequence"), $1, $2)
    ELSE
      $$.val := Append($1, List1($2))
    END;
    $$.cnt := $1.cnt + 1
  }

chp_par_group: { val : SchemeObject.T; cnt : INTEGER; }
  single { $$.val := $1; $$.cnt := 1 }
  par {
    IF $1.cnt = 1 THEN
      $$.val := List3(Sym("parallel"), $1, $2)
    ELSE
      $$.val := Append($1, List1($2))
    END;
    $$.cnt := $1.cnt + 1
  }

chp_atomic: { val : SchemeObject.T; cnt : INTEGER; }
  lval_action {
    CASE $2.cnt OF
    | 1  => $$.val := List3(Sym("assign"), $1, $2)
    | 2  => $$.val := List3(Sym("send"), $1, $2)
    | 3  => $$.val := List3(Sym("recv"), $1, $2)
    | 4  => $$.val := List2(Sym("post-inc"), $1)
    | 5  => $$.val := List2(Sym("post-dec"), $1)
    | 6  => $$.val := List3(Sym("assign"), $1, List3(Sym("+"),  $1, $2))
    | 7  => $$.val := List3(Sym("assign"), $1, List3(Sym("-"),  $1, $2))
    | 8  => $$.val := List3(Sym("assign"), $1, List3(Sym("*"),  $1, $2))
    | 9  => $$.val := List3(Sym("assign"), $1, List3(Sym("/"),  $1, $2))
    | 10 => $$.val := List3(Sym("assign"), $1, List3(Sym("%"),  $1, $2))
    | 11 => $$.val := List3(Sym("assign"), $1, List3(Sym("&"),  $1, $2))
    | 12 => $$.val := List3(Sym("assign"), $1, List3(Sym("|"),  $1, $2))
    | 13 => $$.val := List3(Sym("assign"), $1, List3(Sym("^"),  $1, $2))
    | 14 => $$.val := List3(Sym("assign"), $1, List3(Sym("<<"), $1, $2))
    | 15 => $$.val := List3(Sym("assign"), $1, List3(Sym(">>"), $1, $2))
    | 16 => $$.val := List2(Sym("recv-discard"), $1)
    | 17 => $$.val := Cons(Sym("apply"), Cons($1, $2))
    | 18 => $$.val := List2(Sym("send"), $1)
    ELSE <* ASSERT FALSE *> END;
    $$.cnt := 1
  }
  discard_assign    { $$.val := List3(Sym("assign"), List2(Sym("id"), Sym("_")), $1); $$.cnt := 1 }
  skip              { $$.val := Sym("skip"); $$.cnt := 1 }
  assert_paren      { $$.val := List2(Sym("eval"), List3(Sym("apply"), List2(Sym("id"), Sym("assert")), $1)); $$.cnt := 1 }
  assert_msg        { $$.val := List2(Sym("eval"), List4(Sym("apply"), List2(Sym("id"), Sym("assert")), $1, $2)); $$.cnt := 1 }
  abort             { $$.val := List2(Sym("eval"), List2(Sym("apply"), List2(Sym("id"), Sym("abort")))); $$.cnt := 1 }
  pragma            { $$.val := List3(Sym("pragma"), Sym($1), $2); $$.cnt := 1 }
  print             { $$.val := List2(Sym("eval"), List3(Sym("apply"), List2(Sym("id"), Sym("print")), $1)); $$.cnt := 1 }
  sel               { IF $1.cnt = 2 THEN $$.val := Cons(Sym("if"), $1) ELSE $$.val := Cons(Sym("nondet-if"), $1) END; $$.cnt := 1 }
  simple_if         { $$.val := Cons(Sym("if"), Append($1, List1(List2(Sym("else"), Sym("skip"))))); $$.cnt := 1 }
  loop              { $$.val := List2(Sym("do"), List2(SchemeBoolean.True(), $1)); $$.cnt := 1 }
  loop_guarded      { IF $1.cnt = 1 THEN $$.val := Cons(Sym("nondet-do"), $1) ELSE $$.val := Cons(Sym("do"), $1) END; $$.cnt := 1 }
  paren             { $$.val := $1; $$.cnt := 1 }
  ghost_var_decl    { $$.val := Cons(Sym("ghost-var-decl"), Append($1, List1($2))); $$.cnt := 1 }
  ghost_var_decl_init { $$.val := List4(Sym("ghost-var-decl-init"), First($1), $2, $3); $$.cnt := 1 }
  ghost_assign      { $$.val := List3(Sym("ghost-assign"), $1, $2); $$.cnt := 1 }
  chp_elab_loop     { $$.val := List4(Sym("sequential-loop"), Sym($1), $2, $3); $$.cnt := 1 }
  chp_elab_par_loop { $$.val := List4(Sym("parallel-loop"), Sym($1), $2, $3); $$.cnt := 1 }
  chp_block         { $$.val := $1; $$.cnt := 1 }
  chp_var_block     { $$.val := Cons(Sym("sequence"), Append($1, List1($2))); $$.cnt := 1 }

chp_lval_suffix: { val : SchemeObject.T; cnt : INTEGER; }
  assign        { $$.val := $1; $$.cnt := 1 }
  send          { $$.val := $1; $$.cnt := 2 }
  send_nil      { $$.val := NIL; $$.cnt := 18 }
  recv          { $$.val := $1; $$.cnt := 3 }
  recv_discard  { $$.val := NIL; $$.cnt := 16 }
  recv_wildcard { $$.val := NIL; $$.cnt := 16 }
  inc           { $$.val := NIL; $$.cnt := 4 }
  dec           { $$.val := NIL; $$.cnt := 5 }
  plus_assign   { $$.val := $1; $$.cnt := 6 }
  minus_assign  { $$.val := $1; $$.cnt := 7 }
  mul_assign    { $$.val := $1; $$.cnt := 8 }
  div_assign    { $$.val := $1; $$.cnt := 9 }
  mod_assign    { $$.val := $1; $$.cnt := 10 }
  and_assign    { $$.val := $1; $$.cnt := 11 }
  or_assign     { $$.val := $1; $$.cnt := 12 }
  xor_assign    { $$.val := $1; $$.cnt := 13 }
  lshift_assign { $$.val := $1; $$.cnt := 14 }
  rshift_assign { $$.val := $1; $$.cnt := 15 }
  call          { $$.val := $1; $$.cnt := 17 }

var_block_items: { val : SchemeObject.T; }
  single { $$.val := $1 }
  cons   { $$.val := Append($1, $2) }

var_block_item: { val : SchemeObject.T; }
  plain        { $$.val := MakeVarDecls($1, $2) }
  init         { $$.val := MakeVarDeclInits($1, $2, $3) }
  with_var     { $$.val := MakeVarDecls($1, $2) }
  with_var_init { $$.val := MakeVarDeclInits($1, $2, $3) }
  infer         { $$.val := MakeVarInfers($1, $2) }
  with_var_infer { $$.val := MakeVarInfers($1, $2) }
  ghost         { $$.val := MakeGhostVarDecls($1, $2) }
  ghost_init    { $$.val := MakeGhostVarDeclInits($1, $2, $3) }
  ghost_infer   { $$.val := MakeGhostVarInfers($1, $2) }
  const_decl    { $$.val := List1(List3(Sym("const"), List2(Sym("id"), Sym($1)), $2)) }
  const_typed_decl { $$.val := List1(List4(Sym("const"), List2(Sym("id"), Sym($1)), $3, $2)) }
  type_def      { $$.val := List1(List3(Sym("type-def"), Sym($1), $2)) }
  proc_def      { $$.val := List1(List5(Sym("func-def"), Sym($1), Cons(Sym("formals"), $2), $3, $4)) }
  proc_var_def  { $$.val := List1(List5(Sym("func-def"), Sym($1), Cons(Sym("formals"), $2), $3,
                    Cons(Sym("sequence"), Append($4, List1($5))))) }
  task_def      { $$.val := List1(List5(Sym("task-def"), Sym($1), Cons(Sym("formals"), $2), $3, $4)) }
  task_var_def  { $$.val := List1(List5(Sym("task-def"), Sym($1), Cons(Sym("formals"), $2), $3,
                    Cons(Sym("sequence"), Append($4, List1($5))))) }

guard_list: { val : SchemeObject.T; cnt : INTEGER; }
  single      { $$.val := List1($1); $$.cnt := 0 }
  nondet_cons {
    IF $1.cnt = 2 THEN
      self.getLex().error("mixed deterministic ([]) and nondeterministic (:) guards in the same selection")
    END;
    $$.val := Append($1, List1($2)); $$.cnt := 1
  }
  det_cons    {
    IF $1.cnt = 1 THEN
      self.getLex().error("mixed deterministic ([]) and nondeterministic (:) guards in the same selection")
    END;
    $$.val := Append($1, List1($2)); $$.cnt := 2
  }

guard_element: { val : SchemeObject.T; }
  plain       { $$.val := $1 }
  repl_det    { $$.val := List4(Sym("repl-det-guard"), Sym($1), $2, $3) }
  repl_nondet { $$.val := List4(Sym("repl-nondet-guard"), Sym($1), $2, $3) }

guard: { val : SchemeObject.T; }
  x          { $$.val := List2($1, $2) }
  wait       { $$.val := List2($1, Sym("skip")) }
  else_guard { $$.val := List2(Sym("else"), $1) }

simple_guard_list: { val : SchemeObject.T; cnt : INTEGER; }
  single      { $$.val := List1($1); $$.cnt := 0 }
  nondet_cons {
    IF $1.cnt = 2 THEN
      self.getLex().error("mixed deterministic ([]) and nondeterministic (:) guards in the same selection")
    END;
    $$.val := Append($1, List1($2)); $$.cnt := 1
  }
  det_cons    {
    IF $1.cnt = 1 THEN
      self.getLex().error("mixed deterministic ([]) and nondeterministic (:) guards in the same selection")
    END;
    $$.val := Append($1, List1($2)); $$.cnt := 2
  }

simple_guard_element: { val : SchemeObject.T; }
  plain       { $$.val := $1 }
  repl_det    { $$.val := List4(Sym("repl-det-guard"), Sym($1), $2, $3) }
  repl_nondet { $$.val := List4(Sym("repl-nondet-guard"), Sym($1), $2, $3) }

simple_guard: { val : SchemeObject.T; }
  x          { $$.val := List2($1, $2) }
  wait       { $$.val := List2($1, Sym("skip")) }

expr: { val : SchemeObject.T; }
  x  { $$.val := $1 }

lor_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  lor    { $$.val := List3(Sym("||"), $1, $2) }

land_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  land   { $$.val := List3(Sym("&&"), $1, $2) }

or_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  or     { $$.val := List3(Sym("|"), $1, $2) }

xor_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  xor    { $$.val := List3(Sym("^"), $1, $2) }

and_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  and    { $$.val := List3(Sym("&"), $1, $2) }

rel_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  eq     { $$.val := List3(Sym("=="), $1, $2) }
  ne     { $$.val := List3(Sym("!="), $1, $2) }
  lt     { $$.val := List3(Sym("<"), $1, $2) }
  gt     { $$.val := List3(Sym(">"), $1, $2) }
  le     { $$.val := List3(Sym("<="), $1, $2) }
  ge     { $$.val := List3(Sym(">="), $1, $2) }
  set_in { $$.val := List3(Sym("set-member"), $1, $2) }

shift_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  lshift { $$.val := List3(Sym("<<"), $1, $2) }
  rshift { $$.val := List3(Sym(">>"), $1, $2) }

add_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  add    { $$.val := List3(Sym("+"), $1, $2) }
  sub    { $$.val := List3(Sym("-"), $1, $2) }

mul_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  mul    { $$.val := List3(Sym("*"), $1, $2) }
  slash_div { $$.val := List3(Sym("/"), $1, $2) }
  pct_mod   { $$.val := List3(Sym("%"), $1, $2) }
  div_kw    { $$.val := List3(Sym("div"), $1, $2) }
  mod_kw    { $$.val := List3(Sym("mod"), $1, $2) }

unary_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  pos    { $$.val := List2(Sym("pos"), $1) }
  neg    { $$.val := List2(Sym("-"), $1) }
  not    { $$.val := List2(Sym("not"), $1) }

exp_expr: { val : SchemeObject.T; }
  single { $$.val := $1 }
  exp    { $$.val := List3(Sym("**"), $1, $2) }

postfix_expr: { val : SchemeObject.T; }
  single   { $$.val := $1 }
  lvalue   { $$.val := $1 }
  call     {
    IF $2 = NIL THEN $$.val := List2(Sym("apply"), $1)
    ELSE $$.val := Cons(Sym("apply"), Cons($1, $2)) END
  }
  call_field {
    VAR callExpr : SchemeObject.T;
    BEGIN
      IF $2 = NIL THEN callExpr := List2(Sym("apply"), $1)
      ELSE callExpr := Cons(Sym("apply"), Cons($1, $2)) END;
      $$.val := List3(Sym("member-access"), callExpr, Sym($3))
    END
  }
  recv_expression { $$.val := List2(Sym("recv-expression"), $1) }
  peek_expression { $$.val := List2(Sym("peek"), $1) }

primary_expr: { val : SchemeObject.T; }
  integer    { $$.val := ParseDec($1) }
  hex        { $$.val := ParseHex($1) }
  bin_lit    { $$.val := ParseBin($1) }
  oct_lit    { $$.val := ParseOct($1) }
  based_lit  { $$.val := ParseBased($1) }
  nondet     { $$.val := List1(Sym("nondet")) }
  true       { $$.val := SchemeBoolean.True() }
  false      { $$.val := SchemeBoolean.False() }
  string_lit {
    VAR s := $1; len := Text.Length(s);
    BEGIN
      IF len >= 2 AND Text.GetChar(s, 0) = '"'
         AND Text.GetChar(s, len - 1) = '"' THEN
        s := Text.Sub(s, 1, len - 2)
      END;
      $$.val := SchemeString.FromText(s)
    END
  }
  probe      { $$.val := List2(Sym("probe"), $1) }
  cond_expr  { $$.val := List4(Sym("cond-expr"), $1, $2, $3) }
  paren      { $$.val := $1 }
  val        { $$.val := List3(Sym("val"), $1, $2) }
  rep        { $$.val := List3(Sym("rep"), $1, $2) }
  decode     { $$.val := List3(Sym("decode"), $1, $2) }
  first      { $$.val := List2(Sym("first"), $1) }
  last       { $$.val := List2(Sym("last"), $1) }
  bitsize    { $$.val := List2(Sym("bitsize"), $1) }
  bytesize   { $$.val := List2(Sym("bytesize"), $1) }
  abstract     { $$.val := List2(Sym("abstract"), $1) }
  number       { $$.val := List2(Sym("number"), $1) }
  unpack_typed { $$.val := List3(Sym("unpack"), $1, $2) }
  reduce_add { $$.val := List5(Sym("loop-expression"), Sym($1), $2, Sym("+"), $3) }
  reduce_mul { $$.val := List5(Sym("loop-expression"), Sym($1), $2, Sym("*"), $3) }
  reduce_and { $$.val := List5(Sym("loop-expression"), Sym($1), $2, Sym("&"), $3) }
  reduce_or  { $$.val := List5(Sym("loop-expression"), Sym($1), $2, Sym("|"), $3) }
  reduce_xor { $$.val := List5(Sym("loop-expression"), Sym($1), $2, Sym("^"), $3) }
  none       { $$.val := List1(Sym("none")) }
  set_literal { $$.val := Cons(Sym("set-literal"), Cons($1, $2)) }
  array_constructor {
    $$.val := Cons(Sym("array-constructor"),
                   Cons(List3(Sym("array"), $1, $2), $3))
  }
  string_conv { $$.val := List3(Sym("string-conv"), $1, $2) }
  record_constructor { $$.val := Cons(Sym("record-constructor"), Cons($1, $2)) }
  record_constructor_pos { $$.val := Cons(Sym("record-constructor-positional"), Cons($1, $2)) }

field_init_list: { val : SchemeObject.T; }
  single { $$.val := List1(List3(Sym("field-init"), Sym($1), $2)) }
  cons   { $$.val := Append($1, List1(List3(Sym("field-init"), Sym($2), $3))) }

expr_list: { val : SchemeObject.T; }
  empty  { $$.val := NIL }
  single { $$.val := List1($1) }
  cons   { $$.val := Append($1, List1($2)) }

type_name: { val : SchemeObject.T; }
  ident     { $$.val := List2(Sym("id"), Sym($1)) }
  qualified { $$.val := List3(Sym("member-access"), $1, Sym($2)) }

lvalue: { val : SchemeObject.T; }
  ident    { $$.val := List2(Sym("id"), Sym($1)) }
  field    { $$.val := List3(Sym("member-access"), $1, Sym($2)) }
  array    { $$.val := List3(Sym("array-access"), $1, $2) }
  range_slice { $$.val := List4(Sym("array-slice"), $1, $2, $3) }
  bitrange { $$.val := List4(Sym("bits"), $1, $2, $3) }

pragma_arg_list: { val : SchemeObject.T; }
  single { $$.val := List1($1) }
  cons   { $$.val := Append($1, List1($2)) }

range: { val : SchemeObject.T; }
  range { $$.val := List3(Sym("range"), $1, $2) }
  sugar { $$.val := List3(Sym("range"), SchemeInt.Zero, List3(Sym("-"), $1, SchemeInt.FromI(1))) }
