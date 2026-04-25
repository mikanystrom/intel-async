(* Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE Main;

IMPORT Env;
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

(* IMPORT CspcCompiled; -- disabled until mscheme symbol interning is fixed.
   CspcCompiled registers compiled Scheme modules from cspclib.
   When setup.scm calls (load "cspc.scm") → (load "visit.scm") etc.,
   mscheme uses the compiled versions instead of interpreting .scm files. *)
<*FATAL Thread.Alerted*>
<*FATAL Wr.Failure*>

CONST
  Usage =
    "usage: cast3c <command> [options]\n" &
    "\n" &
    "commands:\n" &
    "  -c <file.cast3> [-I <dir>]... [-search p1:p2:...] [-o <outdir>]\n" &
    "                       compile one .cast3 file to M3\n" &
    "  -topology <file.cast3> [-search p1:p2:...] [-o <outdir>]\n" &
    "                       generate top-level wiring module\n" &
    "  -gen-types [-o <outdir>] <file.imports>...\n" &
    "                       generate UIntN type modules from .imports\n" &
    "  compile <file.cast3> [--verbose]\n" &
    "                       compile CAST-3 source (legacy)\n" &
    "  repl  [PATH...]      interactive Scheme REPL (compiler loaded)\n" &
    "  eval  <expr>         evaluate Scheme expression (compiler loaded)\n" &
    "\n" &
    "legacy flags (no auto-load):\n" &
    "  -scm                 raw Scheme REPL\n" &
    "  -e <expr>            evaluate Scheme expression\n";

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
  BEGIN
    IF Env.Get("M3UTILS") # NIL THEN RETURN END;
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
  VAR m3u := Env.Get("M3UTILS");
  BEGIN
    IF m3u = NIL THEN m3u := "." END;
    EVAL scm.loadPort(NEW(SchemeInputPort.T).init(
           NEW(TextRd.T).init(
             "(load \"" & m3u & "/cast3/cast3c/src/setup.scm\")")))
  END LoadSetup;

PROCEDURE SchemeEval(scm : SchemeM3.T; expr : TEXT) RAISES { Scheme.E } =
  BEGIN
    EVAL scm.loadPort(NEW(SchemeInputPort.T).init(
           NEW(TextRd.T).init(expr)))
  END SchemeEval;

PROCEDURE SplitColon(s : TEXT; seq : TextSeq.T) =
  (* Split "a:b:c" into individual directory entries *)
  VAR start := 0; len := Text.Length(s);
  BEGIN
    FOR i := 0 TO len - 1 DO
      IF Text.GetChar(s, i) = ':' THEN
        IF i > start THEN
          seq.addhi(Text.Sub(s, start, i - start))
        END;
        start := i + 1
      END
    END;
    IF start < len THEN
      seq.addhi(Text.Sub(s, start, len - start))
    END
  END SplitColon;

PROCEDURE DoCompileOne(pp : ParseParams.T) =
  VAR
    castFile : TEXT;
    outDir   : TEXT := "build/src";
    searchPaths := NEW(TextSeq.T).init();
    scm : SchemeM3.T;
    extra := NEW(TextSeq.T).init();
    expr : TEXT;
  BEGIN
    TRY
      castFile := pp.getNext();
      WHILE pp.next < NUMBER(pp.arg^) DO
        IF Text.Equal(pp.arg[pp.next], "-I") THEN
          pp.parsed[pp.next] := TRUE;
          INC(pp.next);
          searchPaths.addhi(pp.getNext())
        ELSIF Text.Equal(pp.arg[pp.next], "-search") THEN
          pp.parsed[pp.next] := TRUE;
          INC(pp.next);
          SplitColon(pp.getNext(), searchPaths)
        ELSIF Text.Equal(pp.arg[pp.next], "-o") THEN
          pp.parsed[pp.next] := TRUE;
          INC(pp.next);
          outDir := pp.getNext()
        ELSE
          EXIT
        END
      END
    EXCEPT
      ParseParams.Error => PrintUsage(); Process.Exit(1)
    END;

    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      LoadSetup(scm);
      (* Build the Scheme call: (cast3c-compile-one! "file" '("dir"...) "outdir") *)
      expr := "(cast3c-compile-one! \"" & castFile & "\" (list";
      FOR i := 0 TO searchPaths.size() - 1 DO
        expr := expr & " \"" & searchPaths.get(i) & "\""
      END;
      expr := expr & ") \"" & outDir & "\")";
      SchemeEval(scm, expr)
    EXCEPT
      Scheme.E(err) => Debug.Error("cast3c -c: " & err)
    END
  END DoCompileOne;

PROCEDURE DoTopology(pp : ParseParams.T) =
  VAR
    castFile : TEXT;
    outDir   : TEXT := "build/src";
    searchPaths := NEW(TextSeq.T).init();
    scm : SchemeM3.T;
    extra := NEW(TextSeq.T).init();
    expr : TEXT;
  BEGIN
    TRY
      castFile := pp.getNext();
      WHILE pp.next < NUMBER(pp.arg^) DO
        IF Text.Equal(pp.arg[pp.next], "-I") THEN
          pp.parsed[pp.next] := TRUE; INC(pp.next);
          searchPaths.addhi(pp.getNext())
        ELSIF Text.Equal(pp.arg[pp.next], "-search") THEN
          pp.parsed[pp.next] := TRUE; INC(pp.next);
          SplitColon(pp.getNext(), searchPaths)
        ELSIF Text.Equal(pp.arg[pp.next], "-o") THEN
          pp.parsed[pp.next] := TRUE; INC(pp.next);
          outDir := pp.getNext()
        ELSE EXIT END
      END
    EXCEPT ParseParams.Error => PrintUsage(); Process.Exit(1) END;
    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      LoadSetup(scm);
      expr := "(cast3c-topology-one! \"" & castFile & "\" (list";
      FOR i := 0 TO searchPaths.size() - 1 DO
        expr := expr & " \"" & searchPaths.get(i) & "\""
      END;
      expr := expr & ") \"" & outDir & "\")";
      SchemeEval(scm, expr)
    EXCEPT Scheme.E(err) => Debug.Error("cast3c -topology: " & err) END
  END DoTopology;

PROCEDURE DoGenTypes(pp : ParseParams.T) =
  VAR
    outDir : TEXT := "build/src";
    files := NEW(TextSeq.T).init();
    scm : SchemeM3.T;
    extra := NEW(TextSeq.T).init();
    expr : TEXT;
  BEGIN
    TRY
      WHILE pp.next < NUMBER(pp.arg^) DO
        IF Text.Equal(pp.arg[pp.next], "-o") THEN
          pp.parsed[pp.next] := TRUE; INC(pp.next);
          outDir := pp.getNext()
        ELSE
          files.addhi(pp.getNext())
        END
      END
    EXCEPT ParseParams.Error => PrintUsage(); Process.Exit(1) END;
    IF files.size() = 0 THEN
      PrintUsage(); Process.Exit(1)
    END;
    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      LoadSetup(scm);
      expr := "(cast3c-gen-types! (list";
      FOR i := 0 TO files.size() - 1 DO
        expr := expr & " \"" & files.get(i) & "\""
      END;
      expr := expr & ") \"" & outDir & "\")";
      SchemeEval(scm, expr)
    EXCEPT Scheme.E(err) => Debug.Error("cast3c -gen-types: " & err) END
  END DoGenTypes;

PROCEDURE DoCompile(pp : ParseParams.T) =
  VAR
    castFile : TEXT;
    verbose  : BOOLEAN := FALSE;
    scm      : SchemeM3.T;
    extra    := NEW(TextSeq.T).init();
  BEGIN
    TRY
      IF pp.keywordPresent("--verbose") THEN
        verbose := TRUE
      END;
      pp.skipParsed();
      castFile := pp.getNext();
      IF pp.next < NUMBER(pp.arg^) THEN
        pp.error("unknown option: " & pp.arg[pp.next])
      END
    EXCEPT
      ParseParams.Error => PrintUsage(); Process.Exit(1)
    END;

    (* suppress unused variable warning *)
    EVAL castFile;
    EVAL verbose;

    EnsureM3UTILS();
    TRY
      scm := InitScheme(extra);
      LoadSetup(scm);
      SchemeEval(scm,
        "(display \"cast3c compile: not yet implemented\")" &
        "(newline)")
    EXCEPT
      Scheme.E(err) => Debug.Error("cast3c compile: " & err)
    END
  END DoCompile;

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
      Scheme.E(err) => Debug.Error("cast3c repl: " & err)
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
      Scheme.E(err) => Debug.Error("cast3c eval: " & err)
    END
  END DoEval;

PROCEDURE PrintUsage() =
  BEGIN
    Wr.PutText(Stdio.stderr, Usage)
  END PrintUsage;

PROCEDURE Dispatch(pp : ParseParams.T) : BOOLEAN =
  VAR subcmd : TEXT;
  BEGIN
    IF NUMBER(pp.arg^) < 2 THEN RETURN FALSE END;
    subcmd := pp.arg[1];
    IF Text.Equal(subcmd, "-c") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoCompileOne(pp); RETURN TRUE
    ELSIF Text.Equal(subcmd, "-topology") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoTopology(pp); RETURN TRUE
    ELSIF Text.Equal(subcmd, "-gen-types") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoGenTypes(pp); RETURN TRUE
    ELSIF Text.Equal(subcmd, "compile") THEN
      pp.parsed[1] := TRUE; pp.next := 2;
      DoCompile(pp); RETURN TRUE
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
