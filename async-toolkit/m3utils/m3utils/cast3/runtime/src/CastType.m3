(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastType;
IMPORT Mpz, Process;
IMPORT CastNat, CastInt, CastBits, CastSbits, CastBool;

PROCEDURE TypeName (v : T) : TEXT =
  BEGIN
    IF v = NIL THEN RETURN "NIL" END;
    RETURN v.typeName();
  END TypeName;

PROCEDURE IsNumeric (v : T) : BOOLEAN =
  BEGIN
    TYPECASE v OF
    | NULL           => RETURN FALSE;
    | CastNat.T      => RETURN TRUE;
    | CastInt.T      => RETURN TRUE;
    | CastBits.T     => RETURN TRUE;
    | CastSbits.T    => RETURN TRUE;
    ELSE                RETURN FALSE;
    END;
  END IsNumeric;

PROCEDURE Width (v : T) : CARDINAL =
  BEGIN
    TYPECASE v OF
    | NULL           => Process.Crash("CastType.Width: NIL value");
    | CastNat.T (n)  => (* nat[lo..hi]: width is sizeinbase(hi, 2) *)
                         IF n.hi = NIL THEN
                           Process.Crash("CastType.Width: unbounded nat");
                         END;
                         RETURN Mpz.sizeinbase(n.hi, 2);
    | CastInt.T (n)  => IF n.hi = NIL OR n.lo = NIL THEN
                           Process.Crash("CastType.Width: unbounded int");
                         END;
                         (* width for int[lo..hi] *)
                         VAR absLo := Mpz.New(); absHi := Mpz.New();
                             wLo, wHi : CARDINAL;
                         BEGIN
                           Mpz.abs(absLo, n.lo);
                           Mpz.abs(absHi, n.hi);
                           wLo := Mpz.sizeinbase(absLo, 2);
                           wHi := Mpz.sizeinbase(absHi, 2);
                           IF wLo > wHi THEN RETURN wLo + 1
                           ELSE RETURN wHi + 1 END;
                         END;
    | CastBits.T (b) => RETURN b.width;
    | CastSbits.T(s) => RETURN s.width;
    ELSE
      Process.Crash("CastType.Width: not a fixed-width type");
    END;
    RETURN 0;
  END Width;

PROCEDURE ToInteger (v : T) : INTEGER =
  BEGIN
    TYPECASE v OF
    | NULL            => Process.Crash("CastType.ToInteger: NIL value");
    | CastNat.T (n)   => RETURN CastNat.ToInteger(n);
    | CastInt.T (n)   => RETURN CastInt.ToInteger(n);
    | CastBits.T (b)  => RETURN CastBits.ToInteger(b);
    | CastSbits.T (s) => RETURN CastSbits.ToInteger(s);
    ELSE
      Process.Crash("CastType.ToInteger: not a numeric type");
    END;
    RETURN 0;
  END ToInteger;

PROCEDURE ToMpz (v : T) : Mpz.T =
  BEGIN
    TYPECASE v OF
    | NULL            => Process.Crash("CastType.ToMpz: NIL value");
    | CastNat.T (n)   => RETURN n.get();
    | CastInt.T (n)   => RETURN n.get();
    | CastBits.T (b)  => RETURN b.get();
    | CastSbits.T (s) => RETURN s.get();
    ELSE
      Process.Crash("CastType.ToMpz: not a numeric type");
    END;
    RETURN NIL;
  END ToMpz;

PROCEDURE IsTrue (v : T) : BOOLEAN =
  BEGIN
    TYPECASE v OF
    | NULL            => Process.Crash("CastType.IsTrue: NIL value");
    | CastBool.T (b)  => RETURN CastBool.IsTrue(b);
    ELSE
      Process.Crash("CastType.IsTrue: not a CastBool");
    END;
    RETURN FALSE;
  END IsTrue;

BEGIN
END CastType.
