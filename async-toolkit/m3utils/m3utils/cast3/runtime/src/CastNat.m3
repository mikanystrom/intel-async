(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastNat;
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
  (* e.g. "nat[0..255]: 42" *)
  VAR range : TEXT;
  BEGIN
    IF self.hi = NIL THEN
      range := Mpz.Format(self.lo) & "..";
    ELSE
      range := Mpz.Format(self.lo) & ".." & Mpz.Format(self.hi);
    END;
    RETURN "nat[" & range & "]: " & Mpz.Format(self.val);
  END ToTextM;

PROCEDURE Get (self : T) : Mpz.T =
  VAR result := Mpz.New();
  BEGIN
    Mpz.set(result, self.val);
    RETURN result;
  END Get;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN
    IF Mpz.cmp(v, self.lo) < 0 THEN
      Process.Crash("CastNat.Set: value " & Mpz.Format(v)
                     & " below lower bound " & Mpz.Format(self.lo));
    END;
    IF self.hi # NIL AND Mpz.cmp(v, self.hi) > 0 THEN
      Process.Crash("CastNat.Set: value " & Mpz.Format(v)
                     & " above upper bound " & Mpz.Format(self.hi));
    END;
    Mpz.set(self.val, v);
  END Set;

PROCEDURE New (lo, hi, val : Mpz.T) : T =
  VAR t := NEW(T, lo := lo, hi := hi, val := Mpz.New());
  BEGIN
    (* Validate initial value *)
    IF Mpz.cmp(val, lo) < 0 THEN
      Process.Crash("CastNat.New: initial value " & Mpz.Format(val)
                     & " below lower bound " & Mpz.Format(lo));
    END;
    IF hi # NIL AND Mpz.cmp(val, hi) > 0 THEN
      Process.Crash("CastNat.New: initial value " & Mpz.Format(val)
                     & " above upper bound " & Mpz.Format(hi));
    END;
    Mpz.set(t.val, val);
    RETURN t;
  END New;

PROCEDURE NewWidth (width : CARDINAL; val : Mpz.T) : T =
  VAR lo  := Mpz.NewInt(0);
      hi  := Mpz.New();
      one := Mpz.NewInt(1);
  BEGIN
    (* hi = 2^width - 1 *)
    Mpz.LeftShift(hi, one, width);
    Mpz.sub(hi, hi, one);
    RETURN New(lo, hi, val);
  END NewWidth;

PROCEDURE ToInteger (n : T) : INTEGER =
  BEGIN
    IF Mpz.fits_sint_p(n.val) = 0 THEN
      Process.Crash("CastNat.ToInteger: value " & Mpz.Format(n.val)
                     & " does not fit in INTEGER");
    END;
    RETURN Mpz.ToInteger(n.val);
  END ToInteger;

BEGIN
END CastNat.
