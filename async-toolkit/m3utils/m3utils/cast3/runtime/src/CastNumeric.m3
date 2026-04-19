(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastNumeric;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastOrdinal, CastIntRep, Mpz, Process;

REVEAL T = CastOrdinal.T BRANDED Brand OBJECT END;

PROCEDURE Add (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.add(r, a.getMpz(), b.getMpz()); RETURN CastIntRep.New(r); END Add;

PROCEDURE Sub (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.sub(r, a.getMpz(), b.getMpz()); RETURN CastIntRep.New(r); END Sub;

PROCEDURE Mul (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.mul(r, a.getMpz(), b.getMpz()); RETURN CastIntRep.New(r); END Mul;

PROCEDURE Div (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN
    IF Mpz.IsZero(b.getMpz()) THEN Mpz.set_si(r, 0);
    ELSE Mpz.tdiv_q(r, a.getMpz(), b.getMpz()); END;
    RETURN CastIntRep.New(r);
  END Div;

PROCEDURE Mod (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN
    IF Mpz.IsZero(b.getMpz()) THEN Mpz.set_si(r, 0);
    ELSE Mpz.tdiv_r(r, a.getMpz(), b.getMpz()); END;
    RETURN CastIntRep.New(r);
  END Mod;

PROCEDURE FloorDiv (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN
    IF Mpz.IsZero(b.getMpz()) THEN
      Process.Crash("CastNumeric.FloorDiv: division by zero");
    END;
    Mpz.fdiv_q(r, a.getMpz(), b.getMpz());
    RETURN CastIntRep.New(r);
  END FloorDiv;

PROCEDURE FloorMod (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN
    IF Mpz.IsZero(b.getMpz()) THEN
      Process.Crash("CastNumeric.FloorMod: division by zero");
    END;
    Mpz.fdiv_r(r, a.getMpz(), b.getMpz());
    RETURN CastIntRep.New(r);
  END FloorMod;

PROCEDURE Exp (a, b : T) : T =
  VAR r := Mpz.New();
      e := Mpz.ToInteger(b.getMpz());
  BEGIN
    IF e < 0 THEN Process.Crash("CastNumeric.Exp: negative exponent"); END;
    Mpz.pow_ui(r, a.getMpz(), e);
    RETURN CastIntRep.New(r);
  END Exp;

PROCEDURE Neg (a : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.neg(r, a.getMpz()); RETURN CastIntRep.New(r); END Neg;

PROCEDURE Abs (a : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.abs(r, a.getMpz()); RETURN CastIntRep.New(r); END Abs;

PROCEDURE And (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.and(r, a.getMpz(), b.getMpz()); RETURN CastIntRep.New(r); END And;

PROCEDURE Or (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.ior(r, a.getMpz(), b.getMpz()); RETURN CastIntRep.New(r); END Or;

PROCEDURE Xor (a, b : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.xor(r, a.getMpz(), b.getMpz()); RETURN CastIntRep.New(r); END Xor;

PROCEDURE Not (a : T) : T =
  VAR r := Mpz.New();
  BEGIN Mpz.com(r, a.getMpz()); RETURN CastIntRep.New(r); END Not;

PROCEDURE Lshift (a, b : T) : T =
  VAR r := Mpz.New(); n := Mpz.ToInteger(b.getMpz());
  BEGIN
    IF n < 0 THEN Process.Crash("CastNumeric.Lshift: negative shift"); END;
    Mpz.LeftShift(r, a.getMpz(), n);
    RETURN CastIntRep.New(r);
  END Lshift;

PROCEDURE Rshift (a, b : T) : T =
  VAR r := Mpz.New(); n := Mpz.ToInteger(b.getMpz());
  BEGIN
    IF n < 0 THEN Process.Crash("CastNumeric.Rshift: negative shift"); END;
    Mpz.fdiv_q_2exp(r, a.getMpz(), n);
    RETURN CastIntRep.New(r);
  END Rshift;

PROCEDURE IsZero (a : T) : BOOLEAN =
  BEGIN RETURN Mpz.IsZero(a.getMpz()); END IsZero;

PROCEDURE IsNeg (a : T) : BOOLEAN =
  BEGIN RETURN Mpz.IsNeg(a.getMpz()); END IsNeg;

BEGIN
END CastNumeric.
