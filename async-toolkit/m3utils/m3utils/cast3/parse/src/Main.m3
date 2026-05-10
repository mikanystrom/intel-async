MODULE Main;
IMPORT Params, FileRd, Rd, Wr, Thread, OSError, Text, Fmt, Process;
IMPORT cast3Tok, cast3LexExt, cast3ParseExt;
IMPORT Scheme, SchemeUtils;
FROM Stdio IMPORT stdout, stderr;
<* FATAL Wr.Failure, Thread.Alerted *>

(* -------------------------------------------------------------------
   Sanitise a token string: replace control characters with
   readable names so error messages are clean.
   ------------------------------------------------------------------- *)
PROCEDURE SanitiseToken(t: TEXT): TEXT =
  VAR r := ""; len := Text.Length(t); c: CHAR; allCtrl := TRUE;
  BEGIN
    FOR i := 0 TO len - 1 DO
      c := Text.GetChar(t, i);
      IF c = '\n' THEN r := r & "\\n"
      ELSIF c = '\r' THEN r := r & "\\r"
      ELSIF c = '\t' THEN r := r & "\\t"
      ELSIF ORD(c) < 32 THEN r := r & "?"
      ELSE r := r & Text.FromChar(c); allCtrl := FALSE
      END;
    END;
    IF allCtrl THEN RETURN "" END;
    IF Text.Length(r) > 40 THEN RETURN Text.Sub(r, 0, 37) & "..." END;
    RETURN r;
  END SanitiseToken;

(* -------------------------------------------------------------------
   Check whether a token is a CHP-3 reserved word.  Used to annotate
   error messages when a keyword is used where an identifier is expected.
   ------------------------------------------------------------------- *)
(* Reserved words per cast3-manual.tex Section 3 (Lexical Structure).
   This table must match the LRM exactly. *)
CONST ReservedWords = ARRAY OF TEXT {
  "abs", "abort", "abstract", "array", "as", "assert",
  "assume", "b2i", "begin", "bitsize", "bits", "bool",
  "by", "bytesize", "channel", "chp", "const",
  "decode", "div", "else", "end", "env", "exports",
  "external", "false", "first", "from",
  "ghost", "ghost_map", "ghost_option", "ghost_seq", "ghost_set",
  "gray", "guarantee",
  "i2b", "import", "in", "int", "interface", "invariant",
  "last", "log2", "max", "min", "mod",
  "module", "nat", "new", "nil", "none",
  "of", "onehot", "ord", "override",
  "pack", "port", "pragma", "pred", "print", "procedure",
  "process", "prs", "record", "rep", "represents", "reveal",
  "sbits", "set", "shared", "skip", "some",
  "string", "subcells", "succ", "task", "to", "true",
  "type", "unpack", "val", "var", "wait"
};

PROCEDURE IsReservedWord(t: TEXT): BOOLEAN =
  BEGIN
    FOR i := FIRST(ReservedWords) TO LAST(ReservedWords) DO
      IF Text.Equal(t, ReservedWords[i]) THEN RETURN TRUE END;
    END;
    RETURN FALSE;
  END IsReservedWord;

(* -------------------------------------------------------------------
   Custom lexer subclass that overrides error() to produce
   file:line:col: syntax error near 'token'
   ------------------------------------------------------------------- *)
TYPE
  MyLexer = cast3LexExt.T OBJECT
    fileName : TEXT := NIL;
  OVERRIDES
    error := MyError;
  END;

PROCEDURE MyError(self: MyLexer; message: TEXT) =
  VAR
    rd       := self.getRd();
    pos      : INTEGER;
    line     := 1;
    col      := 1;
    lastText : TEXT;
    tokenLen : INTEGER;
    scanTo   : INTEGER;
    msg      : TEXT;
  BEGIN
    TRY
      pos := Rd.Index(rd);
    EXCEPT ELSE
      pos := 0;
    END;

    (* Get the text of the last-scanned token *)
    TRY lastText := self.getText();
    EXCEPT ELSE lastText := NIL; END;

    IF lastText # NIL THEN tokenLen := Text.Length(lastText)
    ELSE tokenLen := 0 END;

    (* Compute the scan target: start of the offending token *)
    scanTo := pos - tokenLen;
    IF scanTo < 0 THEN scanTo := pos END;

    (* Scan from the start of the file to that position to compute
       line and column numbers *)
    TRY
      Rd.Seek(rd, 0);
      FOR i := 0 TO scanTo - 1 DO
        IF Rd.GetChar(rd) = '\n' THEN
          INC(line);
          col := 1;
        ELSE
          INC(col);
        END;
      END;
    EXCEPT
    | Rd.EndOfFile => (* ok — pos may overshoot on empty/short file *)
    | Rd.Failure   => (* fall back to pos-only *)
    END;

    (* Build the message in  file:line:col: ...  format *)
    IF self.fileName # NIL THEN
      msg := self.fileName & ":" & Fmt.Int(line) & ":" & Fmt.Int(col);
    ELSE
      msg := Fmt.Int(line) & ":" & Fmt.Int(col);
    END;

    (* Strip the "cast3Parse: " prefix (12 chars) from the generated
       message, if present, so we control the wording *)
    IF Text.Length(message) > 12
       AND Text.Equal(Text.Sub(message, 0, 12), "cast3Parse: ") THEN
      message := Text.Sub(message, 12);
    END;

    msg := msg & ": " & message;

    (* Append the found token, sanitising control characters.
       If the token is a reserved word, annotate the message to
       help the user understand they need a different name. *)
    IF lastText # NIL AND NOT Text.Empty(lastText) THEN
      VAR clean := SanitiseToken(lastText);
      BEGIN
        IF Text.Empty(clean) THEN
          msg := msg & " at end of input";
        ELSIF IsReservedWord(clean) THEN
          msg := msg & " near [reserved word: " & clean & "]";
        ELSE
          msg := msg & " near '" & clean & "'";
        END;
      END;
    END;

    Wr.PutText(stderr, msg & "\n");
    Wr.Flush(stderr);
    Process.Exit(2);
  END MyError;

(* ------------------------------------------------------------------- *)
VAR
  lexer  := NEW(MyLexer);
  parser := NEW(cast3ParseExt.T);
  rd     : Rd.T;
  fname  : TEXT;
  doLex  : BOOLEAN := FALSE;
  doScm  : BOOLEAN := TRUE;
  i : INTEGER;
BEGIN
  i := 1;
  WHILE i < Params.Count DO
    VAR arg := Params.Get(i);
    BEGIN
      IF Text.Equal(arg, "--lex") THEN
        doLex := TRUE;
      ELSIF Text.Equal(arg, "--sexp") THEN
        doScm := TRUE;
      ELSE
        fname := arg;
      END;
    END;
    INC(i);
  END;
  IF fname = NIL THEN
    Wr.PutText(stderr, "usage: cast3fe [--lex] [--sexp] <file.cast3>\n");
    Wr.Flush(stderr);
  ELSE
    TRY
      rd := FileRd.Open(fname);
      lexer.fileName := fname;
      EVAL lexer.setRd(rd);
      IF doLex THEN
        cast3Tok.Test(lexer);
      ELSE
        parser.setLex(lexer).parse().discard();
        IF doScm THEN
          TRY
            EVAL SchemeUtils.Write(parser.astResult, stdout, TRUE);
            Wr.PutText(stdout, "\n");
            Wr.Flush(stdout);
          EXCEPT
          | Scheme.E(msg) =>
              Wr.PutText(stderr, "cast3fe: write error: " & msg & "\n");
              Wr.Flush(stderr);
              Process.Exit(1);
          END;
        ELSE
          Wr.PutText(stdout, fname & ": syntax ok\n");
          Wr.Flush(stdout);
        END;
      END;
    EXCEPT
    | OSError.E =>
        Wr.PutText(stderr, "cast3fe: cannot open " & fname & "\n");
        Wr.Flush(stderr);
    END;
  END;
END Main.
