(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastOption — Ghost option: nullable value.

   Not synthesizable. *)

INTERFACE CastOption;
IMPORT CastObject;

CONST Brand = "CastOption";

TYPE
  T <: Public;

  Public = CastObject.T OBJECT METHODS
    isSome () : BOOLEAN;
    isNone () : BOOLEAN;
    unwrap () : CastObject.T;  (* aborts if none *)
  END;

PROCEDURE Some (val : CastObject.T) : T;
PROCEDURE None () : T;

END CastOption.
