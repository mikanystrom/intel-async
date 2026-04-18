(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastArray — Fixed-range array: array [lo..hi] of T.

   Bounds checking: accessing out-of-bounds is fatal.
   Elements are CastType.T (homogeneous element type). *)

INTERFACE CastArray;
IMPORT CastType;

CONST Brand = "CastArray";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    lo      () : INTEGER;
    hi      () : INTEGER;
    length  () : CARDINAL;
    get     (i : INTEGER) : CastType.T;  (* aborts if out of bounds *)
    set     (i : INTEGER; val : CastType.T);
  END;

PROCEDURE New (lo, hi : INTEGER) : T;
  (* Creates array with elements initialized to NIL. *)

END CastArray.
