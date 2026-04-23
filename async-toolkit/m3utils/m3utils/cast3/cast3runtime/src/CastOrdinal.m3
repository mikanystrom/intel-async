(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastOrdinal;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastIntRep, Mpz;

PROCEDURE Ord (a : T) : T =
  BEGIN RETURN a; END Ord;

PROCEDURE Val (n : T; <*UNUSED*> like : T) : T =
  BEGIN RETURN n; END Val;

PROCEDURE Succ (a : T) : T =
  VAR r := Mpz.New();
  BEGIN
    Mpz.add(r, a.getMpz(), Mpz.NewInt(1));
    RETURN CastIntRep.New(r);
  END Succ;

PROCEDURE Pred (a : T) : T =
  VAR r := Mpz.New();
  BEGIN
    Mpz.sub(r, a.getMpz(), Mpz.NewInt(1));
    RETURN CastIntRep.New(r);
  END Pred;

PROCEDURE Equal (a, b : T) : BOOLEAN =
  BEGIN RETURN Mpz.cmp(a.getMpz(), b.getMpz()) = 0; END Equal;

PROCEDURE Less (a, b : T) : BOOLEAN =
  BEGIN RETURN Mpz.cmp(a.getMpz(), b.getMpz()) < 0; END Less;

PROCEDURE LessEq (a, b : T) : BOOLEAN =
  BEGIN RETURN Mpz.cmp(a.getMpz(), b.getMpz()) <= 0; END LessEq;

BEGIN
END CastOrdinal.
