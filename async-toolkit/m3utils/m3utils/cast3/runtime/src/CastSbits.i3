(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastSbits — Truncating signed: sbits[W].

   Two's complement wrapping on overflow.  W-bit signed range. *)

INTERFACE CastSbits;
IMPORT CastNumeric;

CONST Brand = "CastSbits";

TYPE T <: CastNumeric.T;

END CastSbits.
