(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastSeq — Ghost sequence: seq of T.

   Ordered, append-only sequence of CHP-3 values.
   Ghost-only: erased at synthesis, available at simulation. *)

INTERFACE CastSeq;
IMPORT CastType;

CONST Brand = "CastSeq";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    len    ()             : CARDINAL;
    nth    (i : CARDINAL) : CastType.T;   (* aborts if i >= len *)
    append (val : CastType.T);
    concat (other : T);                    (* append all of other *)
  END;

PROCEDURE New () : T;
  (* Returns an empty sequence. *)

END CastSeq.
