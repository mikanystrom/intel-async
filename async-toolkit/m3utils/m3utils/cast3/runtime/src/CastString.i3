(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastString — String.

   Variable-length character sequence.  Not fixed-width.
   Uses M3 TEXT internally. *)

INTERFACE CastString;
IMPORT CastType;

CONST Brand = "CastString";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    get () : TEXT;
    set (v : TEXT);
  END;

PROCEDURE New      (val : TEXT) : T;
PROCEDURE FromText (t   : TEXT) : T;  (* alias for New *)

END CastString.
