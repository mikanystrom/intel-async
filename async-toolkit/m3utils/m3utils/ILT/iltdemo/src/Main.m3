(* Copyright (c) 2026 Mika Nystrom.  All rights reserved.         *)
(* SPDX-License-Identifier: Apache-2.0                            *)

(* ILT demo: sub-wavelength contact array optimization.

   Nine 150nm contact holes (3x3 pixels at 50nm pitch) arranged in
   a 3x3 grid with 400nm center-to-center spacing.  At NA=0.60 and
   lambda=193nm, each contact is below the diffraction limit.  The
   optimizer synthesizes non-obvious mask features (SRAFs) to print
   them accurately.

   Writes gnuplot-compatible data files to doc/ for visualization. *)

MODULE Main;

IMPORT Grid2D, Litho, IO, Fmt, Wr, FileWr, OSError, Thread;

<* FATAL OSError.E, Wr.Failure, Thread.Alerted *>

CONST
  N         = 64;             (* grid dimension *)
  NA        = 0.60D0;         (* numerical aperture -- low to stress ILT *)
  Lambda    = 193.0D0;        (* ArF wavelength in nm *)
  Pitch     = 50.0D0;         (* grid cell pitch in nm *)
  Steepness = 15.0D0;         (* sigmoid steepness -- soft for sub-res *)
  Threshold = 0.3D0;          (* resist threshold *)
  Alpha     = 0.2D0;          (* gradient descent step size *)
  NIter     = 1000;           (* number of iterations *)
  Spacing   = 8;              (* center-to-center spacing in pixels *)

(* Place a (2*half+1) x (2*half+1) bright contact on the grid. *)

PROCEDURE PlaceContact (t: Grid2D.T; ci, cj, half: CARDINAL) =
  BEGIN
    FOR i := ci - half TO ci + half DO
      FOR j := cj - half TO cj + half DO
        t.setReal(i, j, 1.0D0);
      END;
    END;
  END PlaceContact;

(* Build a 3x3 array of 150nm contacts, 400nm center spacing. *)

PROCEDURE MakeTarget (): Grid2D.T =
  VAR
    t  := NEW(Grid2D.T).init(N);
    cx := N DIV 2;
    cy := N DIV 2;
  BEGIN
    FOR di := -1 TO 1 DO
      FOR dj := -1 TO 1 DO
        PlaceContact(t, cx + di * Spacing, cy + dj * Spacing, 1);
      END;
    END;
    RETURN t;
  END MakeTarget;

(* Write a 2D LONGREAL array as a gnuplot matrix file. *)

PROCEDURE WriteMatrix (filename: TEXT;
                       data: REF ARRAY OF REF ARRAY OF LONGREAL) =
  VAR wr := FileWr.Open(filename);
  BEGIN
    FOR i := 0 TO LAST(data^) DO
      FOR j := 0 TO LAST(data[i]^) DO
        IF j > 0 THEN Wr.PutText(wr, " "); END;
        Wr.PutText(wr, Fmt.LongReal(data[i][j], Fmt.Style.Fix, 6));
      END;
      Wr.PutText(wr, "\n");
    END;
    Wr.Close(wr);
  END WriteMatrix;

(* Write a Grid2D (real part) as a gnuplot matrix file. *)

PROCEDURE WriteMask (filename: TEXT; mask: Grid2D.T) =
  VAR
    wr := FileWr.Open(filename);
    n  := mask.size();
  BEGIN
    FOR i := 0 TO n - 1 DO
      FOR j := 0 TO n - 1 DO
        IF j > 0 THEN Wr.PutText(wr, " "); END;
        Wr.PutText(wr, Fmt.LongReal(mask.getReal(i, j), Fmt.Style.Fix, 6));
      END;
      Wr.PutText(wr, "\n");
    END;
    Wr.Close(wr);
  END WriteMask;

VAR
  target  : Grid2D.T;
  mask    : Grid2D.T;
  litho   : Litho.T;
  params  : Litho.Params;
  c       : LONGREAL;
  ai      : REF ARRAY OF REF ARRAY OF LONGREAL;
  riUnopt : REF ARRAY OF REF ARRAY OF LONGREAL;
  riOpt   : REF ARRAY OF REF ARRAY OF LONGREAL;
  convWr  : Wr.T;

BEGIN
  IO.Put("ILT Demo: 3x3 sub-wavelength contact array\n");
  IO.Put("  grid=" & Fmt.Int(N) & "x" & Fmt.Int(N)
         & "  NA=" & Fmt.LongReal(NA, Fmt.Style.Fix, 2)
         & "  lambda=" & Fmt.LongReal(Lambda, Fmt.Style.Fix, 1) & "nm"
         & "  pitch=" & Fmt.LongReal(Pitch, Fmt.Style.Fix, 1) & "nm\n");
  IO.Put("  contact=150nm  spacing=400nm"
         & "  resolution~" & Fmt.Int(ROUND(0.5D0 * Lambda / NA)) & "nm\n\n");

  target := MakeTarget();

  params := Litho.Params{n := N, na := NA, lambda := Lambda,
                         pitch := Pitch, steepness := Steepness,
                         threshold := Threshold};

  litho := NEW(Litho.T).init(params, target);

  (* Unoptimized imaging *)
  ai := litho.aerialIntensity(target);
  riUnopt := litho.resist(ai);
  IO.Put("Unoptimized cost = "
         & Fmt.LongReal(litho.cost(target), Fmt.Style.Sci, 4) & "\n");

  (* Optimize with gradient descent *)
  mask := target.copy();
  convWr := FileWr.Open("doc/convergence.dat");

  IO.Put("\nIteration    Cost\n");
  IO.Put("---------    ----\n");

  FOR iter := 0 TO NIter DO
    IF iter MOD 10 = 0 THEN
      c := litho.cost(mask);
      Wr.PutText(convWr,
                  Fmt.Int(iter) & " "
                  & Fmt.LongReal(c, Fmt.Style.Sci, 6) & "\n");
      IF iter MOD 100 = 0 THEN
        IO.Put(Fmt.Pad(Fmt.Int(iter), 5)
               & "        "
               & Fmt.LongReal(c, Fmt.Style.Sci, 4) & "\n");
      END;
    END;
    IF iter < NIter THEN
      mask := litho.step(mask, Alpha);
    END;
  END;

  Wr.Close(convWr);

  (* Optimized imaging *)
  ai := litho.aerialIntensity(mask);
  riOpt := litho.resist(ai);
  IO.Put("\nFinal cost = "
         & Fmt.LongReal(litho.cost(mask), Fmt.Style.Sci, 4) & "\n");

  (* Write data files for gnuplot *)
  WriteMask("doc/target.dat", target);
  WriteMatrix("doc/unopt-aerial.dat", litho.aerialIntensity(target));
  WriteMatrix("doc/unopt-resist.dat", riUnopt);
  WriteMask("doc/opt-mask.dat", mask);
  WriteMatrix("doc/opt-aerial.dat", ai);
  WriteMatrix("doc/opt-resist.dat", riOpt);

  IO.Put("Data files written to doc/\n");
END Main.
