(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastSbits — Truncating signed: sbits[W].

   Two's complement wrapping on overflow.  W-bit signed range. *)

INTERFACE CastSbits;
IMPORT Mpz;
IMPORT CastType;

CONST Brand = "CastSbits";

TYPE
  T <: Public;

  Public = CastType.T OBJECT
    width : CARDINAL;
  METHODS
    get () : Mpz.T;             (* signed value in [-2^(W-1)..2^(W-1)-1] *)
    set (v : Mpz.T);            (* wraps to W-bit signed range *)
  END;

PROCEDURE New (width : CARDINAL; val : Mpz.T) : T;

PROCEDURE ToInteger (s : T) : INTEGER;
  (* Signed interpretation; aborts if width > BITSIZE(INTEGER). *)

END CastSbits.
