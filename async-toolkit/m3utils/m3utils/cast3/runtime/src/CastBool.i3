(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastBool — Boolean: bool.

   Two values: true and false.  Not implicitly convertible to integer;
   use b2i/i2b at the CHP-3 level, or IsTrue/FromBool here. *)

INTERFACE CastBool;
IMPORT CastType;

CONST Brand = "CastBool";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    get () : BOOLEAN;
    set (v : BOOLEAN);
  END;

PROCEDURE New      (val : BOOLEAN) : T;
PROCEDURE FromBool (b   : BOOLEAN) : T;  (* alias for New *)
PROCEDURE IsTrue   (b   : T)      : BOOLEAN;

END CastBool.
