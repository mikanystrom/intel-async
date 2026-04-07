(* Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE Main;

IMPORT Env, Fmt;
IMPORT ParseParams;
IMPORT Pathname;
IMPORT Process;
IMPORT Stdio;
IMPORT SchemeM3;
IMPORT SchemeStubs;
IMPORT ReadLine, SchemeReadLine;
IMPORT Debug;
IMPORT Scheme;
IMPORT Text;
IMPORT Thread;
IMPORT TextSeq;
IMPORT TextRd, SchemeInputPort;
IMPORT Wr;

(* Force compiled Scheme modules to be linked and registered *)
IMPORT CspcCompiled; <*NOWARN*>
<*FATAL Thread.Alerted*>
<*FATAL Wr.Failure*>

CONST
  Usage =
    "usage: cspc <command> [options]\n" &
    "\n" &
    "commands:\n" &
    "  build <file.sys>  [--slack N] [--verbose] [--run]\n" &
    "                     full pipeline: .sys to executable\n" &
    "  check <file.sys>   parse and validate .sys file\n" &
    "  parse <file.csp>  [--name CELL]\n" &
    "                     parse .csp to .scm on stdout\n" &
    "  repl  [PATH...]    interactive Scheme REPL (compiler loaded)\n" &
    "  eval  <expr>       evaluate Scheme expression (compiler loaded)\n" &
    "\n" &
    "legacy flags (no auto-load):\n" &
    "  -scm               raw Scheme REPL\n" &
    "  -e <expr>           evaluate Scheme expression\n";

PROCEDURE GetPaths(extras : TextSeq.T) : REF ARRAY OF Pathname.T =
  CONST
    fixed = ARRAY OF Pathname.T { "require", "m3" };
  VAR
    res := NEW(REF ARRAY OF Pathname.T, NUMBER(fixed) + extras.size());
  BEGIN
    FOR i := 0 TO NUMBER(fixed) - 1 DO
      res[i] := fixed[i]
    END;
    FOR i := NUMBER(fixed) TO extras.size() + NUMBER(fixed) - 1 DO
      res[i] := extras.remlo()
    END;
    RETURN res
  END GetPaths;

PROCEDURE EnsureM3UTILS() =
  (* If M3UTILS is not set, try to derive it from argv[0].
     cspc lives at $M3UTILS/csp/<TARGET>/cspc, so M3UTILS is
     four directories up from the binary. *)
  BEGIN
    IF Env.Get("M3UTILS") # NIL THEN RETURN END;
    (* Cannot reliably derive from argv[0] on all platforms;
       just report the error clearly. *)
    Debug.Error("M3UTILS environment variable is not set.\n" &
                "Set it to the m3utils directory, e.g.:\n" &
                "  export M3UTILS=/path/to/m3utils")
  END EnsureM3UTILS;

PROCEDURE InitScheme(extra : TextSeq.T) : SchemeM3.T
    RAISES { Scheme.E } =
  VAR scm : SchemeM3.T;
  BEGIN
    SchemeStubs.RegisterStubs();
    scm := NEW(SchemeM3.T).init(GetPaths(extra)^);
    RETURN scm
  END InitScheme;

PROCEDURE LoadSetup(scm : SchemeM3.T) RAISES { Scheme.E } =
  BEGIN
    EVAL scm.loadPort(NEW(SchemeInputPort.T).init(
           NEW(TextRd.T).init("(load \"src/setup.scm\")")))
  END LoadSetup;

PROCEDURE SchemeEval(scm : SchemeM3.T; expr : TEXT) RAISES { Scheme.E } =
  BEGIN
    EVAL scm.loadPort(NEW(SchemeInputPort.T).init(
           NEW(TextRd.T).init(expr)))
  END SchemeEval;

PROCEDURE SchemeQuote(t : TEXT) : TEXT =
  (* Escape a text for embedding in a Scheme string literal.
     Handles backslash and double-quote. *)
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

PROCEDURE DoBuild(pp : ParseParams.T) =
  VAR
    sysFile : TEXT;
    slack   : INTEGER := 1;
    verbose : BOOLEAN := FALSE;
    run     : BOOLEAN := FALSE;
    expr    : TEXT;
    scm     : SchemeM3.T;
    extra   := NEW(TextSeq.T).init();
  BEGIN
    TRY
      IF pp.keywordPresent("--slack") THEN
        slack := pp.getNextInt(0)
      END;
      IF pp.keywordPresent("--verbose") THEN
        verbose := TRUE
      END;
      IF pp.keywordPresent("--run") THEN
        run := TRUE
      END;
      pp.skipParsed();
      sysFile := pp.getNext();
      IF pp.next < NUMBER(pp.arg^) THEN
        pp.error("unknown option: " & pp.arg[pp.next])
      END
    EXCEPT
      ParseParams.Error => PrintUsage(); Process.Exit(1)
    END;

    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      LoadSetup(scm);
      SchemeEval(scm, "(load \"cspbuild.scm\")");
      expr := "(build-system! " & SchemeQuote(sysFile);
      IF slack # 1 THEN
        expr := expr & " 'slack " & Fmt.Int(slack)
      END;
      IF verbose THEN
        expr := expr & " 'verbose #t"
      END;
      IF run THEN
        expr := expr & " 'run #t"
      END;
      expr := expr & ")";
      SchemeEval(scm, expr)
    EXCEPT
      Scheme.E(err) => Debug.Error("cspc build: " & err)
    END
  END DoBuild;

PROCEDURE DoCheck(pp : ParseParams.T) =
  VAR
    sysFile : TEXT;
    scm     : SchemeM3.T;
    extra   := NEW(TextSeq.T).init();
  BEGIN
    TRY
      sysFile := pp.getNext()
    EXCEPT
      ParseParams.Error => PrintUsage(); Process.Exit(1)
    END;

    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      LoadSetup(scm);
      SchemeEval(scm, "(load \"cspbuild.scm\")");
      SchemeEval(scm,
        "(let ((sys (parse-sys-file " & SchemeQuote(sysFile) & ")))" &
        "  (validate-system! sys)" &
        "  (display \"ok\\n\"))");
    EXCEPT
      Scheme.E(err) => Debug.Error("cspc check: " & err)
    END
  END DoCheck;

PROCEDURE DoParse(pp : ParseParams.T) =
  VAR
    cspFile  : TEXT;
    cellName : TEXT := NIL;
    scm      : SchemeM3.T;
    extra    := NEW(TextSeq.T).init();
  BEGIN
    TRY
      IF pp.keywordPresent("--name") THEN
        cellName := pp.getNext()
      END;
      pp.skipParsed();
      cspFile := pp.getNext()
    EXCEPT
      ParseParams.Error => PrintUsage(); Process.Exit(1)
    END;

    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      (* Run cspfe directly via system(), no compiler load needed.
         Derive cspfe path using m3arch.sh, same as cspbuild.scm. *)
      VAR nameArg : TEXT;
          m3utils := SchemeQuote(Env.Get("M3UTILS"));
      BEGIN
        IF cellName # NIL THEN
          nameArg := " --name " & cellName
        ELSE
          nameArg := ""
        END;
        SchemeEval(scm,
          "(require-modules \"basic-defs\" \"m3\" \"display\")" &
          "(let* ((m3u " & m3utils & ")" &
          "       (raw (run-command (string-append m3u \"/m3arch.sh\")))" &
          "       (tgt (substring raw 0 (- (string-length raw) 1)))" &
          "       (cmd (string-append m3u \"/csp/cspparse/\" tgt" &
          "             \"/cspfe --scm" & nameArg & " \"" &
          "             " & SchemeQuote(cspFile) & "))" &
          "       (ret (system cmd)))" &
          "  (if (not (= ret 0))" &
          "      (error (string-append \"cspfe failed (exit \"" &
          "             (number->string ret) \")\"))))")
      END
    EXCEPT
      Scheme.E(err) => Debug.Error("cspc parse: " & err)
    END
  END DoParse;

PROCEDURE DoRepl(pp : ParseParams.T) =
  VAR
    scm   : SchemeM3.T;
    extra := NEW(TextSeq.T).init();
  BEGIN
    TRY
      pp.skipParsed();
      WITH n = NUMBER(pp.arg^) - pp.next DO
        FOR i := 0 TO n - 1 DO
          extra.addhi(pp.getNext())
        END
      END
    EXCEPT
      ParseParams.Error => PrintUsage(); Process.Exit(1)
    END;

    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      LoadSetup(scm);
      SchemeReadLine.MainLoop(NEW(ReadLine.Default).init(), scm)
    EXCEPT
      Scheme.E(err) => Debug.Error("cspc repl: " & err)
    END
  END DoRepl;

PROCEDURE DoEval(pp : ParseParams.T) =
  VAR
    expr  : TEXT;
    scm   : SchemeM3.T;
    extra := NEW(TextSeq.T).init();
  BEGIN
    TRY
      expr := pp.getNext()
    EXCEPT
      ParseParams.Error => PrintUsage(); Process.Exit(1)
    END;

    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      LoadSetup(scm);
      SchemeEval(scm, expr)
    EXCEPT
      Scheme.E(err) => Debug.Error("cspc eval: " & err)
    END
  END DoEval;

PROCEDURE PrintUsage() =
  BEGIN
    Wr.PutText(Stdio.stderr, Usage)
  END PrintUsage;

PROCEDURE Dispatch(pp : ParseParams.T) : BOOLEAN =
  (* Try subcommand dispatch.  Returns TRUE if a subcommand was handled. *)
  VAR subcmd : TEXT;
  BEGIN
    IF NUMBER(pp.arg^) < 2 THEN RETURN FALSE END;
    subcmd := pp.arg[1];
    IF Text.Equal(subcmd, "build") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoBuild(pp); RETURN TRUE
    ELSIF Text.Equal(subcmd, "check") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoCheck(pp); RETURN TRUE
    ELSIF Text.Equal(subcmd, "parse") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoParse(pp); RETURN TRUE
    ELSIF Text.Equal(subcmd, "repl") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoRepl(pp); RETURN TRUE
    ELSIF Text.Equal(subcmd, "eval") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoEval(pp); RETURN TRUE
    ELSE
      RETURN FALSE
    END
  END Dispatch;

VAR
  pp := NEW(ParseParams.T).init(Stdio.stderr);

BEGIN
  IF NOT Dispatch(pp) THEN
    (* Legacy mode: -scm / -e flags (no setup.scm auto-load) *)
    VAR
      doScheme := FALSE;
      evalExpr : TEXT := NIL;
      extra := NEW(TextSeq.T).init();
    BEGIN
      TRY
        doScheme := pp.keywordPresent("-scm");
        IF pp.keywordPresent("-e") THEN
          evalExpr := pp.getNext()
        END;
        pp.skipParsed();
        WITH n = NUMBER(pp.arg^) - pp.next DO
          FOR i := 0 TO n - 1 DO
            extra.addhi(pp.getNext())
          END
        END;
        pp.finish()
      EXCEPT
        ParseParams.Error => PrintUsage(); Process.Exit(1)
      END;

      IF doScheme OR evalExpr # NIL THEN
        SchemeStubs.RegisterStubs();
        TRY
          WITH scm = NEW(SchemeM3.T).init(GetPaths(extra)^) DO
            IF evalExpr # NIL THEN
              EVAL scm.loadPort(NEW(SchemeInputPort.T).init(NEW(TextRd.T).init(evalExpr)))
            END;
            IF doScheme THEN
              SchemeReadLine.MainLoop(NEW(ReadLine.Default).init(), scm)
            END
          END
        EXCEPT
          Scheme.E(err) => Debug.Error("Caught Scheme.E : " & err)
        END
      ELSE
        PrintUsage()
      END
    END
  END
END Main.
