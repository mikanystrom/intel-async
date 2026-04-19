(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastRepresentation EXPORTS CastRepresentation;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastEnum, CastEnumRep, CastBits, CastBitsRep, Mpz, Process, Fmt;

TYPE
  MapEntry = RECORD
    ordinal : INTEGER;
    bits    : Mpz.T;
  END;

REVEAL T = Public BRANDED Brand OBJECT
  tname  : TEXT;
  width  : INTEGER;
  nvals  : INTEGER;
  fwd    : REF ARRAY OF MapEntry;
OVERRIDES
  typeName := TN;
  toText   := TT;
  encode   := Encode;
  decode   := Decode;
END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN RETURN "represents(" & self.tname & ")"; END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN RETURN "represents(" & self.tname & ", " & Fmt.Int(self.width) & " bits)"; END TT;

PROCEDURE Encode (self : T; abstract : CastEnum.T) : CastBits.T =
  VAR o := Mpz.ToInteger(abstract.getMpz());
  BEGIN
    IF o < 0 OR o >= self.nvals THEN
      Process.Crash("CastRepresentation.encode: ordinal " & Fmt.Int(o)
                    & " out of range for " & self.tname);
    END;
    RETURN CastBitsRep.New(self.fwd[o].bits, self.width);
  END Encode;

PROCEDURE Decode (self : T; concrete : CastBits.T) : CastEnum.T =
  VAR v := concrete.getMpz();
  BEGIN
    FOR i := 0 TO self.nvals - 1 DO
      IF Mpz.cmp(v, self.fwd[i].bits) = 0 THEN
        RETURN CastEnumRep.NewBareOrd(self.fwd[i].ordinal);
      END;
    END;
    Process.Crash("CastRepresentation.decode: no match for "
                  & concrete.toText() & " in " & self.tname);
    RETURN NIL;
  END Decode;

PROCEDURE New (name : TEXT; width : INTEGER;
               ordinals : REF ARRAY OF INTEGER;
               bitvals  : REF ARRAY OF Mpz.T) : T =
  VAR r := NEW(T);
      n := NUMBER(ordinals^);
      f := NEW(REF ARRAY OF MapEntry, n);
  BEGIN
    r.tname := name; r.width := width; r.nvals := n;
    FOR i := 0 TO n - 1 DO
      f[i].ordinal := ordinals[i];
      f[i].bits := Mpz.New(); Mpz.set(f[i].bits, bitvals[i]);
    END;
    r.fwd := f;
    RETURN r;
  END New;

BEGIN
END CastRepresentation.
