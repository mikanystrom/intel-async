(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastObject — Root of the CHP-3 runtime value hierarchy.

   Every CHP-3 value at the foreign-function boundary is a
   CastObject.T. *)

INTERFACE CastObject;

CONST Brand = "CastObject";

TYPE
  T = OBJECT METHODS
    typeName () : TEXT;
    toText   () : TEXT;
  END;

END CastObject.
