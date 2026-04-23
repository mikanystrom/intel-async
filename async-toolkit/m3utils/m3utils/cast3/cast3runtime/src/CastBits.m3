(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastBits EXPORTS CastBits, CastBitsRep;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastNumeric, Mpz, Fmt;

REVEAL T = CastNumeric.T BRANDED Brand OBJECT
  val   : Mpz.T   := NIL;
  width : INTEGER  := 0;
  mask  : Mpz.T   := NIL;
OVERRIDES
  typeName := TN;
  toText   := TT;
  getMpz   := GetMpz;
END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN RETURN "bits[" & Fmt.Int(self.width) & "]"; END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN RETURN Mpz.Format(self.val); END TT;

PROCEDURE GetMpz (self : T) : Mpz.T =
  BEGIN RETURN self.val; END GetMpz;

PROCEDURE MakeMask (w : INTEGER) : Mpz.T =
  VAR m := Mpz.New(); one := Mpz.NewInt(1);
  BEGIN
    Mpz.LeftShift(m, one, w);  (* m = 2^w *)
    Mpz.sub(m, m, one);        (* m = 2^w - 1 *)
    RETURN m;
  END MakeMask;

PROCEDURE New (v : Mpz.T; w : INTEGER) : T =
  VAR r := NEW(T);
  BEGIN
    r.width := w;
    r.mask := MakeMask(w);
    r.val := Mpz.New();
    Mpz.and(r.val, v, r.mask);
    RETURN r;
  END New;

PROCEDURE NewI (n : INTEGER; w : INTEGER) : T =
  BEGIN RETURN New(Mpz.NewInt(n), w); END NewI;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN Mpz.and(self.val, v, self.mask); END Set;

BEGIN
END CastBits.
