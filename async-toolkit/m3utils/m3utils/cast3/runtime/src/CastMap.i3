(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastMap — Ghost map: map from K to V.

   Finite mapping from CHP-3 values to CHP-3 values.
   Ghost-only: erased at synthesis, available at simulation. *)

INTERFACE CastMap;
IMPORT CastType;

CONST Brand = "CastMap";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    has (key : CastType.T)                    : BOOLEAN;
    get (key : CastType.T)                    : CastType.T;  (* aborts if !has *)
    put (key : CastType.T; val : CastType.T);
    size ()                                   : CARDINAL;
  END;

PROCEDURE New () : T;
  (* Returns an empty map. *)

END CastMap.
