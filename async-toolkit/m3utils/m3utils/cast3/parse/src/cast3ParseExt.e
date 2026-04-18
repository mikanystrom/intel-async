%source cast3.t cast3.y
%import cast3LexExt cast3Parse
%module {
IMPORT Text, Fmt;

PROCEDURE Q(s : TEXT) : TEXT =
  BEGIN RETURN "\"" & s & "\"" END Q;

(* Extract NAME from "(named-type \"NAME\")".  Returns the input
   unchanged if it does not match that exact wrapping form.  Used
   by new_instance's inline-instantiation path to match the bare-
   string convention of the existing inst_qualified rule's output. *)
PROCEDURE UnwrapNamedType(s : TEXT) : TEXT =
  CONST Prefix = "(named-type \"";
  VAR len, plen : INTEGER;
  BEGIN
    plen := Text.Length(Prefix);
    len := Text.Length(s);
    IF len < plen + 2 THEN RETURN s END;
    IF NOT Text.Equal(Text.Sub(s, 0, plen), Prefix) THEN RETURN s END;
    IF NOT Text.Equal(Text.Sub(s, len - 2, 2), "\")") THEN RETURN s END;
    RETURN Text.Sub(s, plen, len - plen - 2)
  END UnwrapNamedType;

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
  (* Each prefix is a partial S-expression like "(port NAME DIR "
     separated by \001.  Append typeExpr and close paren for each. *)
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
  (* Same as ExpandPortGroup but for strap-port entries *)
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
  (* Parse base_digits, e.g. "16_FF" -> "255", "2_1010" -> "10" *)
  VAR len := Text.Length(s); base := 0; val := 0; c : CHAR;
      i := 0; d : INTEGER;
  BEGIN
    (* Parse base before underscore *)
    WHILE i < len AND Text.GetChar(s, i) # '_' DO
      base := base * 10 + ORD(Text.GetChar(s, i)) - ORD('0');
      INC(i);
    END;
    IF base < 2 THEN base := 10 END;
    IF base > 36 THEN base := 36 END;
    INC(i); (* skip underscore *)
    (* Parse digits after underscore *)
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
  (* Detect (ident "X") -> (call "X" args)
     Detect (field-access (ident "I") "N") -> (call-qualified "I" "N" args)
     Otherwise -> (call-lvalue lvText args) *)
  VAR len := Text.Length(lvText); argTail : TEXT;
  BEGIN
    IF Text.Empty(args) THEN argTail := ""
    ELSE argTail := " " & args END;
    (* Match (ident "..." ) *)
    IF len >= 11 AND Text.Equal(Text.Sub(lvText, 0, 8), "(ident \"")
       AND Text.Equal(Text.Sub(lvText, len - 2, 2), "\")") THEN
      RETURN "(call " & Text.Sub(lvText, 7, len - 8) & argTail & ")"
    END;
    (* Match (field-access (ident "I") "N") *)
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
  module_no_begin { $$.val := "  (module " & Q($1) & " (exports " & Q($1) & ")\n" & $2 & ")" }
  module_exp    { $$.val := "  (module " & Q($1) & " (exports " & SepToSpace($2) & ")\n" & $3 & ")" }
  intf_inst     { $$.val := "  (interface-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))" }
  intf_inst_short { $$.val := "  (interface-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))" }
  mod_inst      { $$.val := "  (module-inst " & Q($1) & " " & Q($2) & " (actuals " & $3 & "))" }
  mod_extends   { $$.val := "  (module-extends " & Q($1) & " " & Q($2) & "\n" & $3 & ")" }
  implicit_generic_intf { $$.val := "  (generic-interface " & Q($1) & " (params " & $2 & ")\n" & $3 & ")" }
  implicit_generic_mod  { $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & Q($1) & ")\n" & $3 & ")" }
  implicit_gmod_no_begin { $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & Q($1) & ")\n" & $3 & ")" }
  implicit_gmod_exp     { $$.val := "  (generic-module " & Q($1) & " (params " & $2 & ") (exports " & SepToSpace($3) & ")\n" & $4 & ")" }

extends_body: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

extends_item: { val : TEXT; }
  replace           { $$.val := "    (replace " & Q($1) & " " & $2 & ")" }
  replace_indexed   { $$.val := "    (replace " & Q($1) & " " & $3 & ")" }
  extends_elab_loop { $$.val := "    (elab-loop " & Q($1) & " " & $2 & "\n" & $3 & ")" }
  elab_if           { $$.val := "    (elab-if " & $1 & " " & $2 & ")" }

extends_elab_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := NlSeq($1, $2) }

extends_elab_item: { val : TEXT; }
  replace         { $$.val := "      (replace " & Q($1) & " " & $2 & ")" }
  replace_indexed { $$.val := "      (replace " & Q($1) & " " & $3 & ")" }

elab_if_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := NlSeq($1, $2) }

elab_if_item: { val : TEXT; }
  subcell { $$.val := $1 }
  replace { $$.val := "    (replace " & Q($1) & " " & $2 & ")" }

decl_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

decl: { val : TEXT; }
  import      { $$.val := $1 }
  from_import    { $$.val := "    (from-import " & Q($1) & " " & Q($2) & ")" }
  from_import_as { $$.val := "    (from-import-as " & Q($1) & " " & Q($2) & " " & Q($3) & ")" }
  type_def    { $$.val := "    (type-def " & Q($1) & " " & $2 & ")" }
  type_proc_def { $$.val := "    (reveal " & Q($1) & " (process\n      (process-type\n        " & $2 & ")\n" & $3 & "))" }
  type_opaque { $$.val := "    (type-opaque " & Q($1) & " " & $2 & ")" }
  const       { $$.val := "    (const-def " & Q($1) & " " & $2 & ")" }
  reveal_proc { $$.val := "    (reveal " & Q($1) & " (process\n" & $2 & "))" }
  reveal_proc_ports { $$.val := "    (reveal " & Q($1) & " (process\n      (process-type\n        " & $2 & ")\n" & $3 & "))" }
  reveal_type    { $$.val := "    (reveal " & Q($1) & " " & $2 & ")" }
  reveal_partial { $$.val := "    (reveal-partial " & Q($1) & " " & $2 & ")" }
  assume_expr     { $$.val := "    (assume " & Q($1) & " " & $2 & ")" }
  guarantee_expr  { $$.val := "    (guarantee " & Q($1) & " " & $2 & ")" }
  invariant_expr  { $$.val := "    (invariant " & Q($1) & " " & $2 & ")" }
  ghost_var   { $$.val := "    (ghost-var " & Q($1) & " " & $2 & ")" }
  ext_proc          { $$.val := "    (func-external " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  ext_proc_void     { $$.val := "    (func-external " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type))" }
  proc_decl         { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & "\n      " & $4 & ")" }
  proc_decl_void    { $$.val := "    (func-def " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type)\n      " & $3 & ")" }
  proc_signature      { $$.val := "    (func-forward " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  proc_signature_void { $$.val := "    (func-forward " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type))" }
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
  task_signature      { $$.val := "    (task-forward " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  task_signature_void { $$.val := "    (task-forward " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type))" }
  ext_task          { $$.val := "    (task-external " & Q($1) & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  ext_task_void     { $$.val := "    (task-external " & Q($1) & "\n      (formals " & $2 & ")\n      (void-type))" }
  abstraction_full {
    IF Text.Empty($11) THEN
      $$.val := "    (abstraction " & $1 & " " & $2 & "\n"
              & "      (alpha " & Q($3) & "\n        (formals " & $4 & ")\n        " & $5 & "\n        " & $6 & ")\n"
              & "      (gamma " & Q($7) & "\n        (formals " & $8 & ")\n        " & $9 & "\n        " & $10 & "))"
    ELSE
      $$.val := "    (abstraction " & $1 & " " & $2 & "\n"
              & "      (alpha " & Q($3) & "\n        (formals " & $4 & ")\n        " & $5 & "\n        " & $6 & ")\n"
              & "      (gamma " & Q($7) & "\n        (formals " & $8 & ")\n        " & $9 & "\n        " & $10 & ")\n"
              & "      (contracts " & $11 & "))"
    END
  }
  abstraction_forward {
    IF Text.Empty($9) THEN
      $$.val := "    (abstraction-forward " & $1 & " " & $2 & "\n"
              & "      (alpha " & Q($3) & "\n        (formals " & $4 & ")\n        " & $5 & ")\n"
              & "      (gamma " & Q($6) & "\n        (formals " & $7 & ")\n        " & $8 & "))"
    ELSE
      $$.val := "    (abstraction-forward " & $1 & " " & $2 & "\n"
              & "      (alpha " & Q($3) & "\n        (formals " & $4 & ")\n        " & $5 & ")\n"
              & "      (gamma " & Q($6) & "\n        (formals " & $7 & ")\n        " & $8 & ")\n"
              & "      (contracts " & $9 & "))"
    END
  }

type_name: { val : TEXT; }
  plain     { $$.val := Q($1) }
  qualified { $$.val := "(qualified " & Q($1) & " " & Q($2) & ")" }

abs_contract_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

abs_contract: { val : TEXT; }
  assume    { $$.val := "(assume " & Q($1) & " " & $2 & ")" }
  guarantee { $$.val := "(guarantee " & Q($1) & " " & $2 & ")" }

port_map_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

port_map_entry: { val : TEXT; }
  x  { $$.val := "(" & Q($1) & " " & Q($2) & ")" }

func_body: { val : TEXT; }
  assign { $$.val := "(assign (ident " & Q($1) & ") " & $2 & ")" }
  chp    { $$.val := $1 }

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
  instance   { $$.val := "        (instance " & Q($1) & "\n          " & $2 & "\n          (actuals " & $3 & ")\n          (bindings " & $4 & "))" }
  instance_simple {
    IF Text.Empty($4) THEN
      $$.val := "        (new-instance " & Q($1) & "\n          " & $2 & "\n          (bindings " & $3 & "))"
    ELSE
      VAR
        sep := Text.FindChar($4, '\001');
        member := Text.Sub($4, 0, sep);
        bindings := Text.Sub($4, sep + 1);
        gen_name := UnwrapNamedType($2);
      BEGIN
        $$.val := "        (new-instance " & Q($1) & "\n          (inst-type "
                  & Q(gen_name) & " (actuals " & $3 & ") " & Q(member) & ")\n          (bindings "
                  & bindings & "))"
      END
    END
  }
  array_inst     { $$.val := "        (instance " & Q($1) & "\n          " & $3 & "\n          (actuals " & $4 & ")\n          (bindings " & $5 & "))" }
  new_instance   {
    (* If new_inst_tail is empty, $4 = ""; emit standard new-instance.
       Otherwise $4 = "MEMBER\001BINDINGS" — the type was generic and
       we got `new G(actuals).MEMBER(bindings)` form.  Reinterpret $3
       (was parsed as port_binding_list) as actuals.  Extract the bare
       generic name from the (named-type "X") wrapper to match the
       existing inst-type schema (see inst_qualified). *)
    IF Text.Empty($4) THEN
      $$.val := "        (new-instance " & Q($1) & "\n          " & $2 & "\n          (bindings " & $3 & "))"
    ELSE
      VAR
        sep := Text.FindChar($4, '\001');
        member := Text.Sub($4, 0, sep);
        bindings := Text.Sub($4, sep + 1);
        gen_name := UnwrapNamedType($2);
      BEGIN
        $$.val := "        (new-instance " & Q($1) & "\n          (inst-type "
                  & Q(gen_name) & " (actuals " & $3 & ") " & Q(member) & ")\n          (bindings "
                  & bindings & "))"
      END
    END
  }
  new_array_inst {
    IF Text.Empty($5) THEN
      $$.val := "        (new-instance " & Q($1) & "\n          " & $3 & "\n          (bindings " & $4 & "))"
    ELSE
      VAR
        sep := Text.FindChar($5, '\001');
        member := Text.Sub($5, 0, sep);
        bindings := Text.Sub($5, sep + 1);
        gen_name := UnwrapNamedType($3);
      BEGIN
        $$.val := "        (new-instance " & Q($1) & "\n          (inst-type "
                  & Q(gen_name) & " (actuals " & $4 & ") " & Q(member) & ")\n          (bindings "
                  & bindings & "))"
      END
    END
  }
  elab_loop  { $$.val := "        (elab-loop " & Q($1) & " " & $2 & "\n" & $3 & ")" }
  elab_if    { $$.val := "        (elab-if " & $1 & " " & $2 & ")" }

(* new_inst_tail encodes ".MEMBER(BINDINGS)" as "MEMBER\001BINDINGS"
   so the new_instance action can split it back out and reinterpret
   the leading port_binding_list as actuals.  Empty means no inline
   qualifier — the new_instance form is the standard `new T(p)`. *)
new_inst_tail: { val : TEXT; }
  empty     { $$.val := "" }
  qualified { $$.val := $1 & "\001" & $2 }

elab_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := NlSeq($1, $2) }

port_binding_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

port_binding: { val : TEXT; }
  x     { $$.val := $1 }
  named { $$.val := "(named-binding " & Q($1) & " " & $2 & ")" }

import_ident_list: { val : TEXT; }
  simple { $$.val := "    (import " & Q($1) & ")" }
  as     { $$.val := "    (import-as " & Q($1) & " " & Q($2) & ")" }
  multi  { $$.val := $1 & "\n    (import " & Q($2) & ")" }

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
  process_methods {
    IF Text.Empty($1) THEN
      $$.val := "(process-type (methods " & $2 & "))"
    ELSE
      $$.val := "(process-type\n        " & $1 & "\n        (methods " & $2 & "))"
    END
  }
  subtype_process { $$.val := "(subtype-process (parent " & Q($1) & " " & Q($2) & ") (methods " & $3 & "))" }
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
  represents { $$.val := "(represents-type " & $1 & " " & $2 & ")" }
  port_type  { $$.val := "(port-type " & $1 & ")" }
  shared_type { $$.val := "(shared-type " & $1 & ")" }
  strap_compat { $$.val := "(shared-type " & $1 & ")" }
  nil_type   { $$.val := "(nil-type)" }
  named      { $$.val := "(named-type " & Q($1) & ")" }
  qualified       { $$.val := "(qualified-type " & Q($1) & " " & Q($2) & ")" }
  inst_qualified  { $$.val := "(inst-type " & Q($1) & " (actuals " & $2 & ") " & Q($3) & ")" }

port_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n        " & $2 }

port_decl: { val : TEXT; }
  port_binding {
    (* Type may be (port-type INNER) or (shared-type INNER).
       Unwrap to emit (port NAME DIR INNER) or (strap-port NAME - INNER)
       to keep S-expression backward compatible. *)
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
      IF Text.Equal(tag, "strap-port") THEN
        $$.val := "(" & tag & " " & Q($2) & " - " & inner & ")"
      ELSE
        $$.val := "(" & tag & " " & Q($2) & " " & $1 & " " & inner & ")"
      END
    END
  }

method_decl_list: { val : TEXT; }
  empty { $$.val := "" }
  one  { $$.val := $1 }
  cons { IF Text.Empty($1) THEN $$.val := $2 ELSE $$.val := $1 & " " & $2 END }

method_decl: { val : TEXT; }
  proc_method        { $$.val := "(proc-method " & Q($1) & " (formals) " & $2 & ")" }
  proc_method_args   { $$.val := "(proc-method " & Q($1) & " (formals " & $2 & ") " & $3 & ")" }
  proc_method_unit   { $$.val := "(proc-method " & Q($1) & " (formals) (unit-type))" }
  task_method        { $$.val := "(task-method " & Q($1) & " (formals) " & $2 & ")" }
  task_method_args   { $$.val := "(task-method " & Q($1) & " (formals " & $2 & ") " & $3 & ")" }
  task_method_unit   { $$.val := "(task-method " & Q($1) & " (formals) (unit-type))" }
  override_def       { $$.val := "(method-override " & Q($1) & " " & $2 & ")" }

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
    (* Compound assignments (FCSP csp.tex §Assignment by operation shorthands):
       v Op= e desugars to v := v Op e.  CHP-3 lvalues are side-effect-free
       so duplicating $1 is safe. *)
    CASE $2.cnt OF
    | 1  => $$.val := "(assign " & $1 & " " & $2 & ")"
    | 2  => $$.val := "(send " & $1 & " " & $2 & ")"
    | 3  => $$.val := "(recv " & $1 & " " & $2 & ")"
    | 4  => $$.val := "(post-inc " & $1 & ")"
    | 5  => $$.val := "(post-dec " & $1 & ")"
    | 6  => $$.val := "(assign " & $1 & " (add "    & $1 & " " & $2 & "))"
    | 7  => $$.val := "(assign " & $1 & " (sub "    & $1 & " " & $2 & "))"
    | 8  => $$.val := "(assign " & $1 & " (mul "    & $1 & " " & $2 & "))"
    | 9  => $$.val := "(assign " & $1 & " (div "    & $1 & " " & $2 & "))"
    | 10 => $$.val := "(assign " & $1 & " (mod "    & $1 & " " & $2 & "))"
    | 11 => $$.val := "(assign " & $1 & " (and "    & $1 & " " & $2 & "))"
    | 12 => $$.val := "(assign " & $1 & " (or "     & $1 & " " & $2 & "))"
    | 13 => $$.val := "(assign " & $1 & " (xor "    & $1 & " " & $2 & "))"
    | 14 => $$.val := "(assign " & $1 & " (lshift " & $1 & " " & $2 & "))"
    | 15 => $$.val := "(assign " & $1 & " (rshift " & $1 & " " & $2 & "))"
    | 16 => $$.val := "(recv-discard " & $1 & ")"
    ELSE <* ASSERT FALSE *> END;
    $$.cnt := 1
  }
  proc_call         { IF Text.Empty($2) THEN $$.val := "(call " & $1 & ")" ELSE $$.val := "(call " & $1 & " " & $2 & ")" END; $$.cnt := 1 }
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
  call     { $$.val := EmitCall($1, $2) }
  recv_expression { $$.val := "(recv-expression " & $1 & ")" }
  peek_expression { $$.val := "(peek " & $1 & ")" }
  expr_field      { $$.val := "(field-access " & $1 & " " & Q($2) & ")" }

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
