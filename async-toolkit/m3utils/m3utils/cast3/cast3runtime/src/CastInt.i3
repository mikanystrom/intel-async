(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastInt — Checked signed integer: int[lo..hi].

   Assignment checks value against [lo..hi].  Out-of-range
   aborts.  Unbounded int has no range constraint.
   CastNat <: CastInt. *)

INTERFACE CastInt;
IMPORT CastNumeric;

CONST Brand = "CastInt";

TYPE T <: CastNumeric.T;

END CastInt.
