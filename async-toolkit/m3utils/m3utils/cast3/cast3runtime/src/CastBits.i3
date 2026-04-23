(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastBits — Truncating unsigned: bits[W].

   Assignment truncates to W bits (mod 2^W).  No runtime error. *)

INTERFACE CastBits;
IMPORT CastNumeric;

CONST Brand = "CastBits";

TYPE T <: CastNumeric.T;

END CastBits.
