(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastArray — Array indexed by CastOrdinal.

   Bounds are CHP-3 ordinal values (nat, int, or enum).
   Out-of-bounds access aborts.  Internally normalizes
   index by subtracting lo to get a zero-based offset. *)

INTERFACE CastArray;
IMPORT CastOrdinal;
IMPORT CastObject;

CONST Brand = "CastArray";

TYPE
  T <: Public;

  Public = CastObject.T OBJECT METHODS
    lo     () : CastOrdinal.T;
    hi     () : CastOrdinal.T;
    length () : CARDINAL;
    get    (idx : CastOrdinal.T) : CastObject.T;
    set    (idx : CastOrdinal.T; val : CastObject.T);
  END;

END CastArray.
