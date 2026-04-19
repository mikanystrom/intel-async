(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastSbits EXPORTS CastSbits, CastSbitsRep;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastNumeric, Mpz, Fmt;

REVEAL T = CastNumeric.T BRANDED Brand OBJECT
  val     : Mpz.T   := NIL;
  width   : INTEGER  := 0;
  modulus : Mpz.T   := NIL;  (* 2^W *)
  half    : Mpz.T   := NIL;  (* 2^(W-1) *)
OVERRIDES
  typeName := TN;
  toText   := TT;
  getMpz   := GetMpz;
END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN RETURN "sbits[" & Fmt.Int(self.width) & "]"; END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN RETURN Mpz.Format(self.val); END TT;

PROCEDURE GetMpz (self : T) : Mpz.T =
  BEGIN RETURN self.val; END GetMpz;

PROCEDURE Wrap (self : T; v : Mpz.T) =
  VAR tmp := Mpz.New();
  BEGIN
    Mpz.fdiv_r(tmp, v, self.modulus);
    IF Mpz.cmp(tmp, self.half) >= 0 THEN
      Mpz.sub(self.val, tmp, self.modulus);
    ELSE
      Mpz.set(self.val, tmp);
    END;
  END Wrap;

PROCEDURE New (v : Mpz.T; w : INTEGER) : T =
  VAR r := NEW(T); one := Mpz.NewInt(1);
  BEGIN
    r.width := w;
    r.modulus := Mpz.New(); Mpz.LeftShift(r.modulus, one, w);
    r.half := Mpz.New(); Mpz.LeftShift(r.half, one, w - 1);
    r.val := Mpz.New();
    Wrap(r, v);
    RETURN r;
  END New;

PROCEDURE NewI (n : INTEGER; w : INTEGER) : T =
  BEGIN RETURN New(Mpz.NewInt(n), w); END NewI;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN Wrap(self, v); END Set;

BEGIN
END CastSbits.
