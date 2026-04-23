(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

INTERFACE CastIntRep;
<*NOWARN*>IMPORT CastOrdinalRep;  (* pull in REVEAL of CastOrdinal.T *)
IMPORT CastNumeric, CastInt, Mpz;

REVEAL CastInt.T = CastNumeric.T BRANDED CastInt.Brand OBJECT
  val       : Mpz.T   := NIL;
  hasLo     : BOOLEAN  := FALSE;
  hasHi     : BOOLEAN  := FALSE;
  lo, hi    : Mpz.T   := NIL;
OVERRIDES
  typeName := TN;
  toText   := TT;
  getMpz   := GetMpz;
END;

PROCEDURE TN     (self : CastInt.T) : TEXT;
PROCEDURE TT     (self : CastInt.T) : TEXT;
PROCEDURE GetMpz (self : CastInt.T) : Mpz.T;

PROCEDURE New       (v : Mpz.T) : CastInt.T;
PROCEDURE NewI      (n : INTEGER) : CastInt.T;
PROCEDURE NewRanged (v : Mpz.T; lo, hi : Mpz.T) : CastInt.T;

END CastIntRep.
