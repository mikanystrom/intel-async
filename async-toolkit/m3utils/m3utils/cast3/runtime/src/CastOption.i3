(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastOption — Ghost option: option T.

   Either some(val) or none.
   Ghost-only: erased at synthesis, available at simulation. *)

INTERFACE CastOption;
IMPORT CastType;

CONST Brand = "CastOption";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    isSome () : BOOLEAN;
    isNone () : BOOLEAN;
    unwrap () : CastType.T;     (* aborts if none *)
  END;

PROCEDURE Some (val : CastType.T) : T;
PROCEDURE None ()                 : T;

END CastOption.
