(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastInt EXPORTS CastInt, CastIntRep;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT Mpz, Process;

(* REVEAL is in CastIntRep.i3 *)

PROCEDURE TN (self : T) : TEXT =
  BEGIN
    IF self.hasLo AND self.hasHi THEN
      RETURN "int[" & Mpz.Format(self.lo) & ".." & Mpz.Format(self.hi) & "]";
    ELSE
      RETURN "int";
    END;
  END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN RETURN Mpz.Format(self.val); END TT;

PROCEDURE GetMpz (self : T) : Mpz.T =
  BEGIN RETURN self.val; END GetMpz;

PROCEDURE New (v : Mpz.T) : T =
  VAR r := NEW(T);
  BEGIN
    r.val := Mpz.New(); Mpz.set(r.val, v);
    RETURN r;
  END New;

PROCEDURE NewI (n : INTEGER) : T =
  BEGIN RETURN NEW(T, val := Mpz.NewInt(n)); END NewI;

PROCEDURE NewRanged (v : Mpz.T; lo, hi : Mpz.T) : T =
  VAR r := NEW(T);
  BEGIN
    r.val := Mpz.New(); Mpz.set(r.val, v);
    r.hasLo := TRUE; r.lo := Mpz.New(); Mpz.set(r.lo, lo);
    r.hasHi := TRUE; r.hi := Mpz.New(); Mpz.set(r.hi, hi);
    CheckRange(r);
    RETURN r;
  END NewRanged;

PROCEDURE CheckRange (self : T) =
  BEGIN
    IF self.hasLo AND Mpz.cmp(self.val, self.lo) < 0 THEN
      Process.Crash("CastInt: value " & Mpz.Format(self.val)
                    & " < lo " & Mpz.Format(self.lo));
    END;
    IF self.hasHi AND Mpz.cmp(self.val, self.hi) > 0 THEN
      Process.Crash("CastInt: value " & Mpz.Format(self.val)
                    & " > hi " & Mpz.Format(self.hi));
    END;
  END CheckRange;

BEGIN
END CastInt.
