(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastBits — Truncating unsigned: bits[W].

   Assignment truncates to W bits (mod 2^W).  No runtime error. *)

INTERFACE CastBits;
IMPORT Mpz;
IMPORT Word;
IMPORT CastType;

CONST Brand = "CastBits";

TYPE
  T <: Public;

  Public = CastType.T OBJECT
    width : CARDINAL;
  METHODS
    get () : Mpz.T;
    set (v : Mpz.T);            (* truncates to width bits *)
  END;

PROCEDURE New (width : CARDINAL; val : Mpz.T) : T;

PROCEDURE ToCardinal (b : T) : Word.T;
  (* Aborts if width > BITSIZE(Word.T). *)

PROCEDURE ToInteger (b : T) : INTEGER;
  (* Unsigned interpretation; aborts on overflow. *)

END CastBits.
