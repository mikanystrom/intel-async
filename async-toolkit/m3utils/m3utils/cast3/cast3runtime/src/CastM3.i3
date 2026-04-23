(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastM3 — Conversions between CHP-3 values and M3 native types.

   This is the ONLY interface where M3 INTEGER, CARDINAL, TEXT,
   and BOOLEAN cross the Cast* boundary.  All other Cast*
   interfaces use CHP-3 types exclusively.

   All conversions that can fail abort with a descriptive message.
   No exceptions. *)

INTERFACE CastM3;
IMPORT CastOrdinal, CastNumeric, CastObject;
IMPORT CastRecord, CastArray, CastBits;

CONST Brand = "CastM3";

(* --- Ordinal <-> M3 integer --- *)

PROCEDURE ToInteger  (a : CastOrdinal.T) : INTEGER;   (* aborts on overflow *)
PROCEDURE ToCardinal (a : CastOrdinal.T) : CARDINAL;   (* aborts if neg or overflow *)
PROCEDURE FitsInteger (a : CastOrdinal.T) : BOOLEAN;

PROCEDURE FromInteger  (n : INTEGER)  : CastNumeric.T;
PROCEDURE FromCardinal (n : CARDINAL) : CastNumeric.T;

(* --- Bool <-> M3 BOOLEAN --- *)

PROCEDURE IsTrue   (a : CastObject.T) : BOOLEAN;       (* aborts if not bool *)
PROCEDURE FromBool (b : BOOLEAN) : CastObject.T;

(* --- String <-> M3 TEXT --- *)

PROCEDURE ToText   (a : CastObject.T) : TEXT;           (* aborts if not string *)
PROCEDURE FromText (t : TEXT) : CastObject.T;

(* --- Record conversions --- *)
PROCEDURE PackRecord   (r : CastRecord.T) : CastBits.T;
  (* Pack record fields MSB-first into a bitvector.
     Field order is the declaration order from the record type. *)

PROCEDURE UnpackRecord (bits : CastBits.T; template : CastRecord.T)
  : CastRecord.T;
  (* Unpack a bitvector into record fields using template's layout. *)

(* --- Array conversions --- *)
PROCEDURE PackArray   (a : CastArray.T) : CastBits.T;
  (* Pack array elements into a bitvector.
     Element [lo] occupies the MSB positions. *)

PROCEDURE UnpackArray (bits : CastBits.T; template : CastArray.T)
  : CastArray.T;
  (* Unpack a bitvector into array elements using template's layout. *)

END CastM3.
