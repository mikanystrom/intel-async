MODULE Main;
IMPORT Params, FileRd, Rd, Wr, Thread, OSError, Text;
IMPORT cast3Tok, cast3LexExt, cast3ParseExt;
FROM Stdio IMPORT stdout, stderr;
<* FATAL Wr.Failure, Thread.Alerted *>

VAR
  lexer  := NEW(cast3LexExt.T);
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
      EVAL lexer.setRd(rd);
      IF doLex THEN
        cast3Tok.Test(lexer);
      ELSE
        parser.setLex(lexer).parse().discard();
        IF doScm THEN
          Wr.PutText(stdout, parser.scmResult & "\n");
          Wr.Flush(stdout);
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
