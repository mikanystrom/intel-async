(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastNat EXPORTS CastNat;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastIntRep, CastInt, Mpz, Process;

REVEAL T = CastInt.T BRANDED Brand OBJECT
OVERRIDES
  typeName := TN;
  toText   := TT;
END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN
    IF self.hasHi THEN
      RETURN "nat[" & Mpz.Format(self.lo) & ".." & Mpz.Format(self.hi) & "]";
    ELSE
      RETURN "nat";
    END;
  END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN RETURN Mpz.Format(self.val); END TT;

PROCEDURE New (v : Mpz.T) : T =
  VAR r := NEW(T);
  BEGIN
    r.val := Mpz.New(); Mpz.set(r.val, v);
    r.hasLo := TRUE; r.lo := Mpz.NewInt(0);
    IF Mpz.IsNeg(r.val) THEN
      Process.Crash("CastNat: negative value " & Mpz.Format(r.val));
    END;
    RETURN r;
  END New;

PROCEDURE NewI (n : INTEGER) : T =
  BEGIN
    IF n < 0 THEN Process.Crash("CastNat: negative " & Mpz.Format(Mpz.NewInt(n))); END;
    RETURN NEW(T, val := Mpz.NewInt(n), hasLo := TRUE, lo := Mpz.NewInt(0));
  END NewI;

PROCEDURE NewRanged (v : Mpz.T; hi : Mpz.T) : T =
  VAR r := NEW(T);
  BEGIN
    r.val := Mpz.New(); Mpz.set(r.val, v);
    r.hasLo := TRUE; r.lo := Mpz.NewInt(0);
    r.hasHi := TRUE; r.hi := Mpz.New(); Mpz.set(r.hi, hi);
    IF Mpz.IsNeg(r.val) THEN
      Process.Crash("CastNat: negative value " & Mpz.Format(r.val));
    END;
    IF Mpz.cmp(r.val, r.hi) > 0 THEN
      Process.Crash("CastNat: value " & Mpz.Format(r.val)
                    & " > hi " & Mpz.Format(r.hi));
    END;
    RETURN r;
  END NewRanged;

BEGIN
  (* Ensure CastIntRep is linked for the REVEAL chain *)
  EVAL CastIntRep.NewI;
END CastNat.
