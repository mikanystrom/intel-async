(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastInt — Checked signed integer: int[lo..hi].

   Assignment checks value against [lo..hi].  Out-of-range is fatal.
   Unbounded int has lo = NIL, hi = NIL. *)

INTERFACE CastInt;
IMPORT Mpz;
IMPORT CastType;

CONST Brand = "CastInt";

TYPE
  T <: Public;

  Public = CastType.T OBJECT
    lo, hi : Mpz.T;             (* NIL for unbounded *)
  METHODS
    get () : Mpz.T;
    set (v : Mpz.T);            (* aborts if v not in [lo..hi] *)
  END;

PROCEDURE New (lo, hi, val : Mpz.T) : T;

PROCEDURE NewWidth (width : CARDINAL; val : Mpz.T) : T;
  (* Sugar for int[W]: lo = -2^(W-1), hi = 2^(W-1)-1. *)

PROCEDURE ToInteger (n : T) : INTEGER;

END CastInt.
