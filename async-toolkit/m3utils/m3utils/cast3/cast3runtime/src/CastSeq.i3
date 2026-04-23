(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastSeq — Ghost sequence: seq of T.

   Ordered sequence for specification.  Not synthesizable. *)

INTERFACE CastSeq;
IMPORT CastObject;

CONST Brand = "CastSeq";

TYPE
  T <: Public;

  Public = CastObject.T OBJECT METHODS
    len    () : CARDINAL;
    nth    (i : CARDINAL) : CastObject.T;
    append (val : CastObject.T);
  END;

END CastSeq.
