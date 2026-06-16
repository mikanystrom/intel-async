(* Copyright (c) 2026 Mika Nystrom.  All rights reserved.         *)
(* SPDX-License-Identifier: Apache-2.0                            *)

(* Grid2D -- 2D complex-valued grid with FFT support.

   Represents discretized mask and wafer-plane fields on an N x N
   power-of-two grid.  Provides in-place 2D FFT via row-then-column
   1D transforms using the cm3 fft library. *)

INTERFACE Grid2D;

IMPORT LongRealComplex AS C;

TYPE
  T <: Public;
  Public = OBJECT
  METHODS
    init (n: CARDINAL): T;
    (* Initialize an n x n grid (n must be a power of 2).
       All values are set to zero. *)

    size (): CARDINAL;
    (* Return the grid dimension n. *)

    get (i, j: CARDINAL): C.T;
    set (i, j: CARDINAL; READONLY val: C.T);

    getReal (i, j: CARDINAL): LONGREAL;
    setReal (i, j: CARDINAL; val: LONGREAL);

    copy (): T;
    (* Return a deep copy of this grid. *)

    clear ();
    (* Set all entries to zero. *)

    fftForward ();
    (* In-place 2D forward FFT. *)

    fftInverse ();
    (* In-place 2D inverse FFT (with 1/N^2 scaling). *)

    mulPointwise (other: T);
    (* Multiply this grid element-by-element with other (in place). *)

    intensity (): REF ARRAY OF REF ARRAY OF LONGREAL;
    (* Return |grid[i,j]|^2 for all i,j. *)
  END;

END Grid2D.
