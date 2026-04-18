(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* Two's complement wrapping for sbits[W].
   Stored value is always in [-2^(W-1) .. 2^(W-1)-1].
   set() wraps: val mod 2^W, then subtract 2^W if >= 2^(W-1). *)

MODULE CastSbits;
IMPORT Mpz, Process, Text;

REVEAL
  T = Public BRANDED Brand OBJECT
    val  : Mpz.T;
    modulus  : Mpz.T;   (* 2^W *)
    halfMod  : Mpz.T;   (* 2^(W-1) *)
  OVERRIDES
    typeName := TypeNameM;
    toText   := ToTextM;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TypeNameM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN Brand END TypeNameM;

PROCEDURE Fmt_Int (n : CARDINAL) : TEXT =
  VAR buf : TEXT := "";
      d   : CARDINAL := n;
  BEGIN
    IF d = 0 THEN RETURN "0" END;
    WHILE d > 0 DO
      buf := Text.FromChar(VAL(ORD('0') + d MOD 10, CHAR)) & buf;
      d := d DIV 10;
    END;
    RETURN buf;
  END Fmt_Int;

PROCEDURE ToTextM (self : T) : TEXT =
  BEGIN
    RETURN "sbits[" & Fmt_Int(self.width) & "]: " & Mpz.Format(self.val);
  END ToTextM;

PROCEDURE Get (self : T) : Mpz.T =
  VAR result := Mpz.New();
  BEGIN
    Mpz.set(result, self.val);
    RETURN result;
  END Get;

PROCEDURE Wrap (val, modulus, halfMod : Mpz.T) =
  (* Two's complement wrapping:
     1. val := val mod 2^W  (floor division remainder, always >= 0)
     2. if val >= 2^(W-1), val := val - 2^W *)
  BEGIN
    Mpz.fdiv_r(val, val, modulus);
    IF Mpz.cmp(val, halfMod) >= 0 THEN
      Mpz.sub(val, val, modulus);
    END;
  END Wrap;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN
    Mpz.set(self.val, v);
    Wrap(self.val, self.modulus, self.halfMod);
  END Set;

PROCEDURE New (width : CARDINAL; val : Mpz.T) : T =
  VAR one     := Mpz.NewInt(1);
      modulus := Mpz.New();
      halfMod := Mpz.New();
      v       := Mpz.New();
  BEGIN
    Mpz.LeftShift(modulus, one, width);       (* 2^W *)
    Mpz.LeftShift(halfMod, one, width - 1);   (* 2^(W-1) *)
    Mpz.set(v, val);
    Wrap(v, modulus, halfMod);
    RETURN NEW(T, width := width, val := v,
               modulus := modulus, halfMod := halfMod);
  END New;

PROCEDURE ToInteger (s : T) : INTEGER =
  BEGIN
    IF Mpz.fits_sint_p(s.val) = 0 THEN
      Process.Crash("CastSbits.ToInteger: value " & Mpz.Format(s.val)
                     & " does not fit in INTEGER");
    END;
    RETURN Mpz.ToInteger(s.val);
  END ToInteger;

BEGIN
END CastSbits.
