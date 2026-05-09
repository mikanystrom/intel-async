%source cast3.t cast3.y
%import cast3LexExt cast3Parse
%module {
IMPORT Text, Fmt, Word;

PROCEDURE Q(s : TEXT) : TEXT =
  BEGIN RETURN "\"" & s & "\"" END Q;

(* Strip surrounding double-quotes from a quoted name.
   "x" → x, bare text passes through unchanged. *)
PROCEDURE StripQ(s : TEXT) : TEXT =
  VAR len := Text.Length(s);
  BEGIN
    IF len >= 2
       AND Text.GetChar(s, 0) = '"'
       AND Text.GetChar(s, len - 1) = '"' THEN
      RETURN Text.Sub(s, 1, len - 2)
    END;
    RETURN s
  END StripQ;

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

PROCEDURE ExpandFormalsDefault(names, dir, typeExpr, defaultExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(names, i) = '\001' THEN
        r := Seq(r, "(formal " & Text.Sub(names, start, i - start) & " " & dir & " " & typeExpr & " " & defaultExpr & ")");
        start := i + 1
      END
    END;
    RETURN Seq(r, "(formal " & Text.Sub(names, start) & " " & dir & " " & typeExpr & " " & defaultExpr & ")")
  END ExpandFormalsDefault;

PROCEDURE ExpandVarDecls(names, typeExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0; nm : TEXT;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(names, i) = '\001' THEN
        nm := StripQ(Text.Sub(names, start, i - start));
        r := Seq(r, "(var1 (decl1 (id " & nm & ") " & typeExpr & " none))");
        start := i + 1
      END
    END;
    nm := StripQ(Text.Sub(names, start));
    RETURN Seq(r, "(var1 (decl1 (id " & nm & ") " & typeExpr & " none))")
  END ExpandVarDecls;

PROCEDURE ExpandVarDeclInits(names, typeExpr, initExpr : TEXT) : TEXT =
  VAR r := ""; len := Text.Length(names); start := 0; nm : TEXT;
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(names, i) = '\001' THEN
        nm := StripQ(Text.Sub(names, start, i - start));
        r := Seq(r, "(var1 (decl1 (id " & nm & ") " & typeExpr & " none)) (assign (id " & nm & ") " & initExpr & ")");
        start := i + 1
      END
    END;
    nm := StripQ(Text.Sub(names, start));
    RETURN Seq(r, "(var1 (decl1 (id " & nm & ") " & typeExpr & " none)) (assign (id " & nm & ") " & initExpr & ")")
  END ExpandVarDeclInits;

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

PROCEDURE IntLit(src : TEXT) : TEXT =
  VAR len := Text.Length(src);
  BEGIN
    IF len = 0 THEN RETURN "10_0" END;
    IF len >= 2 AND Text.GetChar(src, 0) = '0' AND
       (Text.GetChar(src, 1) = 'x' OR Text.GetChar(src, 1) = 'X') THEN
      RETURN "16_" & Text.Sub(src, 2)
    END;
    IF len >= 2 AND Text.GetChar(src, 0) = '0' AND
       (Text.GetChar(src, 1) = 'b' OR Text.GetChar(src, 1) = 'B') THEN
      RETURN "10_" & BinToDec(src)
    END;
    IF len >= 2 AND Text.GetChar(src, 0) = '0' AND
       (Text.GetChar(src, 1) = 'o' OR Text.GetChar(src, 1) = 'O') THEN
      RETURN "10_" & OctToDec(src)
    END;
    RETURN "10_" & src
  END IntLit;

PROCEDURE TryParseInt(s : TEXT; VAR val : INTEGER) : BOOLEAN =
  VAR len := Text.Length(s); i := 0; radix := 10; v := 0; c : CHAR; d : INTEGER;
  BEGIN
    IF len = 0 THEN RETURN FALSE END;
    FOR j := 0 TO len - 1 DO
      IF Text.GetChar(s, j) = '_' AND j > 0 THEN
        radix := 0;
        FOR k := 0 TO j - 1 DO
          c := Text.GetChar(s, k);
          IF c >= '0' AND c <= '9' THEN
            radix := radix * 10 + ORD(c) - ORD('0')
          ELSE RETURN FALSE END
        END;
        i := j + 1; EXIT
      END;
      IF NOT (Text.GetChar(s, j) >= '0' AND Text.GetChar(s, j) <= '9') THEN
        RETURN FALSE
      END
    END;
    WHILE i < len DO
      c := Text.GetChar(s, i);
      IF c >= '0' AND c <= '9' THEN d := ORD(c) - ORD('0')
      ELSIF c >= 'A' AND c <= 'F' THEN d := ORD(c) - ORD('A') + 10
      ELSIF c >= 'a' AND c <= 'f' THEN d := ORD(c) - ORD('a') + 10
      ELSE RETURN FALSE END;
      v := v * radix + d; INC(i)
    END;
    val := v; RETURN TRUE
  END TryParseInt;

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

PROCEDURE EmitCall(lvText, args : TEXT) : TEXT =
  VAR len := Text.Length(lvText); argTail : TEXT;
  BEGIN
    IF Text.Empty(args) THEN argTail := ""
    ELSE argTail := " " & args END;
    (* Match (id name) — simple function call *)
    IF len >= 5 AND Text.Equal(Text.Sub(lvText, 0, 4), "(id ")
       AND Text.GetChar(lvText, len - 1) = ')' THEN
      RETURN "(apply " & lvText & argTail & ")"
    END;
    (* Match (member-access (id I) N) — qualified call *)
    IF len >= 20 AND Text.Equal(Text.Sub(lvText, 0, 19), "(member-access (id ") THEN
      VAR i := 19;
      BEGIN
        WHILE i < len AND Text.GetChar(lvText, i) # ')' DO INC(i) END;
        IF i < len - 2 THEN
          VAR intf := Text.Sub(lvText, 19, i - 19);
              meth := Text.Sub(lvText, i + 2, len - i - 3);
          BEGIN
            RETURN "(call-qualified " & Q(intf) & " " & Q(meth) & argTail & ")"
          END
        END
      END
    END;
    RETURN "(apply " & lvText & argTail & ")"
  END EmitCall;

(* Convert an lvalue S-expression to a type S-expression.
     (ident "X")                -> (named-type "X")
     (field-access (ident "A") "B") -> (qualified-type "A" "B")
     anything else              -> pass through unchanged *)
PROCEDURE LvalToType(s : TEXT) : TEXT =
  CONST IdPrefix = "(id ";
        MAPrefix = "(member-access (id ";
  VAR len, plen : INTEGER;
  BEGIN
    len := Text.Length(s);
    plen := Text.Length(IdPrefix);
    IF len >= plen + 1
       AND Text.Equal(Text.Sub(s, 0, plen), IdPrefix)
       AND Text.GetChar(s, len - 1) = ')' THEN
      VAR name := Text.Sub(s, plen, len - plen - 1);
      BEGIN RETURN "(named-type " & Q(name) & ")" END
    END;
    plen := Text.Length(MAPrefix);
    IF len >= plen AND Text.Equal(Text.Sub(s, 0, plen), MAPrefix) THEN
      VAR i := plen;
      BEGIN
        WHILE i < len AND Text.GetChar(s, i) # ')' DO INC(i) END;
        IF i < len - 2 THEN
          VAR a := Text.Sub(s, plen, i - plen);
              b := Text.Sub(s, i + 2, len - i - 3);
          BEGIN
            RETURN "(qualified-type " & Q(a) & " " & Q(b) & ")"
          END
        END
      END
    END;
    RETURN s
  END LvalToType;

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
  interface     {
    IF NOT Text.Equal($1, $4) THEN self.getLex().error("end name " & Q($4) & " does not match interface " & Q($1)) END;
    IF Text.Empty($2) THEN
      $$.val := "  (interface " & Q($1) & "\n" & $3 & ")"
    ELSE
      $$.val := "  (generic-interface " & Q($1) & " (params " & $2 & ")\n" & $3 & ")"
    END
  }
  module        {
    IF NOT Text.Equal($1, $4) THEN self.getLex().error("end name " & Q($4) & " does not match module " & Q($1)) END;
    VAR exports := $2;
    BEGIN
      IF Text.Empty(exports) THEN exports := Q($1) END;
      $$.val := "  (module " & Q($1) & " (exports " & exports & ")\n" & $3 & ")"
    END
  }
  derived_intf  { IF NOT Text.Equal($1, $4) THEN self.getLex().error("end name " & Q($4) & " does not match interface " & Q($1)) END; $$.val := "  (interface-inst " & Q($1) & " " & $2 & "\n" & $3 & ")" }

opt_params: { val : TEXT; }
  empty  { $$.val := "" }
  params { $$.val := $1 }

opt_exports: { val : TEXT; }
  empty   { $$.val := "" }
  exports { $$.val := $1 }

export_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

elab_if_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := NlSeq($1, $2) }

decl_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

decl: { val : TEXT; }
  import      { $$.val := $1 }
  from_import { $$.val := "    (from-import " & $1 & " " & $2 & ")" }
  type_def    { $$.val := "    (type-def " & $1 & " " & $2 & ")" }
  type_proc_def { $$.val := "    (reveal " & $1 & " (process\n      (process-type\n        " & $2 & ")\n" & $3 & "))" }
  type_opaque { $$.val := "    (type-opaque " & $1 & " " & $2 & ")" }
  const       { $$.val := "    (const-def " & $1 & " " & $2 & ")" }
  var_decl    { $$.val := "    " & ExpandVarDecls($1, $2) }
  var_decl_init { $$.val := "    " & ExpandVarDeclInits($1, $2, $3) }
  reveal_proc { $$.val := "    (reveal " & $1 & " (process\n" & $2 & "))" }
  reveal_proc_ports { $$.val := "    (reveal " & $1 & " (process\n      (process-type\n        " & $2 & ")\n" & $3 & "))" }
  reveal_type    { $$.val := "    (reveal " & $1 & " " & $2 & ")" }
  reveal_partial { $$.val := "    (reveal-partial " & $1 & " " & $2 & ")" }
  reveal_ext_proc { $$.val := "    (reveal-ext-proc " & $1 & " (binding " & Q($2) & " " & Q($3) & "))" }
  assume_expr     { $$.val := "    (assume " & $1 & " " & $2 & ")" }
  guarantee_expr  { $$.val := "    (guarantee " & $1 & " " & $2 & ")" }
  invariant_expr  { $$.val := "    (invariant " & $1 & " " & $2 & ")" }
  ghost_var   { $$.val := "    (ghost-var " & $1 & " " & $2 & ")" }
  ext_proc          { $$.val := "    (func-external " & $1 & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  proc_sig          { $$.val := "    (func-forward " & $1 & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  proc_def          { $$.val := "    (func-def " & $1 & "\n      (formals " & $2 & ")\n      " & $3 & "\n      " & $4 & ")" }
  task_sig          { $$.val := "    (task-forward " & $1 & "\n      (formals " & $2 & ")\n      " & $3 & ")" }
  task_def          { $$.val := "    (task-def " & $1 & "\n      (formals " & $2 & ")\n      " & $3 & "\n      " & $4 & ")" }
  ext_proc_bind     { $$.val := "    (func-external " & $1 & "\n      (formals " & $2 & ")\n      " & $3 & "\n      (binding " & Q($4) & " " & Q($5) & "))" }

opt_return_type: { val : TEXT; }
  empty { $$.val := "(void-type)" }
  typed { $$.val := $1 }

proc_body: { val : TEXT; }
  block_named { $$.val := $1 }
  var_block  { $$.val := "(sequence " & $1 & " " & $2 & ")" }

func_body: { val : TEXT; }
  chp    { $$.val := $1 }

import_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & "\n" & $2 }

import_item: { val : TEXT; }
  plain   { $$.val := "    (import " & $1 & ")" }
  renamed { $$.val := "    (import-as " & $1 & " " & $2 & ")" }

from_import_names: { val : TEXT; }
  single { $$.val := $1 }
  multi  { $$.val := $1 & " " & $2 }

from_import_name: { val : TEXT; }
  plain   { $$.val := $1 }
  renamed { $$.val := "(as " & $1 & " " & $2 & ")" }

formal_list: { val : TEXT; }
  empty      { $$.val := "" }
  single     { $$.val := $1 }
  semi_cons  { $$.val := $1 & " " & $2 }

formal: { val : TEXT; }
  dir_before_ident { $$.val := ExpandFormals($2, $1, $3) }
  dir_before_ident_default { $$.val := ExpandFormalsDefault($2, $1, $3, $4) }

process_block_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

process_block: { val : TEXT; }
  chp      { IF Text.Length($1) = 0 THEN $$.val := "      (chp\n        " & $2 & ")"
             ELSE $$.val := "      (chp\n        " & $1 & "\n        " & $2 & ")" END }
  subcells { $$.val := "      (subcells\n" & $1 & ")" }
  prs      { $$.val := "      (prs " & $1 & ")" }
  env      { $$.val := "      (env " & $1 & ")" }

named_env_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := Seq($1, $2) }

named_env: { val : TEXT; }
  x  { $$.val := "(named-env " & $1 & " " & $2 & ")" }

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

subcells_stmt_list: { val : TEXT; }
  empty { $$.val := "" }
  cons  { $$.val := NlSeq($1, $2) }

subcells_stmt: { val : TEXT; }
  chan_decl {
    $$.val := "        (chan-decl " & $1 & " (slack " & $2 & "))"
  }
  chan_array_decl {
    $$.val := "        (chan-array-decl " & $1 & " " & $2 & " (slack " & $3 & "))"
  }
  new_instance {
    $$.val := "        (instance " & $1 & " " & $2 & ")"
  }
  new_array_inst {
    $$.val := "        (instance " & $1 & " " & $2 & " " & $3 & ")"
  }
  elab_loop  { $$.val := "        (elab-loop " & $1 & " " & $2 & "\n" & $3 & ")" }
  elab_if    { $$.val := "        (elab-if " & $1 & " " & $2 & ")" }

elab_body: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := NlSeq($1, $2) }

port_binding_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

port_binding: { val : TEXT; }
  x     { $$.val := $1 }
  named { $$.val := "(named-binding " & $1 & " " & $2 & ")" }

param_list: { val : TEXT; }
  empty      { $$.val := "" }
  single     { $$.val := $1 }
  semi_cons  { $$.val := $1 & " " & $2 }

param: { val : TEXT; }
  nat  { $$.val := "(param-nat " & $1 & ")" }
  int  { $$.val := "(param-int " & $1 & ")" }
  bool { $$.val := "(param-bool " & $1 & ")" }
  intf { $$.val := "(param-interface " & $1 & ")" }
  nat_bounded { $$.val := "(param-nat-bounded " & $1 & " " & $2 & " " & $3 & ")" }
  int_bounded { $$.val := "(param-int-bounded " & $1 & " " & $2 & " " & $3 & ")" }

actual_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

actual: { val : TEXT; }
  x      { $$.val := $1 }
  named  { $$.val := "(named-actual " & $1 & " " & $2 & ")" }
  mapped { $$.val := "(port-map " & $1 & " " & $2 & ")" }

type_expr: { val : TEXT; }
  nat_sugar  {
    VAR w : INTEGER; BEGIN
      IF TryParseInt($1, w) AND w >= 1 AND w <= 62 THEN
        $$.val := "(integer #f #f " & $1 & " (0 " & Fmt.Int(Word.Shift(1, w) - 1) & "))"
      ELSE
        $$.val := "(integer #f #f " & $1 & " ())"
      END
    END
  }
  nat_range  {
    VAR loVal, hiVal : INTEGER; BEGIN
      IF TryParseInt($1, loVal) AND TryParseInt($2, hiVal) THEN
        $$.val := "(integer #f #f " & Fmt.Int(CeilingLog2(hiVal + 1)) & " (" & $1 & " " & $2 & "))"
      ELSE
        $$.val := "(integer #f #f () (" & $1 & " " & $2 & "))"
      END
    END
  }
  bits       { $$.val := "(integer #f #f " & $1 & " ())" }
  sbits      { $$.val := "(integer #f #t " & $1 & " ())" }
  bool       { $$.val := "(boolean #f)" }
  int_unb    { $$.val := "(integer #f #t () ())" }
  nat_unb    { $$.val := "(integer #f #f () ())" }
  int_sugar  {
    VAR w : INTEGER; BEGIN
      IF TryParseInt($1, w) AND w >= 2 AND w <= 62 THEN
        VAR half := Word.Shift(1, w - 1); BEGIN
          $$.val := "(integer #f #t " & $1 & " (" & Fmt.Int(-half) & " " & Fmt.Int(half - 1) & "))"
        END
      ELSE
        $$.val := "(integer #f #t " & $1 & " ())"
      END
    END
  }
  int_range  {
    VAR loVal, hiVal : INTEGER; BEGIN
      IF TryParseInt($1, loVal) AND TryParseInt($2, hiVal) THEN
        $$.val := "(integer #f #t " & Fmt.Int(SignedWidth(loVal, hiVal)) & " (" & $1 & " " & $2 & "))"
      ELSE
        $$.val := "(integer #f #t () (" & $1 & " " & $2 & "))"
      END
    END
  }
  process    { IF Text.Empty($1) THEN $$.val := "(process-type)" ELSE $$.val := "(process-type\n        " & $1 & ")" END }
  record_end   { $$.val := "(record-type\n        " & $1 & ")" }
  record_empty { $$.val := "(record-type)" }
  channel      { $$.val := "(channel-type " & $1 & ")" }
  enum       { $$.val := "(enum-type " & $1 & ")" }
  enum_empty { $$.val := "(enum-type)" }
  string_type { $$.val := "(string #f)" }
  option     { $$.val := "(option-type " & $1 & ")" }
  map        { $$.val := "(map-type " & $1 & " " & $2 & ")" }
  seq        { $$.val := "(seq-type " & $1 & ")" }
  set        { $$.val := "(set-type " & $1 & ")" }
  ghost_option { $$.val := "(option-type " & $1 & ")" }
  ghost_map    { $$.val := "(map-type " & $1 & " " & $2 & ")" }
  ghost_seq    { $$.val := "(seq-type " & $1 & ")" }
  ghost_set    { $$.val := "(set-type " & $1 & ")" }
  array      { $$.val := "(array-type " & $1 & " " & $2 & ")" }
  open_array { $$.val := "(open-array-type " & $1 & ")" }
  subrange   { $$.val := "(subrange-type " & $1 & " " & $2 & ")" }
  represents { $$.val := "(represents-type " & $1 & " " & $2 & ")" }
  port_type  { $$.val := "(port-type " & $1 & ")" }
  shared_type { $$.val := "(shared-type " & $1 & ")" }
  nil_type   { $$.val := "(nil-type)" }
  named_type { $$.val := $1 }
  inst_type  { $$.val := "(instantiated-type " & $1 & " (actuals " & $2 & "))" }
  inst_type_empty { $$.val := "(instantiated-type " & $1 & " (actuals))" }
  inst_qual_type { $$.val := "(inst-type " & $1 & " (actuals " & $2 & ") " & $3 & ")" }
  inst_qual_call { $$.val := "(instantiated-type (inst-type " & $1 & " (actuals " & $2 & ") " & $3 & ") (actuals " & $4 & "))" }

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
      IF Text.Equal(tag, "strap-port") THEN
        $$.val := "(" & tag & " " & $2 & " - " & inner & ")"
      ELSE
        $$.val := "(" & tag & " " & $2 & " " & $1 & " " & inner & ")"
      END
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
  single   { $$.val := $1 }
  cons     { $$.val := $1 & " " & $2 }
  q_single { $$.val := $1 & "." & $2 }
  q_cons   { $$.val := $1 & " " & $2 & "." & $3 }

encoding: { val : TEXT; }
  named    { $$.val := "(encoding-named " & $1 & ")" }
  explicit { $$.val := "(encoding-explicit " & $1 & ")" }

enum_binding_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

enum_binding: { val : TEXT; }
  int_val     { $$.val := "(" & $1 & " " & $2 & ")" }
  hex_val     { $$.val := "(" & $1 & " " & $2 & ")" }
  based_val   { $$.val := "(" & $1 & " " & $2 & ")" }
  q_int_val   { $$.val := "(" & $1 & "." & $2 & " " & $3 & ")" }
  q_hex_val   { $$.val := "(" & $1 & "." & $2 & " " & $3 & ")" }
  q_based_val { $$.val := "(" & $1 & "." & $2 & " " & $3 & ")" }

chp_top_decls: { val : TEXT; }
  empty { $$.val := "" }
  cons  { IF Text.Length($1) = 0 THEN $$.val := $2 ELSE $$.val := $1 & "\n        " & $2 END }

chp_top_decl: { val : TEXT; }
  proc_def { $$.val := "(chp-proc-def " & $1 & " (formals " & $2 & ") " & $3 & " " & $4 & ")" }
  proc_var_def { $$.val := "(chp-proc-def " & $1 & " (formals " & $2 & ") " & $3 & " (sequence " & $4 & " " & $5 & "))" }
  task_def { $$.val := "(chp-task-def " & $1 & " (formals " & $2 & ") " & $3 & " " & $4 & ")" }
  task_var_def { $$.val := "(chp-task-def " & $1 & " (formals " & $2 & ") " & $3 & " (sequence " & $4 & " " & $5 & "))" }
  type_def { $$.val := "(type-def " & $1 & " " & $2 & ")" }
  const_def { $$.val := "(const-def " & $1 & " " & $2 & ")" }

chp_body: { val : TEXT; cnt : INTEGER; }
  empty { $$.val := "skip"; $$.cnt := 1 }
  yes   { $$.val := $1; $$.cnt := $1.cnt }

chp_stmt_seq: { val : TEXT; cnt : INTEGER; }
  single { $$.val := $1; $$.cnt := 1 }
  seq {
    IF $1.cnt = 1 THEN $$.val := "(sequence " & $1 & " " & $2 & ")"
    ELSE VAR s := $1; BEGIN $$.val := Text.Sub(s, 0, Text.Length(s) - 1) & " " & $2 & ")" END END;
    $$.cnt := $1.cnt + 1
  }

chp_par_group: { val : TEXT; cnt : INTEGER; }
  single { $$.val := $1; $$.cnt := 1 }
  par {
    IF $1.cnt = 1 THEN $$.val := "(parallel " & $1 & " " & $2 & ")"
    ELSE VAR s := $1; BEGIN $$.val := Text.Sub(s, 0, Text.Length(s) - 1) & " " & $2 & ")" END END;
    $$.cnt := $1.cnt + 1
  }

chp_atomic: { val : TEXT; cnt : INTEGER; }
  lval_action {
    CASE $2.cnt OF
    | 1  => $$.val := "(assign " & $1 & " " & $2 & ")"
    | 2  => $$.val := "(send " & $1 & " " & $2 & ")"
    | 3  => $$.val := "(recv " & $1 & " " & $2 & ")"
    | 4  => $$.val := "(post-inc " & $1 & ")"
    | 5  => $$.val := "(post-dec " & $1 & ")"
    | 6  => $$.val := "(assign " & $1 & " (+ "  & $1 & " " & $2 & "))"
    | 7  => $$.val := "(assign " & $1 & " (- "  & $1 & " " & $2 & "))"
    | 8  => $$.val := "(assign " & $1 & " (* "  & $1 & " " & $2 & "))"
    | 9  => $$.val := "(assign " & $1 & " (/ "  & $1 & " " & $2 & "))"
    | 10 => $$.val := "(assign " & $1 & " (% "  & $1 & " " & $2 & "))"
    | 11 => $$.val := "(assign " & $1 & " (& "  & $1 & " " & $2 & "))"
    | 12 => $$.val := "(assign " & $1 & " (| "  & $1 & " " & $2 & "))"
    | 13 => $$.val := "(assign " & $1 & " (^ "  & $1 & " " & $2 & "))"
    | 14 => $$.val := "(assign " & $1 & " (<< " & $1 & " " & $2 & "))"
    | 15 => $$.val := "(assign " & $1 & " (>> " & $1 & " " & $2 & "))"
    | 16 => $$.val := "(recv-discard " & $1 & ")"
    | 17 => $$.val := EmitCall($1, $2)
    ELSE <* ASSERT FALSE *> END;
    $$.cnt := 1
  }
  skip              { $$.val := "skip"; $$.cnt := 1 }
  assert_paren      { $$.val := "(eval (apply (id assert) " & $1 & "))"; $$.cnt := 1 }
  assert_msg        { $$.val := "(eval (apply (id assert) " & $1 & " " & $2 & "))"; $$.cnt := 1 }
  abort             { $$.val := "(eval (apply (id abort)))"; $$.cnt := 1 }
  pragma            { $$.val := "(pragma " & $1 & " (" & $2 & "))"; $$.cnt := 1 }
  print             { $$.val := "(eval (apply (id print) " & $1 & "))"; $$.cnt := 1 }
  sel               { IF $1.cnt = 2 THEN $$.val := "(if\n" & $1 & ")" ELSE $$.val := "(nondet-if\n" & $1 & ")" END; $$.cnt := 1 }
  simple_if         { $$.val := "(if\n" & $1 & "\n          (else skip))"; $$.cnt := 1 }
  loop              { $$.val := "(do\n          " & $1 & ")"; $$.cnt := 1 }
  loop_guarded      { IF $1.cnt = 1 THEN $$.val := "(nondet-do\n" & $1 & ")" ELSE $$.val := "(do\n" & $1 & ")" END; $$.cnt := 1 }
  paren             { $$.val := $1; $$.cnt := 1 }
  ghost_var_decl    { $$.val := "(ghost-var-decl " & $1 & " " & $2 & ")"; $$.cnt := 1 }
  ghost_var_decl_init { $$.val := "(ghost-var-decl-init " & $1 & " " & $2 & " " & $3 & ")"; $$.cnt := 1 }
  ghost_assign      { $$.val := "(ghost-assign " & $1 & " " & $2 & ")"; $$.cnt := 1 }
  chp_elab_loop     { $$.val := "(sequential-loop " & $1 & " " & $2 & " " & $3 & ")"; $$.cnt := 1 }
  chp_elab_par_loop { $$.val := "(parallel-loop " & $1 & " " & $2 & " " & $3 & ")"; $$.cnt := 1 }
  chp_repl_det      { IF $3.cnt = 2 THEN $$.val := "(repl-if " & $1 & " " & $2 & "\n" & $3 & ")" ELSE $$.val := "(repl-nondet-if " & $1 & " " & $2 & "\n" & $3 & ")" END; $$.cnt := 1 }
  chp_repl_nondet   { $$.val := "(repl-nondet-if " & $1 & " " & $2 & "\n" & $3 & ")"; $$.cnt := 1 }
  chp_block         { $$.val := $1; $$.cnt := 1 }
  chp_var_block     { $$.val := "(sequence " & $1 & " " & $2 & ")"; $$.cnt := 1 }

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
  call          { $$.val := $1; $$.cnt := 17 }

var_block_items: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

var_block_item: { val : TEXT; }
  plain        { $$.val := ExpandVarDecls($1, $2) }
  init         { $$.val := ExpandVarDeclInits($1, $2, $3) }
  with_var     { $$.val := ExpandVarDecls($1, $2) }
  with_var_init { $$.val := ExpandVarDeclInits($1, $2, $3) }
  infer         { $$.val := "(var-decl-infer " & $1 & " " & $2 & ")" }
  with_var_infer { $$.val := "(var-decl-infer " & $1 & " " & $2 & ")" }
  ghost         { $$.val := "(ghost-var-decl " & $1 & " " & $2 & ")" }
  ghost_init    { $$.val := "(ghost-var-decl-init " & $1 & " " & $2 & " " & $3 & ")" }
  ghost_infer   { $$.val := "(ghost-var-decl-infer " & $1 & " " & $2 & ")" }
  const_decl    { $$.val := "(const (id " & $1 & ") " & $2 & ")" }
  type_def      { $$.val := "(type-def " & $1 & " " & $2 & ")" }
  proc_def      { $$.val := "(func-def " & $1 & " (formals " & $2 & ") " & $3 & " " & $4 & ")" }
  proc_var_def  { $$.val := "(func-def " & $1 & " (formals " & $2 & ") " & $3 & " (sequence " & $4 & " " & $5 & "))" }
  task_def      { $$.val := "(task-def " & $1 & " (formals " & $2 & ") " & $3 & " " & $4 & ")" }
  task_var_def  { $$.val := "(task-def " & $1 & " (formals " & $2 & ") " & $3 & " (sequence " & $4 & " " & $5 & "))" }

guard_list: { val : TEXT; cnt : INTEGER; }
  single      { $$.val := $1; $$.cnt := 0 }
  nondet_cons {
    IF $1.cnt = 2 THEN
      self.getLex().error("mixed deterministic ([]) and nondeterministic (:) guards in the same selection")
    END;
    $$.val := $1 & "\n" & $2; $$.cnt := 1
  }
  det_cons    {
    IF $1.cnt = 1 THEN
      self.getLex().error("mixed deterministic ([]) and nondeterministic (:) guards in the same selection")
    END;
    $$.val := $1 & "\n" & $2; $$.cnt := 2
  }

guard_element: { val : TEXT; }
  plain       { $$.val := $1 }
  repl_det    { $$.val := "                (repl-det-guard " & $1 & " " & $2 & "\n" & $3 & ")" }
  repl_nondet { $$.val := "                (repl-nondet-guard " & $1 & " " & $2 & "\n" & $3 & ")" }

guard: { val : TEXT; }
  x          { $$.val := "                (" & $1 & "\n                  " & $2 & ")" }
  else_guard { $$.val := "                (else\n                  " & $1 & ")" }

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
  or     { $$.val := "(| " & $1 & " " & $2 & ")" }

xor_expr: { val : TEXT; }
  single { $$.val := $1 }
  xor    { $$.val := "(^ " & $1 & " " & $2 & ")" }

and_expr: { val : TEXT; }
  single { $$.val := $1 }
  and    { $$.val := "(& " & $1 & " " & $2 & ")" }

rel_expr: { val : TEXT; }
  single { $$.val := $1 }
  eq     { $$.val := "(== " & $1 & " " & $2 & ")" }
  ne     { $$.val := "(!= " & $1 & " " & $2 & ")" }
  lt     { $$.val := "(< " & $1 & " " & $2 & ")" }
  gt     { $$.val := "(> " & $1 & " " & $2 & ")" }
  le     { $$.val := "(<= " & $1 & " " & $2 & ")" }
  ge     { $$.val := "(>= " & $1 & " " & $2 & ")" }
  set_in { $$.val := "(set-member " & $1 & " " & $2 & ")" }

shift_expr: { val : TEXT; }
  single { $$.val := $1 }
  lshift { $$.val := "(<< " & $1 & " " & $2 & ")" }
  rshift { $$.val := "(>> " & $1 & " " & $2 & ")" }

add_expr: { val : TEXT; }
  single { $$.val := $1 }
  add    { $$.val := "(+ " & $1 & " " & $2 & ")" }
  sub    { $$.val := "(- " & $1 & " " & $2 & ")" }

mul_expr: { val : TEXT; }
  single { $$.val := $1 }
  mul    { $$.val := "(* " & $1 & " " & $2 & ")" }
  slash_div { $$.val := "(/ " & $1 & " " & $2 & ")" }
  pct_mod   { $$.val := "(% " & $1 & " " & $2 & ")" }
  div_kw    { $$.val := "(floored-div " & $1 & " " & $2 & ")" }
  mod_kw    { $$.val := "(floored-mod " & $1 & " " & $2 & ")" }

unary_expr: { val : TEXT; }
  single { $$.val := $1 }
  pos    { $$.val := "(pos " & $1 & ")" }
  neg    { $$.val := "(- " & $1 & ")" }
  not    { $$.val := "(not " & $1 & ")" }

exp_expr: { val : TEXT; }
  single { $$.val := $1 }
  exp    { $$.val := "(** " & $1 & " " & $2 & ")" }

postfix_expr: { val : TEXT; }
  single   { $$.val := $1 }
  lvalue   { $$.val := $1 }
  call     { $$.val := EmitCall($1, $2) }
  call_field { $$.val := "(member-access " & EmitCall($1, $2) & " " & $3 & ")" }
  recv_expression { $$.val := "(recv-expression " & $1 & ")" }
  peek_expression { $$.val := "(peek " & $1 & ")" }

primary_expr: { val : TEXT; }
  integer    { $$.val := $1 }
  hex        { $$.val := HexToDec($1) }
  bin_lit    { $$.val := BinToDec($1) }
  oct_lit    { $$.val := OctToDec($1) }
  based_lit  { $$.val := BasedToDec($1) }
  nondet     { $$.val := "(nondet)" }
  true       { $$.val := "#t" }
  false      { $$.val := "#f" }
  string_lit { $$.val := $1 }
  probe      { $$.val := "(probe " & $1 & ")" }
  cond_expr  { $$.val := "(cond-expr " & $1 & " " & $2 & " " & $3 & ")" }
  paren      { $$.val := $1 }
  val        { $$.val := "(val " & $1 & " " & $2 & ")" }
  rep        { $$.val := "(rep " & $1 & " " & $2 & ")" }
  decode     { $$.val := "(decode " & $1 & " " & $2 & ")" }
  first      { $$.val := "(first " & $1 & ")" }
  last       { $$.val := "(last " & $1 & ")" }
  bitsize    { $$.val := "(bitsize " & $1 & ")" }
  bytesize   { $$.val := "(bytesize " & $1 & ")" }
  abstract     { $$.val := "(abstract " & $1 & ")" }
  number       { $$.val := "(number " & $1 & ")" }
  unpack_typed { $$.val := "(unpack " & $1 & " " & $2 & ")" }
  reduce_add { $$.val := "(reduce-add " & $1 & " " & $2 & " " & $3 & ")" }
  reduce_mul { $$.val := "(reduce-mul " & $1 & " " & $2 & " " & $3 & ")" }
  reduce_and { $$.val := "(reduce-and " & $1 & " " & $2 & " " & $3 & ")" }
  reduce_or  { $$.val := "(reduce-or " & $1 & " " & $2 & " " & $3 & ")" }
  none       { $$.val := "(none)" }
  set_literal { $$.val := "(set-literal " & $1 & " " & $2 & ")" }
  array_constructor { $$.val := "(array-constructor (array-type " & $1 & " " & $2 & ") " & $3 & ")" }
  string_conv { $$.val := "(string-conv " & $1 & " " & $2 & ")" }
  record_constructor { $$.val := "(record-constructor " & $1 & "\n        " & $2 & ")" }
  record_constructor_pos { $$.val := "(record-constructor-positional " & $1 & " " & $2 & ")" }
  reduce_xor { $$.val := "(reduce-xor " & $1 & " " & $2 & " " & $3 & ")" }

field_init_list: { val : TEXT; }
  single { $$.val := "(field-init " & $1 & " " & $2 & ")" }
  cons   { $$.val := $1 & "\n        (field-init " & $2 & " " & $3 & ")" }

expr_list: { val : TEXT; }
  empty  { $$.val := "" }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

type_name: { val : TEXT; }
  ident     { $$.val := "(id " & $1 & ")" }
  qualified { $$.val := "(member-access " & $1 & " " & $2 & ")" }

lvalue: { val : TEXT; }
  ident    { $$.val := "(id " & $1 & ")" }
  field    { $$.val := "(member-access " & $1 & " " & $2 & ")" }
  array    { $$.val := "(array-access " & $1 & " " & $2 & ")" }
  range_slice { $$.val := "(array-slice " & $1 & " " & $2 & " " & $3 & ")" }
  bitrange { $$.val := "(bits " & $1 & " " & $2 & " " & $3 & ")" }

pragma_arg_list: { val : TEXT; }
  single { $$.val := $1 }
  cons   { $$.val := $1 & " " & $2 }

range: { val : TEXT; }
  range { $$.val := "(range " & $1 & " " & $2 & ")" }
  sugar { $$.val := "(range 0 (- " & $1 & " 1))" }
