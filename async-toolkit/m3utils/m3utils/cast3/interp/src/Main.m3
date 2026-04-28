(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE Main;

IMPORT ParseParams;
IMPORT Process;
IMPORT Stdio;
IMPORT SchemeM3;
IMPORT SchemeStubs;
IMPORT ReadLine, SchemeReadLine;
IMPORT Scheme;
IMPORT Text;
IMPORT TextRd, SchemeInputPort;
IMPORT Wr, Thread;

<*FATAL Thread.Alerted*>
<*FATAL Wr.Failure*>

CONST
  Usage =
    "usage: cast3interp <command> [options]\n" &
    "\n" &
    "commands:\n" &
    "  run <file.cast3>   elaborate and interpret\n" &
    "  repl               interactive Scheme REPL\n" &
    "  eval <expr>        evaluate Scheme expression\n";

PROCEDURE InitScheme() : SchemeM3.T RAISES { Scheme.E } =
  VAR scm : SchemeM3.T;
  BEGIN
    SchemeStubs.RegisterStubs();
    scm := NEW(SchemeM3.T).init(ARRAY OF TEXT { "require", "basic-defs", "m3", "hashtable", "set", "display" });
    RETURN scm
  END InitScheme;

PROCEDURE SchemeEval(scm : SchemeM3.T; expr : TEXT) RAISES { Scheme.E } =
  BEGIN
    EVAL scm.loadPort(NEW(SchemeInputPort.T).init(
           NEW(TextRd.T).init(expr)))
  END SchemeEval;

PROCEDURE SchemeQuote(t : TEXT) : TEXT =
  VAR r := "";
      n := Text.Length(t);
  BEGIN
    FOR i := 0 TO n - 1 DO
      VAR c := Text.GetChar(t, i);
      BEGIN
        IF c = '\\' OR c = '"' THEN
          r := r & "\\" & Text.FromChar(c)
        ELSE
          r := r & Text.FromChar(c)
        END
      END
    END;
    RETURN "\"" & r & "\""
  END SchemeQuote;

PROCEDURE DoRun(pp : ParseParams.T) =
  VAR
    inputFile : TEXT;
    scm       : SchemeM3.T;
  BEGIN
    TRY
      pp.skipParsed();
      inputFile := pp.getNext()
    EXCEPT
      ParseParams.Error =>
        Wr.PutText(Stdio.stderr, Usage);
        Process.Exit(1)
    END;

    TRY
      scm := InitScheme();
      SchemeEval(scm, "(load " & SchemeQuote(inputFile) & ")");
    EXCEPT
      Scheme.E(err) =>
        Wr.PutText(Stdio.stderr, "cast3interp: " & err & "\n");
        Process.Exit(2)
    END
  END DoRun;

PROCEDURE DoRepl(<*UNUSED*> pp : ParseParams.T) =
  VAR scm : SchemeM3.T;
  BEGIN
    TRY
      scm := InitScheme();
      SchemeReadLine.MainLoop(NEW(ReadLine.Default).init(), scm)
    EXCEPT
      Scheme.E(err) =>
        Wr.PutText(Stdio.stderr, "cast3interp: " & err & "\n");
        Process.Exit(2)
    END
  END DoRepl;

PROCEDURE DoEval(pp : ParseParams.T) =
  VAR
    expr : TEXT;
    scm  : SchemeM3.T;
  BEGIN
    TRY
      expr := pp.getNext()
    EXCEPT
      ParseParams.Error =>
        Wr.PutText(Stdio.stderr, Usage);
        Process.Exit(1)
    END;

    TRY
      scm := InitScheme();
      SchemeEval(scm, expr)
    EXCEPT
      Scheme.E(err) =>
        Wr.PutText(Stdio.stderr, "cast3interp: " & err & "\n");
        Process.Exit(2)
    END
  END DoEval;

VAR
  pp := NEW(ParseParams.T).init(Stdio.stderr);
  subcmd : TEXT;

BEGIN
  TRY
    IF NUMBER(pp.arg^) < 2 THEN
      Wr.PutText(Stdio.stderr, Usage);
      Process.Exit(1)
    END;

    subcmd := pp.arg[1];
    pp.parsed[1] := TRUE;
    pp.next := 2;

    IF Text.Equal(subcmd, "run") THEN
      DoRun(pp)
    ELSIF Text.Equal(subcmd, "repl") THEN
      DoRepl(pp)
    ELSIF Text.Equal(subcmd, "eval") THEN
      DoEval(pp)
    ELSE
      Wr.PutText(Stdio.stderr, "unknown command: " & subcmd & "\n");
      Wr.PutText(Stdio.stderr, Usage);
      Process.Exit(1)
    END
  EXCEPT
  | Wr.Failure => Process.Exit(3)
  | Thread.Alerted => Process.Exit(3)
  END
END Main.
