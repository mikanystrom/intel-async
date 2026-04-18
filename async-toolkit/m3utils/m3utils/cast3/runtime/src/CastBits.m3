(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastBits;
IMPORT Mpz, Word, Process, Text;

REVEAL
  T = Public BRANDED Brand OBJECT
    val : Mpz.T;
    mask : Mpz.T;   (* 2^width, used for truncation *)
  OVERRIDES
    typeName := TypeNameM;
    toText   := ToTextM;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TypeNameM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN Brand END TypeNameM;

PROCEDURE ToTextM (self : T) : TEXT =
  BEGIN
    RETURN "bits[" & Fmt_Int(self.width) & "]: 0x"
           & Mpz.FormatHexadecimal(self.val);
  END ToTextM;

PROCEDURE Fmt_Int (n : CARDINAL) : TEXT =
  (* Avoid importing Fmt just for integer formatting *)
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

PROCEDURE Get (self : T) : Mpz.T =
  VAR result := Mpz.New();
  BEGIN
    Mpz.set(result, self.val);
    RETURN result;
  END Get;

PROCEDURE Truncate (val, mask : Mpz.T) =
  (* val := val mod mask  (mask = 2^width) *)
  BEGIN
    Mpz.fdiv_r(val, val, mask);
  END Truncate;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN
    Mpz.set(self.val, v);
    Truncate(self.val, self.mask);
  END Set;

PROCEDURE MakeMask (width : CARDINAL) : Mpz.T =
  (* Returns 2^width *)
  VAR mask := Mpz.New();
      one  := Mpz.NewInt(1);
  BEGIN
    Mpz.LeftShift(mask, one, width);
    RETURN mask;
  END MakeMask;

PROCEDURE New (width : CARDINAL; val : Mpz.T) : T =
  VAR mask := MakeMask(width);
      v    := Mpz.New();
  BEGIN
    Mpz.set(v, val);
    Truncate(v, mask);
    RETURN NEW(T, width := width, val := v, mask := mask);
  END New;

PROCEDURE ToCardinal (b : T) : Word.T =
  BEGIN
    IF b.width > BITSIZE(Word.T) THEN
      Process.Crash("CastBits.ToCardinal: width " & Fmt_Int(b.width)
                     & " exceeds Word.T size");
    END;
    RETURN Mpz.ToWord(b.val);
  END ToCardinal;

PROCEDURE ToInteger (b : T) : INTEGER =
  BEGIN
    IF Mpz.fits_sint_p(b.val) = 0 THEN
      Process.Crash("CastBits.ToInteger: value " & Mpz.Format(b.val)
                     & " does not fit in INTEGER");
    END;
    RETURN Mpz.ToInteger(b.val);
  END ToInteger;

BEGIN
END CastBits.
