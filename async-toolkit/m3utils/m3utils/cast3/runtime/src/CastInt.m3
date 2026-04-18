(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastInt;
IMPORT Mpz, Process;

REVEAL
  T = Public BRANDED Brand OBJECT
    val : Mpz.T;
  OVERRIDES
    typeName := TypeNameM;
    toText   := ToTextM;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TypeNameM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN Brand END TypeNameM;

PROCEDURE ToTextM (self : T) : TEXT =
  VAR range : TEXT;
  BEGIN
    IF self.lo = NIL AND self.hi = NIL THEN
      range := "..";
    ELSIF self.lo = NIL THEN
      range := ".." & Mpz.Format(self.hi);
    ELSIF self.hi = NIL THEN
      range := Mpz.Format(self.lo) & "..";
    ELSE
      range := Mpz.Format(self.lo) & ".." & Mpz.Format(self.hi);
    END;
    RETURN "int[" & range & "]: " & Mpz.Format(self.val);
  END ToTextM;

PROCEDURE Get (self : T) : Mpz.T =
  VAR result := Mpz.New();
  BEGIN
    Mpz.set(result, self.val);
    RETURN result;
  END Get;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN
    IF self.lo # NIL AND Mpz.cmp(v, self.lo) < 0 THEN
      Process.Crash("CastInt.Set: value " & Mpz.Format(v)
                     & " below lower bound " & Mpz.Format(self.lo));
    END;
    IF self.hi # NIL AND Mpz.cmp(v, self.hi) > 0 THEN
      Process.Crash("CastInt.Set: value " & Mpz.Format(v)
                     & " above upper bound " & Mpz.Format(self.hi));
    END;
    Mpz.set(self.val, v);
  END Set;

PROCEDURE New (lo, hi, val : Mpz.T) : T =
  VAR t := NEW(T, lo := lo, hi := hi, val := Mpz.New());
  BEGIN
    IF lo # NIL AND Mpz.cmp(val, lo) < 0 THEN
      Process.Crash("CastInt.New: initial value " & Mpz.Format(val)
                     & " below lower bound " & Mpz.Format(lo));
    END;
    IF hi # NIL AND Mpz.cmp(val, hi) > 0 THEN
      Process.Crash("CastInt.New: initial value " & Mpz.Format(val)
                     & " above upper bound " & Mpz.Format(hi));
    END;
    Mpz.set(t.val, val);
    RETURN t;
  END New;

PROCEDURE NewWidth (width : CARDINAL; val : Mpz.T) : T =
  (* int[W]: lo = -2^(W-1), hi = 2^(W-1)-1 *)
  VAR lo  := Mpz.New();
      hi  := Mpz.New();
      one := Mpz.NewInt(1);
      halfWidth := width - 1;
  BEGIN
    (* hi = 2^(W-1) - 1 *)
    Mpz.LeftShift(hi, one, halfWidth);
    Mpz.sub(hi, hi, one);
    (* lo = -2^(W-1) *)
    Mpz.LeftShift(lo, one, halfWidth);
    Mpz.neg(lo, lo);
    RETURN New(lo, hi, val);
  END NewWidth;

PROCEDURE ToInteger (n : T) : INTEGER =
  BEGIN
    IF Mpz.fits_sint_p(n.val) = 0 THEN
      Process.Crash("CastInt.ToInteger: value " & Mpz.Format(n.val)
                     & " does not fit in INTEGER");
    END;
    RETURN Mpz.ToInteger(n.val);
  END ToInteger;

BEGIN
END CastInt.
