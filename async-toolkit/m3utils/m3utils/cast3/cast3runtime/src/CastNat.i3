(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastNat — Checked natural: nat[lo..hi], lo >= 0.

   Subtype of CastInt.  Assignment checks non-negative range.
   Unbounded nat has no upper bound. *)

INTERFACE CastNat;
IMPORT CastInt;

CONST Brand = "CastNat";

TYPE T <: CastInt.T;

END CastNat.
