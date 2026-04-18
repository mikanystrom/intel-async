(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastNat — Checked natural: nat[lo..hi].

   Assignment checks value against [lo..hi].  Out-of-range is fatal.
   Unbounded nat has lo = 0, hi = NIL (no upper bound). *)

INTERFACE CastNat;
IMPORT Mpz;
IMPORT CastType;

CONST Brand = "CastNat";

TYPE
  T <: Public;

  Public = CastType.T OBJECT
    lo, hi : Mpz.T;             (* range bounds; hi = NIL for unbounded *)
  METHODS
    get () : Mpz.T;
    set (v : Mpz.T);            (* aborts if v < lo or v > hi *)
  END;

(* --- Constructors --- *)

PROCEDURE New (lo, hi, val : Mpz.T) : T;
  (* hi = NIL for unbounded.  Aborts if val not in [lo..hi]. *)

PROCEDURE NewWidth (width : CARDINAL; val : Mpz.T) : T;
  (* Sugar for nat[W]: lo = 0, hi = 2^width - 1. *)

(* --- Extraction --- *)

PROCEDURE ToInteger (n : T) : INTEGER;
  (* Aborts if value doesn't fit in INTEGER. *)

END CastNat.
