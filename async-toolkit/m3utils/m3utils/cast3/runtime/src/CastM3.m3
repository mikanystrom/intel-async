(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastM3;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastOrdinal, CastNumeric, CastObject, CastIntRep,
       CastBool, CastBoolRep, CastString, CastStringRep,
       Mpz, Process;

PROCEDURE ToInteger (a : CastOrdinal.T) : INTEGER =
  BEGIN RETURN Mpz.ToInteger(a.getMpz()); END ToInteger;

PROCEDURE ToCardinal (a : CastOrdinal.T) : CARDINAL =
  BEGIN
    IF Mpz.IsNeg(a.getMpz()) THEN
      Process.Crash("CastM3.ToCardinal: negative value " & Mpz.Format(a.getMpz()));
    END;
    RETURN Mpz.ToInteger(a.getMpz());
  END ToCardinal;

PROCEDURE FitsInteger (a : CastOrdinal.T) : BOOLEAN =
  VAR v := a.getMpz();
  BEGIN
    RETURN Mpz.cmp_si(v, LAST(INTEGER)) <= 0
       AND Mpz.cmp_si(v, FIRST(INTEGER)) >= 0;
  END FitsInteger;

PROCEDURE FromInteger (n : INTEGER) : CastNumeric.T =
  BEGIN RETURN CastIntRep.NewI(n); END FromInteger;

PROCEDURE FromCardinal (n : CARDINAL) : CastNumeric.T =
  BEGIN RETURN CastIntRep.NewI(n); END FromCardinal;

PROCEDURE IsTrue (a : CastObject.T) : BOOLEAN =
  BEGIN
    TYPECASE a OF
    | CastBool.T(b) => RETURN CastBoolRep.IsTrue(b);
    ELSE
      Process.Crash("CastM3.IsTrue: not a bool, got " & a.typeName());
      RETURN FALSE;
    END;
  END IsTrue;

PROCEDURE FromBool (b : BOOLEAN) : CastObject.T =
  BEGIN RETURN CastBoolRep.New(b); END FromBool;

PROCEDURE ToText (a : CastObject.T) : TEXT =
  BEGIN
    TYPECASE a OF
    | CastString.T(s) => RETURN CastStringRep.GetText(s);
    ELSE
      Process.Crash("CastM3.ToText: not a string, got " & a.typeName());
      RETURN "";
    END;
  END ToText;

PROCEDURE FromText (t : TEXT) : CastObject.T =
  BEGIN RETURN CastStringRep.New(t); END FromText;

BEGIN
END CastM3.
