%source cast3.t cast3.y
%import cast3LexExt cast3Parse
%module {
IMPORT Text, Fmt;

PROCEDURE Q(s : TEXT) : TEXT =
  BEGIN RETURN "\"" & s & "\"" END Q;

(* Extract the bare name from a qualified_name S-expression.
   Handles:
     "NAME"                              -> NAME
     (named-type "NAME")                 -> NAME   (legacy compat)
   Otherwise returns s unchanged. *)
PROCEDURE UnwrapQName(s : TEXT) : TEXT =
  CONST NamedPrefix = "(named-type \"";
  VAR len, plen : INTEGER;
  BEGIN
    len := Text.Length(s);
    (* New format: bare "NAME" *)
    IF len >= 2
       AND Text.GetChar(s, 0) = '"'
       AND Text.GetChar(s, len - 1) = '"' THEN
      RETURN Text.Sub(s, 1, len - 2)
    END;
    (* Legacy format: (named-type "NAME") *)
    plen := Text.Length(NamedPrefix);
    IF len >= plen + 2
       AND Text.Equal(Text.Sub(s, 0, plen), NamedPrefix)
       AND Text.Equal(Text.Sub(s, len - 2, 2), "\")") THEN
      RETURN Text.Sub(s, plen, len - plen - 2)
    END;
    RETURN s
  END UnwrapQName;

(* Convert qualified_name components (stored with \001 separators)
   into the canonical S-expression form:
     cnt=1: "Foo"
     cnt=2: (qualified "Foo" "T")
     cnt=3: (instantiated "Foo" (actuals ...))
     cnt=4: (inst-qualified "Foo" (actuals ...) "T")  *)
PROCEDURE QNameRaw(val : TEXT; cnt : INTEGER) : TEXT =
  VAR j : INTEGER; name, rest, actuals, member : TEXT;
  BEGIN
    CASE cnt OF
    | 1 => RETURN Q(val)
    | 2 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        rest := Text.Sub(val, j + 1);
        RETURN "(qualified " & Q(name) & " " & Q(rest) & ")"
    | 3 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        actuals := Text.Sub(val, j + 1);
        RETURN "(instantiated " & Q(name) & " (actuals " & actuals & "))"
    | 4 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        rest := Text.Sub(val, j + 1);
        j := Text.FindChar(rest, '\001');
        actuals := Text.Sub(rest, 0, j);
        member := Text.Sub(rest, j + 1);
        RETURN "(inst-qualified " & Q(name) & " (actuals " & actuals & ") " & Q(member) & ")"
    | 5, 6 => RETURN val
    ELSE RETURN val END
  END QNameRaw;

(* Convert qualified_name to a type expression S-expression
   (backward compatible with the existing schema):
     cnt=1: (named-type "Foo")
     cnt=2: (qualified-type "Foo" "T")
     cnt=3: (instantiated-type "Foo" (actuals ...))
     cnt=4: (inst-type "Foo" (actuals ...) "T")  *)
PROCEDURE QNameToType(val : TEXT; cnt : INTEGER) : TEXT =
  VAR j : INTEGER; name, rest, actuals, member : TEXT;
  BEGIN
    CASE cnt OF
    | 1 => RETURN "(named-type " & Q(val) & ")"
    | 2 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        rest := Text.Sub(val, j + 1);
        RETURN "(qualified-type " & Q(name) & " " & Q(rest) & ")"
    | 3 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        actuals := Text.Sub(val, j + 1);
        RETURN "(instantiated-type " & Q(name) & " (actuals " & actuals & "))"
    | 4 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        rest := Text.Sub(val, j + 1);
        j := Text.FindChar(rest, '\001');
        actuals := Text.Sub(rest, 0, j);
        member := Text.Sub(rest, j + 1);
        RETURN "(inst-type " & Q(name) & " (actuals " & actuals & ") " & Q(member) & ")"
    | 5, 6 => RETURN val
    ELSE RETURN val END
  END QNameToType;

PROCEDURE Seq(a, b : TEXT) : TEXT =
  BEGIN
    IF Text.Empty(a) THEN RETURN b
    ELSIF Text.Empty(b) THEN RETURN a
    ELSE RETURN a & " " & b END
  END Seq;

PROCEDURE NlSeq(a, b : TEXT) : TEXT =
  BEGIN
    IF Text.Empty(a) THEN RETURN b
    ELSIF Text.Empty(b) THEN RETURN a
    ELSE RETURN a & "\n" & b END
  END NlSeq;

PROCEDURE SepToSpace(s : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(s); c : CHAR;
  BEGIN
    FOR i := 0 TO len - 1 DO
      c := Text.GetChar(s, i);
      IF c = '\001' THEN r := r & " "
      ELSE r := r & Text.FromChar(c) END
    END; RETURN r
  END SepToSpace;

PROCEDURE ExpandPorts(names, dir, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(names, i) = '\001' THEN
        r := Seq(r, "(port " & Text.Sub(names, start, i - start) & " " & dir & " " & typeExpr & ")");
        start := i + 1
      END
    END;
    RETURN Seq(r, "(port " & Text.Sub(names, start) & " " & dir & " " & typeExpr & ")")
  END ExpandPorts;

PROCEDURE ExpandFields(names, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(names, i) = '\001' THEN
        r := Seq(r, "(field " & Text.Sub(names, start, i - start) & " " & typeExpr & ")");
        start := i + 1
      END
    END;
    RETURN Seq(r, "(field " & Text.Sub(names, start) & " " & typeExpr & ")")
  END ExpandFields;

PROCEDURE ExpandFieldInit(names, typeExpr, initExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(names, i) = '\001' THEN
        r := Seq(r, "(field " & Text.Sub(names, start, i - start) & " " & typeExpr & " " & initExpr & ")");
        start := i + 1
      END
    END;
    RETURN Seq(r, "(field " & Text.Sub(names, start) & " " & typeExpr & " " & initExpr & ")")
  END ExpandFieldInit;

PROCEDURE ExpandFormals(names, dir, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(names, i) = '\001' THEN
        r := Seq(r, "(formal " & Text.Sub(names, start, i - start) & " " & dir & " " & typeExpr & ")");
        start := i + 1
      END
    END;
    RETURN Seq(r, "(formal " & Text.Sub(names, start) & " " & dir & " " & typeExpr & ")")
  END ExpandFormals;

PROCEDURE ExpandVarDecls(names, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(names, i) = '\001' THEN
        r := Seq(r, "(var-decl " & Text.Sub(names, start, i - start) & " " & typeExpr & ")");
        start := i + 1
      END
    END;
    RETURN Seq(r, "(var-decl " & Text.Sub(names, start) & " " & typeExpr & ")")
  END ExpandVarDecls;

PROCEDURE ExpandPortGroup(prefixes, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(prefixes); start := 0;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(prefixes, i) = '\001' THEN
        r := Seq(r, Text.Sub(prefixes, start, i - start) & typeExpr & ")");
        start := i + 1
      END
    END;
    RETURN Seq(r, Text.Sub(prefixes, start) & typeExpr & ")")
  END ExpandPortGroup;

PROCEDURE ExpandStrapGroup(prefixes, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(prefixes); start := 0;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(prefixes, i) = '\001' THEN
        r := Seq(r, Text.Sub(prefixes, start, i - start) & typeExpr & ")");
        start := i + 1
      END
    END;
    RETURN Seq(r, Text.Sub(prefixes, start) & typeExpr & ")")
  END ExpandStrapGroup;

PROCEDURE HexToDec(s : TEXT) : TEXT =
  VAR val := 0; len := Text.Length(s); c : CHAR; d : INTEGER;
  BEGIN
    FOR i := 2 TO len - 1 DO
      c := Text.GetChar(s, i);
      IF c >= '0' AND c <= '9' THEN d := ORD(c) - ORD('0')
      ELSIF c >= 'a' AND c <= 'f' THEN d := ORD(c) - ORD('a') + 10
      ELSIF c >= 'A' AND c <= 'F' THEN d := ORD(c) - ORD('A') + 10
      ELSE d := 0 END;
      val := val * 16 + d
    END;
    RETURN Fmt.Int(val)
  END HexToDec;

PROCEDURE BasedToDec(s : TEXT) : TEXT =
  VAR len := Text.Length(s); base := 0; val := 0; c : CHAR;
      i := 0; d : INTEGER;
  BEGIN
    WHILE i < len AND Text.GetChar(s, i) # '_' DO
      base := base * 10 + ORD(Text.GetChar(s, i)) - ORD('0');
      INC(i);
    END;
    IF base < 2 THEN base := 10 END;
    IF base > 36 THEN base := 36 END;
    INC(i);
    WHILE i < len DO
      c := Text.GetChar(s, i);
      IF c >= '0' AND c <= '9' THEN d := ORD(c) - ORD('0')
      ELSIF c >= 'a' AND c <= 'z' THEN d := ORD(c) - ORD('a') + 10
      ELSIF c >= 'A' AND c <= 'Z' THEN d := ORD(c) - ORD('A') + 10
      ELSE d := 0 END;
      val := val * base + d;
      INC(i);
    END;
    RETURN Fmt.Int(val)
  END BasedToDec;

PROCEDURE BinToDec(s : TEXT) : TEXT =
  VAR val := 0; len := Text.Length(s); c : CHAR;
  BEGIN
    FOR i := 2 TO len - 1 DO
      c := Text.GetChar(s, i);
      val := val * 2 + (ORD(c) - ORD('0'))
    END;
    RETURN Fmt.Int(val)
  END BinToDec;

PROCEDURE OctToDec(s : TEXT) : TEXT =
  VAR val := 0; len := Text.Length(s); c : CHAR;
  BEGIN
    FOR i := 2 TO len - 1 DO
      c := Text.GetChar(s, i);
      val := val * 8 + (ORD(c) - ORD('0'))
    END;
    RETURN Fmt.Int(val)
  END OctToDec;

PROCEDURE EmitCall(lvText, args : TEXT) : TEXT =
  VAR len := Text.Length(lvText); argTail : TEXT;
  BEGIN
    IF Text.Empty(args) THEN argTail := ""
    ELSE argTail := " " & args END;
    IF len >= 11 AND Text.Equal(Text.Sub(lvText, 0, 8), "(ident \"")
       AND Text.Equal(Text.Sub(lvText, len - 2, 2), "\")") THEN
      RETURN "(call " & Text.Sub(lvText, 7, len - 8) & argTail & ")"
    END;
    IF len >= 26 AND Text.Equal(Text.Sub(lvText, 0, 22), "(field-access (ident \"") THEN
      VAR i := 22;
      BEGIN
        WHILE i < len AND Text.GetChar(lvText, i) # '"' DO INC(i) END;
        IF i < len - 5 AND Text.Equal(Text.Sub(lvText, i, 4), "\") \"") THEN
          VAR intf := Text.Sub(lvText, 22, i - 22);
              j := i + 4;
          BEGIN
            WHILE j < len AND Text.GetChar(lvText, j) # '"' DO INC(j) END;
            IF j < len AND Text.Equal(Text.Sub(lvText, j, 2), "\")") THEN
              VAR meth := Text.Sub(lvText, i + 4, j - i - 4);
              BEGIN
                RETURN "(call-qualified " & Q(intf) & " " & Q(meth) & argTail & ")"
              END
            END
          END
        END
      END
    END;
    RETURN "(call-lvalue " & lvText & argTail & ")"
  END EmitCall;

(* Convert qualified_name to an expression S-expression:
     cnt=1: (ident "Foo")
     cnt=2: (field-access (ident "A") "B")
     cnt=3: EmitCall on simple name
     cnt=4: field-access on inst-qualified
     cnt=5,6: already S-expression *)
PROCEDURE QNameToExpr(val : TEXT; cnt : INTEGER) : TEXT =
  VAR j : INTEGER; name, rest, actuals, member : TEXT;
  BEGIN
    CASE cnt OF
    | 1 => RETURN "(ident " & Q(val) & ")"
    | 2 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        rest := Text.Sub(val, j + 1);
        RETURN "(field-access (ident " & Q(name) & ") " & Q(rest) & ")"
    | 3 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        actuals := Text.Sub(val, j + 1);
        RETURN EmitCall("(ident " & Q(name) & ")", actuals)
    | 4 =>
        j := Text.FindChar(val, '\001');
        name := Text.Sub(val, 0, j);
        rest := Text.Sub(val, j + 1);
        j := Text.FindChar(rest, '\001');
        actuals := Text.Sub(rest, 0, j);
        member := Text.Sub(rest, j + 1);
        RETURN EmitCall("(field-access (ident " & Q(name) & ") " & Q(member) & ")", actuals)
    | 5, 6 => RETURN val
    ELSE RETURN val END
  END QNameToExpr;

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
}
%interface { }
%public { scmResult : TEXT; }

file: { val : TEXT; }
  x  { self.scmResult := "(cast3-file\n" & $1 & ")" }

top_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

top_level: { val : TEXT; }
  interface     { $$.val := "  (interface " & Q($1) & "\n" & $2 & ")" }
  module        { $$.val := "  (module " & Q($1) & " (exports " & Q($1) & ")\n" & $2 & ")" }
  module_exp    { $$.val := "  (module " & Q($1) & " (exports " & $2 & ")\n" & $3 & ")" }
  intf_inst     {
    (* $1=name, $2=qualified_name (gen), $3=actual_list *)
    $$.val := "  (interface-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))"
  }
  intf_inst_short {
    (* $1=name, $2=qualified_name (gen), $3=actual_list *)
    $$.val := "  (interface-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))"
  }
  implicit_generic_intf { $$.val := "  (generic-interface " & Q($1) & " (params " & $2 & ")\n" & $3 & ")" }
  module_no_begin { $$.val := "  (module " & Q($1) & " (exports " & Q($1) & ")\n" & $2 & ")" }
  module_exp_no_begin { $$.val := "  (module " & Q($1) & " (exports " & $2 & ")\n" & $3 & ")" }
  implicit_generic_mod { $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & Q($1) & ")\n" & $3 & ")" }
  implicit_generic_mod_nb { $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & Q($1) & ")\n" & $3 & ")" }
  implicit_generic_mod_exp { $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & $3 & ")\n" & $4 & ")" }
  implicit_generic_mod_exp_nb { $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & $3 & ")\n" & $4 & ")" }
  module_inst {
    $$.val := "  (module-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))"
  }
  module_inst_short {
    $$.val := "  (module-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))"
  }
  module_extends { $$.val := "  (module-extends " & Q($1) & " " & QNameRaw($2, $2.cnt) & "\n" & $3 & ")" }

qualified_name: { val : TEXT; cnt : INTEGER; }
  plain          { $$.val := $1; $$.cnt := 1 }
  qualified      {
    (* T_IDENT '.' T_IDENT — simple two-component qualified name *)
    $$.val := $1 & "\001" & $2; $$.cnt := 2
  }
  (* instantiated, array_access, bitrange_access: removed from
     qualified_name.  Parameterized type references are now
     inst_type / inst_qual_type in type_expr.  Array/bitrange
     access is in lvalue. *)

export_list: { val : TEXT; }
  single { $$.val := QNameRaw($1, $1.cnt) }
  cons   { $$.val := $1 & " " & QNameRaw($2, $2.cnt) }

elab_if_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := NlSeq($1, $2) }

elab_if_item: { val : TEXT; }
  subcell { $$.val := $1 }

decl_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

decl: { val : TEXT; }
  import      { $$.val := $1 }
  from_import { $$.val := "    (from-import " & QNameRaw($1, $1.cnt) & " " & $2 & ")" }
  type_def    { $$.val := "    (type-def " & Q($1) & " " & $2 & ")" }
  type_proc_def { $$.val := "    (reveal " & Q($1) & " (process\n      (process-type\n        " & $2 & ")\n" & $3 & "))" }
  type_opaque { $$.val := "    (type-opaque " & Q($1) & " " & $2 & ")" }
  const       { $$.val := "    (const-def " & Q($1) & " " & $2 & ")" }
  var_decl    { $$.val := "    " & ExpandVarDecls($1, $2) }
  var_decl_init { $$.val := "    (var-decl-init " & $1 & " " & $2 & " " & $3 & ")" }
  reveal_proc { $$.val := "    (reveal " & Q($1) & " (process\n" & $2 & "))" }
  reveal_proc_ports { $$.val := "    (reveal " & Q($1) & " (process\n      (process-type\n        " & $2 & ")\n" & $3 & "))" }
  reveal_type    { $$.val := "    (reveal " & Q($1) & " " & $2 & ")" }
  reveal_partial { $$.val := "    (reveal-partial " & Q($1) & " " & QNameToType($2, $2.cnt) & ")" }
  reveal_ext_proc { $$.val := "    (reveal " & Q($1) & " (external-process (binding " & Q($2) & " " & $3 & ")))" }
  assume_expr     { $$.val := "    (assume " & Q($1) & " " & $2 & ")" }
  guarantee_expr  { $$.val := "    (guarantee " & Q($1) & " " & $2 & ")" }
  invariant_expr  { $$.val := "    (invariant " & Q($1) & " " & $2 & ")" }
  ghost_var   { $$.val := "    (ghost-var " & Q($1) & " " & $2 & ")" }
  ext_proc          { $$.val := "    (func-external " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  ext_proc_void     { $$.val := "    (func-external " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type))" }
  proc_signature      { $$.val := "    (func-forward " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  proc_signature_void { $$.val := "    (func-forward " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type))" }
  proc_decl         { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      " & $4 & ")" }
  proc_decl_void    { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      " & $3 & ")" }
  proc_begin             { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      " & $4 & ")" }
  proc_begin_named       { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      " & $4 & ")" }
  proc_begin_void        { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      " & $3 & ")" }
  proc_begin_void_named  { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      " & $3 & ")" }
  proc_var_begin         { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      (seq " & $4 & " " & $5 & "))" }
  proc_var_begin_void    { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      (seq " & $3 & " " & $4 & "))" }
  task_decl         { $$.val := "    (task-def " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      " & $4 & ")" }
  task_decl_void    { $$.val := "    (task-def " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      " & $3 & ")" }
  task_begin        { $$.val := "    (task-def " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      " & $4 & ")" }
  task_begin_void   { $$.val := "    (task-def " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      " & $3 & ")" }
  ext_task          { $$.val := "    (task-external " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  ext_task_void     { $$.val := "    (task-external " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type))" }
  ext_proc_bind      { $$.val := "    (func-external " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      (binding " & Q($4) & " " & Q($5) & "))" }
  ext_proc_bind_void { $$.val := "    (func-external " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      (binding " & Q($3) & " " & Q($4) & "))" }
  ext_task_bind      { $$.val := "    (task-external " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      (binding " & Q($4) & " " & Q($5) & "))" }
  ext_task_bind_void { $$.val := "    (task-external " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      (binding " & Q($3) & " " & Q($4) & "))" }
  task_signature      { $$.val := "    (task-forward " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  task_signature_void { $$.val := "    (task-forward " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type))" }
  reveal_partial_inst {
    $$.val := "    (reveal-partial " & Q($1) & " (inst-type " & Q($2) & " (actuals " & $3 & ") " & Q($4) & "))"
  }

func_body: { val : TEXT; }
  assign { $$.val := "(assign (ident " & Q($1) & ") " & $2 & ")" }
  chp    { $$.val := $1 }

import_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n" & $2 }

import_item: { val : TEXT; }
  plain   { $$.val := "    (import " & QNameRaw($1, $1.cnt) & ")" }
  renamed { $$.val := "    (import-as " & QNameRaw($1, $1.cnt) & " " & Q($2) & ")" }

from_import_names: { val : TEXT; }
  single { $$.val := $1 }
  multi  { $$.val := $1 & " " & $2 }

from_import_name: { val : TEXT; }
  plain   { $$.val := Q($1) }
  renamed { $$.val := "(as " & Q($1) & " " & Q($2) & ")" }

formal_list: { val : TEXT; }
  empty      { $$.val := "" }
  single     { $$.val := $1 }
  semi_cons  { $$.val := $1 & " " & $2 }

formal: { val : TEXT; }
  dir_before_ident { $$.val := ExpandFormals($2, $1, $3) }

process_block_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

process_block: { val : TEXT; }
  chp      { $$.val := "      (chp\n        " & $1 & ")" }
  subcells { $$.val := "      (subcells\n" & $1 & ")" }
  prs      { $$.val := "      (prs " & Q($1) & ")" }
  env      { $$.val := "      (env " & $1 & ")" }

named_env_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

named_env: { val : TEXT; }
  x  { $$.val := "(named-env " & Q($1) & " " & $2 & ")" }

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

subcells_stmt_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

subcells_stmt: { val : TEXT; }
  chan_decl       { $$.val := "        (chan-decl " & Q($1) & " " & $2 & ")" }
  chan_array_decl { $$.val := "        (chan-array-decl " & Q($1) & " " & Q($2) & " " & $3 & ")" }
  chan_decl_slack { $$.val := "        (chan-decl " & Q($1) & " " & $2 & " (slack " & $3 & "))" }
  new_chan        { $$.val := "        (chan-decl " & Q($1) & " (channel-type))" }
  new_chan_slack  { $$.val := "        (chan-decl " & Q($1) & " (channel-type) (slack " & $2 & "))" }
  instance_simple {
    IF $2.cnt = 3 THEN
      VAR j := Text.FindChar($2, '\001');
          gen := Text.Sub($2, 0, j);
          act := Text.Sub($2, j + 1);
      BEGIN
        IF Text.Empty($4) THEN
          $$.val := "        (instance " & Q($1) & "\n          (named-type " & Q(gen) & ")\n          (actuals " & act & ")\n          (bindings " & $3 & "))"
        ELSE
          VAR sep := Text.FindChar($4, '\001');
              member := Text.Sub($4, 0, sep);
              bindings := Text.Sub($4, sep + 1);
          BEGIN
            $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen) & " (actuals " & act & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
          END
        END
      END
    ELSIF $2.cnt = 4 THEN
      VAR j := Text.FindChar($2, '\001');
          intf := Text.Sub($2, 0, j);
          rest := Text.Sub($2, j + 1);
          k := Text.FindChar(rest, '\001');
          act := Text.Sub(rest, 0, k);
          name := Text.Sub(rest, k + 1);
      BEGIN
        IF Text.Empty($4) THEN
          $$.val := "        (instance " & Q($1) & "\n          (qualified-type " & Q(intf) & " " & Q(name) & ")\n          (actuals " & act & ")\n          (bindings " & $3 & "))"
        ELSE
          VAR sep := Text.FindChar($4, '\001');
              member := Text.Sub($4, 0, sep);
              bindings := Text.Sub($4, sep + 1);
          BEGIN
            $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(intf) & " (actuals " & act & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
          END
        END
      END
    ELSE
      IF Text.Empty($4) THEN
        $$.val := "        (new-instance " & Q($1) & "\n          " & QNameToType($2, $2.cnt) & "\n          (bindings " & $3 & "))"
      ELSE
        VAR sep := Text.FindChar($4, '\001');
            member := Text.Sub($4, 0, sep);
            bindings := Text.Sub($4, sep + 1);
            gen_name := UnwrapQName(QNameToType($2, $2.cnt));
        BEGIN
          $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen_name) & " (actuals " & $3 & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
        END
      END
    END
  }
  array_inst_simple {
    IF $3.cnt = 3 THEN
      VAR j := Text.FindChar($3, '\001');
          gen := Text.Sub($3, 0, j);
          act := Text.Sub($3, j + 1);
      BEGIN
        IF Text.Empty($5) THEN
          $$.val := "        (instance " & Q($1) & "\n          (named-type " & Q(gen) & ")\n          (actuals " & act & ")\n          (bindings " & $4 & "))"
        ELSE
          VAR sep := Text.FindChar($5, '\001');
              member := Text.Sub($5, 0, sep);
              bindings := Text.Sub($5, sep + 1);
          BEGIN
            $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen) & " (actuals " & act & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
          END
        END
      END
    ELSIF $3.cnt = 4 THEN
      VAR j := Text.FindChar($3, '\001');
          intf := Text.Sub($3, 0, j);
          rest := Text.Sub($3, j + 1);
          k := Text.FindChar(rest, '\001');
          act := Text.Sub(rest, 0, k);
          name := Text.Sub(rest, k + 1);
      BEGIN
        IF Text.Empty($5) THEN
          $$.val := "        (instance " & Q($1) & "\n          (qualified-type " & Q(intf) & " " & Q(name) & ")\n          (actuals " & act & ")\n          (bindings " & $4 & "))"
        ELSE
          VAR sep := Text.FindChar($5, '\001');
              member := Text.Sub($5, 0, sep);
              bindings := Text.Sub($5, sep + 1);
          BEGIN
            $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(intf) & " (actuals " & act & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
          END
        END
      END
    ELSE
      IF Text.Empty($5) THEN
        $$.val := "        (new-instance " & Q($1) & "\n          " & QNameToType($3, $3.cnt) & "\n          (bindings " & $4 & "))"
      ELSE
        VAR sep := Text.FindChar($5, '\001');
            member := Text.Sub($5, 0, sep);
            bindings := Text.Sub($5, sep + 1);
            gen_name := UnwrapQName(QNameToType($3, $3.cnt));
        BEGIN
          $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen_name) & " (actuals " & $4 & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
        END
      END
    END
  }
  new_instance {
    IF $2.cnt = 3 THEN
      VAR j := Text.FindChar($2, '\001');
          gen := Text.Sub($2, 0, j);
          act := Text.Sub($2, j + 1);
      BEGIN
        IF Text.Empty($4) THEN
          $$.val := "        (instance " & Q($1) & "\n          (named-type " & Q(gen) & ")\n          (actuals " & act & ")\n          (bindings " & $3 & "))"
        ELSE
          VAR sep := Text.FindChar($4, '\001');
              member := Text.Sub($4, 0, sep);
              bindings := Text.Sub($4, sep + 1);
          BEGIN
            $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen) & " (actuals " & act & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
          END
        END
      END
    ELSIF $2.cnt = 4 THEN
      VAR j := Text.FindChar($2, '\001');
          intf := Text.Sub($2, 0, j);
          rest := Text.Sub($2, j + 1);
          k := Text.FindChar(rest, '\001');
          act := Text.Sub(rest, 0, k);
          name := Text.Sub(rest, k + 1);
      BEGIN
        IF Text.Empty($4) THEN
          $$.val := "        (instance " & Q($1) & "\n          (qualified-type " & Q(intf) & " " & Q(name) & ")\n          (actuals " & act & ")\n          (bindings " & $3 & "))"
        ELSE
          VAR sep := Text.FindChar($4, '\001');
              member := Text.Sub($4, 0, sep);
              bindings := Text.Sub($4, sep + 1);
          BEGIN
            $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(intf) & " (actuals " & act & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
          END
        END
      END
    ELSE
      IF Text.Empty($4) THEN
        $$.val := "        (new-instance " & Q($1) & "\n          " & QNameToType($2, $2.cnt) & "\n          (bindings " & $3 & "))"
      ELSE
        VAR sep := Text.FindChar($4, '\001');
            member := Text.Sub($4, 0, sep);
            bindings := Text.Sub($4, sep + 1);
            gen_name := UnwrapQName(QNameToType($2, $2.cnt));
        BEGIN
          $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen_name) & " (actuals " & $3 & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
        END
      END
    END
  }
  new_array_inst {
    IF $3.cnt = 3 THEN
      VAR j := Text.FindChar($3, '\001');
          gen := Text.Sub($3, 0, j);
          act := Text.Sub($3, j + 1);
      BEGIN
        IF Text.Empty($5) THEN
          $$.val := "        (instance " & Q($1) & "\n          (named-type " & Q(gen) & ")\n          (actuals " & act & ")\n          (bindings " & $4 & "))"
        ELSE
          VAR sep := Text.FindChar($5, '\001');
              member := Text.Sub($5, 0, sep);
              bindings := Text.Sub($5, sep + 1);
          BEGIN
            $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen) & " (actuals " & act & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
          END
        END
      END
    ELSIF $3.cnt = 4 THEN
      VAR j := Text.FindChar($3, '\001');
          intf := Text.Sub($3, 0, j);
          rest := Text.Sub($3, j + 1);
          k := Text.FindChar(rest, '\001');
          act := Text.Sub(rest, 0, k);
          name := Text.Sub(rest, k + 1);
      BEGIN
        IF Text.Empty($5) THEN
          $$.val := "        (new-instance " & Q($1) & "\n          (qualified-type " & Q(intf) & " " & Q(name) & ")\n          (actuals " & act & ")\n          (bindings " & $4 & "))"
        ELSE
          VAR sep := Text.FindChar($5, '\001');
              member := Text.Sub($5, 0, sep);
              bindings := Text.Sub($5, sep + 1);
          BEGIN
            $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(intf) & " (actuals " & act & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
          END
        END
      END
    ELSE
      IF Text.Empty($5) THEN
        $$.val := "        (new-instance " & Q($1) & "\n          " & QNameToType($3, $3.cnt) & "\n          (bindings " & $4 & "))"
      ELSE
        VAR sep := Text.FindChar($5, '\001');
            member := Text.Sub($5, 0, sep);
            bindings := Text.Sub($5, sep + 1);
            gen_name := UnwrapQName(QNameToType($3, $3.cnt));
        BEGIN
          $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen_name) & " (actuals " & $4 & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
        END
      END
    END
  }
  new_inst_assign {
    IF Text.Empty($4) THEN
      $$.val := "        (new-instance " & Q($1) & "\n          " & QNameToType($2, $2.cnt) & "\n          (bindings " & $3 & "))"
    ELSE
      VAR sep := Text.FindChar($4, '\001');
          member := Text.Sub($4, 0, sep);
          bindings := Text.Sub($4, sep + 1);
          gen_name := UnwrapQName(QNameToType($2, $2.cnt));
      BEGIN
        $$.val := "        (new-instance " & Q($1) & "\n          (inst-type " & Q(gen_name) & " (actuals " & $3 & ") " & Q(member) & ")\n          (bindings " & bindings & "))"
      END
    END
  }
  elab_loop  { $$.val := "        (elab-loop " & Q($1) & " " & $2 & "\n" & $3 & ")" }
  elab_if    { $$.val := "        (elab-if " & $1 & " " & $2 & ")" }

new_inst_tail: { val : TEXT; }
  empty     { $$.val := "" }
  qualified { $$.val := $1 & "\001" & $2 }
  bindings  { $$.val := "\001" & $1 }

elab_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := NlSeq($1, $2) }

port_binding_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

port_binding: { val : TEXT; }
  x     { $$.val := $1 }
  named { $$.val := "(named-binding " & Q($1) & " " & $2 & ")" }

param_list: { val : TEXT; }
  empty      { $$.val := "" }
  single     { $$.val := $1 }
  comma_cons { $$.val := $1 & " " & $2 }
  semi_cons  { $$.val := $1 & " " & $2 }

param: { val : TEXT; }
  nat  { $$.val := "(param-nat " & Q($1) & ")" }
  int  { $$.val := "(param-int " & Q($1) & ")" }
  bool { $$.val := "(param-bool " & Q($1) & ")" }
  intf { $$.val := "(param-interface " & Q($1) & ")" }
  nat_bounded { $$.val := "(param-nat-bounded " & Q($1) & " " & $2 & " " & $3 & ")" }
  int_bounded { $$.val := "(param-int-bounded " & Q($1) & " " & $2 & " " & $3 & ")" }

actual_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

actual: { val : TEXT; }
  x     { $$.val := $1 }
  named { $$.val := "(named-actual " & Q($1) & " " & $2 & ")" }

type_expr: { val : TEXT; }
  nat_sugar  { $$.val := "(nat-sugar-type " & $1 & ")" }
  nat_range  { $$.val := "(nat-type " & $1 & " " & $2 & ")" }
  bits       { $$.val := "(bits-type " & $1 & ")" }
  sbits      { $$.val := "(sbits-type " & $1 & ")" }
  bool       { $$.val := "(bool-type)" }
  int_unb    { $$.val := "(int-unbounded)" }
  nat_unb    { $$.val := "(nat-unbounded)" }
  int_sugar  { $$.val := "(int-sugar-type " & $1 & ")" }
  int_range  { $$.val := "(int-type " & $1 & " " & $2 & ")" }
  process    { IF Text.Empty($1) THEN $$.val := "(process-type)" ELSE $$.val := "(process-type\n        " & $1 & ")" END }
  record_end   { $$.val := "(record-type\n        " & $1 & ")" }
  record_empty { $$.val := "(record-type)" }
  channel      { $$.val := "(channel-type " & $1 & ")" }
  enum       { $$.val := "(enum-type " & $1 & ")" }
  enum_empty { $$.val := "(enum-type)" }
  string_type { $$.val := "(string-type)" }
  option     { $$.val := "(option-type " & $1 & ")" }
  map        { $$.val := "(map-type " & $1 & " " & $2 & ")" }
  seq        { $$.val := "(seq-type " & $1 & ")" }
  set        { $$.val := "(set-type " & $1 & ")" }
  array      { $$.val := "(array-type " & $1 & " " & $2 & " " & $3 & ")" }
  open_array { $$.val := "(open-array-type " & $1 & ")" }
  array_enum {
    (* Enum-indexed array: array E of T — distinct from integer-indexed.
       The elaborator needs to know the index is an enum type name. *)
    $$.val := "(array-enum-type " & QNameToType($1, $1.cnt) & " " & $2 & ")"
  }
  represents { $$.val := "(represents-type " & $1 & " " & $2 & ")" }
  port_type  { $$.val := "(port-type " & $1 & ")" }
  shared_type { $$.val := "(shared-type " & $1 & ")" }
  nil_type   { $$.val := "(nil-type)" }
  qname      { $$.val := QNameToType($1, $1.cnt) }
  inst_type  {
    (* Gen(args) as a type — emit (instantiated-type "Gen" (actuals ...)) *)
    IF $1.cnt = 1 THEN
      $$.val := "(instantiated-type " & Q($1) & " (actuals " & $2 & "))"
    ELSIF $1.cnt = 2 THEN
      (* Intf.Gen(args) — treat as inst-type with qualified base *)
      VAR j := Text.FindChar($1, '\001');
          intf := Text.Sub($1, 0, j);
          name := Text.Sub($1, j + 1);
      BEGIN
        $$.val := "(inst-type " & Q(intf) & " (actuals " & $2 & ") " & Q(name) & ")"
      END
    ELSE
      $$.val := "(instantiated-type " & QNameRaw($1, $1.cnt) & " (actuals " & $2 & "))"
    END
  }
  inst_qual_type {
    (* Gen(args).T as a type — emit (inst-type "Gen" (actuals ...) "T") *)
    IF $1.cnt = 1 THEN
      $$.val := "(inst-type " & Q($1) & " (actuals " & $2 & ") " & Q($3) & ")"
    ELSE
      $$.val := "(inst-type " & QNameRaw($1, $1.cnt) & " (actuals " & $2 & ") " & Q($3) & ")"
    END
  }

port_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n        " & $2 }

port_decl: { val : TEXT; }
  port_binding {
    VAR ty := $3; inner := ty; tag := "port"; BEGIN
      IF Text.Length(ty) > 11
         AND Text.Equal(Text.Sub(ty, 0, 11), "(port-type ") THEN
        inner := Text.Sub(ty, 11, Text.Length(ty) - 12);
        tag := "port"
      ELSIF Text.Length(ty) > 13
         AND Text.Equal(Text.Sub(ty, 0, 13), "(shared-type ") THEN
        inner := Text.Sub(ty, 13, Text.Length(ty) - 14);
        tag := "strap-port"
      END;
      $$.val := "(" & tag & " " & Q($2) & " " & $1 & " " & inner & ")"
    END
  }

ident_list: { val : TEXT; }
  single { $$.val := Q($1) }
  cons   { $$.val := $1 & "\001" & Q($2) }

port_direction: { val : TEXT; }
  port_input   { $$.val := "-" }
  port_output  { $$.val := "+" }
  port_inout   { $$.val := "+-" }

formal_direction: { val : TEXT; }
  formal_input   { $$.val := "-" }
  formal_output  { $$.val := "+" }
  formal_var     { $$.val := "+-" }

field_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n        " & $2 }
  trail  { $$.val := $1 }

field_decl: { val : TEXT; }
  x     { $$.val := ExpandFields($1, $2) }
  init  { $$.val := ExpandFieldInit($1, $2, $3) }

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
  int_val   { $$.val := "(" & Q($1) & " " & $2 & ")" }
  hex_val   { $$.val := "(" & Q($1) & " " & $2 & ")" }
  based_val { $$.val := "(" & Q($1) & " " & $2 & ")" }

chp_body: { val : TEXT; cnt : INTEGER; }
  empty { $$.val := "(skip)"; $$.cnt := 1 }
  yes   { $$.val := $1; $$.cnt := $1.cnt }

chp_stmt_seq: { val : TEXT; cnt : INTEGER; }
  single { $$.val := $1; $$.cnt := 1 }
  seq {
    IF $1.cnt = 1 THEN $$.val := "(seq " & $1 & " " & $2 & ")"
    ELSE VAR s := $1; BEGIN $$.val := Text.Sub(s, 0, Text.Length(s) - 1) & " " & $2 & ")" END END;
    $$.cnt := $1.cnt + 1
  }

chp_par_group: { val : TEXT; cnt : INTEGER; }
  single { $$.val := $1; $$.cnt := 1 }
  par {
    IF $1.cnt = 1 THEN $$.val := "(par " & $1 & " " & $2 & ")"
    ELSE VAR s := $1; BEGIN $$.val := Text.Sub(s, 0, Text.Length(s) - 1) & " " & $2 & ")" END END;
    $$.cnt := $1.cnt + 1
  }

chp_atomic: { val : TEXT; cnt : INTEGER; }
  lval_action {
    (* $1 is lvalue (already an S-expression), $2 is chp_lval_suffix *)
    VAR lv := $1; BEGIN
    CASE $2.cnt OF
    | 1  => $$.val := "(assign " & lv & " " & $2 & ")"
    | 2  => $$.val := "(send " & lv & " " & $2 & ")"
    | 3  => $$.val := "(recv " & lv & " " & $2 & ")"
    | 4  => $$.val := "(post-inc " & lv & ")"
    | 5  => $$.val := "(post-dec " & lv & ")"
    | 6  => $$.val := "(assign " & lv & " (add " & lv & " " & $2 & "))"
    | 7  => $$.val := "(assign " & lv & " (sub " & lv & " " & $2 & "))"
    | 8  => $$.val := "(assign " & lv & " (mul " & lv & " " & $2 & "))"
    | 9  => $$.val := "(assign " & lv & " (div " & lv & " " & $2 & "))"
    | 10 => $$.val := "(assign " & lv & " (mod " & lv & " " & $2 & "))"
    | 11 => $$.val := "(assign " & lv & " (and " & lv & " " & $2 & "))"
    | 12 => $$.val := "(assign " & lv & " (or " & lv & " " & $2 & "))"
    | 13 => $$.val := "(assign " & lv & " (xor " & lv & " " & $2 & "))"
    | 14 => $$.val := "(assign " & lv & " (lshift " & lv & " " & $2 & "))"
    | 15 => $$.val := "(assign " & lv & " (rshift " & lv & " " & $2 & "))"
    | 16 => $$.val := "(recv-discard " & lv & ")"
    ELSE <* ASSERT FALSE *> END;
    $$.cnt := 1
    END
  }
  proc_call {
    (* $1 is lvalue (S-expression), $2 is expr_list *)
    IF Text.Empty($2) THEN $$.val := "(call " & $1 & ")"
    ELSE $$.val := "(call " & $1 & " " & $2 & ")" END;
    $$.cnt := 1
  }
  skip              { $$.val := "(skip)"; $$.cnt := 1 }
  assert_paren      { $$.val := "(assert " & $1 & ")"; $$.cnt := 1 }
  assert_msg        { $$.val := "(assert " & $1 & " " & $2 & ")"; $$.cnt := 1 }
  abort             { $$.val := "(abort)"; $$.cnt := 1 }
  pragma            { $$.val := "(pragma " & Q($1) & " (" & $2 & "))"; $$.cnt := 1 }
  print             { $$.val := "(print " & $1 & ")"; $$.cnt := 1 }
  sel               { IF $1.cnt = 2 THEN $$.val := "(det-sel\n" & $1 & ")" ELSE $$.val := "(sel\n" & $1 & ")" END; $$.cnt := 1 }
  simple_if         { $$.val := "(simple-if\n" & $1 & ")"; $$.cnt := 1 }
  loop              { $$.val := "(loop\n          " & $1 & ")"; $$.cnt := 1 }
  loop_guarded      { $$.val := "(loop\n          (det-sel\n                (guard " & $1 & "\n                  " & $2 & ")))"; $$.cnt := 1 }
  paren             { $$.val := $1; $$.cnt := 1 }
  var_decl          { $$.val := ExpandVarDecls($1, $2); $$.cnt := 1 }
  var_decl_init     { $$.val := "(var-decl-init " & $1 & " " & $2 & " " & $3 & ")"; $$.cnt := 1 }
  ghost_var_decl    { $$.val := "(ghost-var-decl " & $1 & " " & $2 & ")"; $$.cnt := 1 }
  ghost_var_decl_init { $$.val := "(ghost-var-decl-init " & $1 & " " & $2 & " " & $3 & ")"; $$.cnt := 1 }
  ghost_assign      { $$.val := "(ghost-assign " & $1 & " " & $2 & ")"; $$.cnt := 1 }
  chp_elab_loop     { $$.val := "(elab-loop " & Q($1) & " " & $2 & " " & $3 & ")"; $$.cnt := 1 }
  chp_elab_par_loop { $$.val := "(elab-par-loop " & Q($1) & " " & $2 & " " & $3 & ")"; $$.cnt := 1 }
  chp_block         { $$.val := "(chp-block " & $1 & ")"; $$.cnt := 1 }
  chp_var_block     { $$.val := "(chp-block (seq " & $1 & " " & $2 & "))"; $$.cnt := 1 }
  chp_proc_def      { $$.val := "(chp-proc-def " & Q($1) & " (formals " & $2 & ") " & $3 & " " & $4 & ")"; $$.cnt := 1 }
  chp_proc_def_void { $$.val := "(chp-proc-def " & Q($1) & " (formals " & $2 & ") (void-type) " & $3 & ")"; $$.cnt := 1 }
  chp_task_def      { $$.val := "(chp-task-def " & Q($1) & " (formals " & $2 & ") " & $3 & " " & $4 & ")"; $$.cnt := 1 }
  chp_task_def_void { $$.val := "(chp-task-def " & Q($1) & " (formals " & $2 & ") (void-type) " & $3 & ")"; $$.cnt := 1 }

chp_lval_suffix: { val : TEXT; cnt : INTEGER; }
  assign        { $$.val := $1; $$.cnt := 1 }
  send          { $$.val := $1; $$.cnt := 2 }
  recv          { $$.val := $1; $$.cnt := 3 }
  recv_discard  { $$.val := ""; $$.cnt := 16 }
  inc           { $$.val := ""; $$.cnt := 4 }
  dec           { $$.val := ""; $$.cnt := 5 }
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

var_block_items: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

var_block_item: { val : TEXT; }
  plain        { $$.val := ExpandVarDecls($1, $2) }
  init         { $$.val := "(var-decl-init " & $1 & " " & $2 & " " & $3 & ")" }
  with_var     { $$.val := ExpandVarDecls($1, $2) }
  with_var_init { $$.val := "(var-decl-init " & $1 & " " & $2 & " " & $3 & ")" }
  init_assign  { $$.val := "(assign " & $1 & " " & $2 & ")" }
  block_type   { $$.val := "(type-def " & Q($1) & " " & $2 & ")" }
  block_const  { $$.val := "(const-def " & Q($1) & " " & $2 & ")" }

guard_list: { val : TEXT; cnt : INTEGER; }
  single      { $$.val := $1; $$.cnt := 0 }
  nondet_cons { $$.val := $1 & "\n" & $2; $$.cnt := 1 }
  det_cons    { $$.val := $1 & "\n" & $2; $$.cnt := 2 }

guard: { val : TEXT; }
  x          { $$.val := "                (guard " & $1 & "\n                  " & $2 & ")" }
  else_guard { $$.val := "                (else-guard\n                  " & $1 & ")" }

expr: { val : TEXT; }
  x  { $$.val := $1 }

lor_expr: { val : TEXT; }
  single { $$.val := $1 }
  lor    { $$.val := "(|| " & $1 & " " & $2 & ")" }

land_expr: { val : TEXT; }
  single { $$.val := $1 }
  land   { $$.val := "(&& " & $1 & " " & $2 & ")" }

or_expr: { val : TEXT; }
  single { $$.val := $1 }
  or     { $$.val := "(bit-or " & $1 & " " & $2 & ")" }

xor_expr: { val : TEXT; }
  single { $$.val := $1 }
  xor    { $$.val := "(bit-xor " & $1 & " " & $2 & ")" }

and_expr: { val : TEXT; }
  single { $$.val := $1 }
  and    { $$.val := "(bit-and " & $1 & " " & $2 & ")" }

rel_expr: { val : TEXT; }
  single { $$.val := $1 }
  eq     { $$.val := "(eq " & $1 & " " & $2 & ")" }
  ne     { $$.val := "(ne " & $1 & " " & $2 & ")" }
  lt     { $$.val := "(lt " & $1 & " " & $2 & ")" }
  gt     { $$.val := "(gt " & $1 & " " & $2 & ")" }
  le     { $$.val := "(le " & $1 & " " & $2 & ")" }
  ge     { $$.val := "(ge " & $1 & " " & $2 & ")" }
  set_in { $$.val := "(set-member " & $1 & " " & $2 & ")" }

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
  slash_div { $$.val := "(div " & $1 & " " & $2 & ")" }
  pct_mod   { $$.val := "(mod " & $1 & " " & $2 & ")" }
  div_kw    { $$.val := "(floored-div " & $1 & " " & $2 & ")" }
  mod_kw    { $$.val := "(floored-mod " & $1 & " " & $2 & ")" }

unary_expr: { val : TEXT; }
  single { $$.val := $1 }
  pos    { $$.val := "(pos " & $1 & ")" }
  neg    { $$.val := "(neg " & $1 & ")" }
  not    { $$.val := "(bit-not " & $1 & ")" }

exp_expr: { val : TEXT; }
  single { $$.val := $1 }
  exp    { $$.val := "(exp " & $1 & " " & $2 & ")" }

postfix_expr: { val : TEXT; }
  single   { $$.val := $1 }
  lvalue   { $$.val := $1 }
  call     { IF Text.Empty($2) THEN $$.val := "(call " & $1 & ")" ELSE $$.val := "(call " & $1 & " " & $2 & ")" END }
  recv_expression { $$.val := "(recv-expression " & $1 & ")" }
  peek_expression { $$.val := "(peek " & $1 & ")" }
  expr_field { $$.val := "(field-access " & $1 & " " & Q($2) & ")" }

primary_expr: { val : TEXT; }
  integer    { $$.val := "(int-lit " & $1 & ")" }
  hex        { $$.val := "(hex-lit " & HexToDec($1) & ")" }
  bin_lit    { $$.val := "(int-lit " & BinToDec($1) & ")" }
  oct_lit    { $$.val := "(int-lit " & OctToDec($1) & ")" }
  based_lit  { $$.val := "(int-lit " & BasedToDec($1) & ")" }
  nondet     { $$.val := "(nondet)" }
  true       { $$.val := "(bool-lit #t)" }
  false      { $$.val := "(bool-lit #f)" }
  string_lit { $$.val := "(string-lit " & $1 & ")" }
  probe      { $$.val := "(probe " & $1 & ")" }
  cond_expr  { $$.val := "(cond-expr " & $1 & " " & $2 & " " & $3 & ")" }
  paren      { $$.val := $1 }
  ord        { $$.val := "(ord " & $1 & ")" }
  val        { $$.val := "(val " & $1 & " " & $2 & ")" }
  rep        { $$.val := "(rep " & $1 & " " & $2 & ")" }
  abstract   { $$.val := "(abstract " & $1 & ")" }
  decode     { $$.val := "(decode " & $1 & " " & $2 & ")" }
  succ       { $$.val := "(succ " & $1 & ")" }
  pred       { $$.val := "(pred " & $1 & ")" }
  first      { $$.val := "(first " & $1 & ")" }
  last       { $$.val := "(last " & $1 & ")" }
  bitsize    { $$.val := "(bitsize " & $1 & ")" }
  bytesize   { $$.val := "(bytesize " & $1 & ")" }
  reduce_add { $$.val := "(reduce-add " & Q($1) & " " & $2 & " " & $3 & ")" }
  reduce_mul { $$.val := "(reduce-mul " & Q($1) & " " & $2 & " " & $3 & ")" }
  reduce_and { $$.val := "(reduce-and " & Q($1) & " " & $2 & " " & $3 & ")" }
  reduce_or  { $$.val := "(reduce-or " & Q($1) & " " & $2 & " " & $3 & ")" }
  none       { $$.val := "(none)" }
  pack       { $$.val := "(pack " & $1 & ")" }
  unpack     { $$.val := "(unpack " & $1 & ")" }
  unpack_typed { $$.val := "(unpack " & $1 & " " & $2 & ")" }
  log2       { $$.val := "(log2 " & $1 & ")" }
  set_literal { $$.val := "(set-literal " & $1 & " " & $2 & ")" }
  string_conv { $$.val := "(string-conv " & $1 & " " & $2 & ")" }
  some       { $$.val := "(some " & $1 & ")" }
  reduce_xor { $$.val := "(reduce-xor " & Q($1) & " " & $2 & " " & $3 & ")" }

expr_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

lvalue: { val : TEXT; }
  ident    { $$.val := "(ident " & Q($1) & ")" }
  field    { $$.val := "(field-access " & $1 & " " & Q($2) & ")" }
  array    { $$.val := "(array-access " & $1 & " " & $2 & ")" }
  bitrange { $$.val := "(bit-range " & $1 & " " & $2 & " " & $3 & ")" }

pragma_arg_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

range: { val : TEXT; }
  range { $$.val := "(range " & $1 & " " & $2 & ")" }
  sugar { $$.val := "(range (int-lit 0) (sub " & $1 & " (int-lit 1)))" }
