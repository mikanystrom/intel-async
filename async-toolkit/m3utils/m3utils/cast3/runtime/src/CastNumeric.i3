(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastNumeric — Numeric ordinals: nat, int, bits, sbits.

   Arithmetic, bitwise, and shift operations.  All results are
   unbounded (CHP-3 rule: no intermediate overflow).  Truncation
   or range checking happens at assignment to a storage variable,
   not here.

   Parent of CastInt (-> CastNat), CastBits, CastSbits. *)

INTERFACE CastNumeric;
IMPORT CastOrdinal;

CONST Brand = "CastNumeric";

TYPE
  T <: CastOrdinal.T;

(* --- CHP-3 arithmetic (all return unbounded) --- *)

PROCEDURE Add (a, b : T) : T;
PROCEDURE Sub (a, b : T) : T;
PROCEDURE Mul (a, b : T) : T;
PROCEDURE Div (a, b : T) : T;           (* truncated, b=0 returns 0 *)
PROCEDURE Mod (a, b : T) : T;           (* truncated *)
PROCEDURE FloorDiv (a, b : T) : T;      (* floored, b=0 aborts *)
PROCEDURE FloorMod (a, b : T) : T;      (* floored *)
PROCEDURE Exp (a, b : T) : T;
PROCEDURE Neg (a : T) : T;
PROCEDURE Abs (a : T) : T;

(* --- CHP-3 bitwise --- *)

PROCEDURE And (a, b : T) : T;
PROCEDURE Or  (a, b : T) : T;
PROCEDURE Xor (a, b : T) : T;
PROCEDURE Not (a : T) : T;
PROCEDURE Lshift (a, b : T) : T;
PROCEDURE Rshift (a, b : T) : T;        (* sign-extending *)

(* --- CHP-3 predicates --- *)

PROCEDURE IsZero (a : T) : BOOLEAN;
PROCEDURE IsNeg  (a : T) : BOOLEAN;

END CastNumeric.
