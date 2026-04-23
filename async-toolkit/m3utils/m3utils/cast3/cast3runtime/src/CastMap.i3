(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastMap — Ghost map: map from K to V.

   Key-value lookup for specification.  Not synthesizable. *)

INTERFACE CastMap;
IMPORT CastObject;

CONST Brand = "CastMap";

TYPE
  T <: Public;

  Public = CastObject.T OBJECT METHODS
    has (key : CastObject.T) : BOOLEAN;
    get (key : CastObject.T) : CastObject.T;
    put (key : CastObject.T; val : CastObject.T);
  END;

END CastMap.
