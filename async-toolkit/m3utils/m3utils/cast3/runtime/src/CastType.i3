(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastType — Root of the CHP-3 runtime type hierarchy.

   Every CHP-3 value at the foreign-function boundary is a
   CastType.T.  Subtypes provide type-specific access.

   Procedural interface: use ToInteger, ToMpz, TypeName, etc.
   for safe conversions that abort on type mismatch.  No
   exceptions — all errors are fatal (Process.Crash). *)

INTERFACE CastType;
IMPORT Mpz;

TYPE
  T = OBJECT METHODS
    typeName () : TEXT;
    toText   () : TEXT;       (* human-readable representation *)
  END;

(* --- Procedural utilities --- *)

PROCEDURE TypeName  (v : T) : TEXT;
  (* Returns v.typeName().  NIL-safe: returns "NIL" for v = NIL. *)

PROCEDURE IsNumeric (v : T) : BOOLEAN;
  (* TRUE for CastNat, CastInt, CastBits, CastSbits. *)

PROCEDURE Width     (v : T) : CARDINAL;
  (* Bit width for fixed-width types.  Aborts on string/bool/nil. *)

PROCEDURE ToInteger (v : T) : INTEGER;
  (* Extract value as M3 INTEGER.  Aborts if value doesn't fit
     or v is not numeric. *)

PROCEDURE ToMpz     (v : T) : Mpz.T;
  (* Extract value as unbounded Mpz.T.  Aborts if v is not numeric. *)

PROCEDURE IsTrue    (v : T) : BOOLEAN;
  (* v must be CastBool.  Aborts otherwise. *)

END CastType.
