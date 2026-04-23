(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastEnum — Enumeration value.

   Ordinal (can index arrays, compare, succ/pred) but not
   numeric (no arithmetic or bitwise). *)

INTERFACE CastEnum;
IMPORT CastOrdinal;

CONST Brand = "CastEnum";

TYPE T <: CastOrdinal.T;

END CastEnum.
