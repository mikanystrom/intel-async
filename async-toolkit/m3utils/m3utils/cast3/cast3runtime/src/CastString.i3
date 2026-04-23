(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastString — Variable-length character sequence.

   Not fixed-width.  Not synthesizable.  Uses M3 TEXT
   internally; access via CastM3.ToText/FromText. *)

INTERFACE CastString;
IMPORT CastObject;

CONST Brand = "CastString";

TYPE T <: CastObject.T;

END CastString.
