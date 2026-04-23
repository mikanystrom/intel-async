(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastEnum EXPORTS CastEnum, CastEnumRep;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastOrdinal, Atom, Mpz, Process, Fmt;

TYPE
  TypeDesc = REF RECORD
    tname  : TEXT;
    values : REF ARRAY OF Atom.T;
  END;

REVEAL T = CastOrdinal.T BRANDED Brand OBJECT
  desc   : TypeDesc := NIL;
  ordVal : INTEGER  := 0;
OVERRIDES
  typeName := TN;
  toText   := TT;
  getMpz   := GetMpz;
END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN
    IF self.desc # NIL THEN RETURN self.desc.tname;
    ELSE RETURN "enum"; END;
  END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN
    IF self.desc # NIL AND self.ordVal < NUMBER(self.desc.values^) THEN
      RETURN Atom.ToText(self.desc.values[self.ordVal]);
    ELSE
      RETURN Fmt.Int(self.ordVal);
    END;
  END TT;

PROCEDURE GetMpz (self : T) : Mpz.T =
  BEGIN RETURN Mpz.NewInt(self.ordVal); END GetMpz;

PROCEDURE NewType (name : TEXT; vals : REF ARRAY OF TEXT) : TypeDesc =
  VAR d := NEW(TypeDesc);
      a := NEW(REF ARRAY OF Atom.T, NUMBER(vals^));
  BEGIN
    d.tname := name;
    FOR i := 0 TO LAST(vals^) DO a[i] := Atom.FromText(vals[i]); END;
    d.values := a;
    RETURN d;
  END NewType;

PROCEDURE New (desc : TypeDesc; ordinal : INTEGER) : T =
  BEGIN
    IF ordinal < 0 OR ordinal >= NUMBER(desc.values^) THEN
      Process.Crash("CastEnum.New: ordinal " & Fmt.Int(ordinal)
                    & " out of range for " & desc.tname);
    END;
    RETURN NEW(T, desc := desc, ordVal := ordinal);
  END New;

PROCEDURE NewByName (desc : TypeDesc; name : TEXT) : T =
  VAR a := Atom.FromText(name);
  BEGIN
    FOR i := 0 TO LAST(desc.values^) DO
      IF desc.values[i] = a THEN
        RETURN NEW(T, desc := desc, ordVal := i);
      END;
    END;
    Process.Crash("CastEnum.NewByName: '" & name & "' not in " & desc.tname);
    RETURN NIL;
  END NewByName;

PROCEDURE NewBareOrd (ordinal : INTEGER) : T =
  BEGIN RETURN NEW(T, desc := NIL, ordVal := ordinal); END NewBareOrd;

PROCEDURE OrdOf (self : T) : INTEGER =
  BEGIN RETURN self.ordVal; END OrdOf;

PROCEDURE Count (desc : TypeDesc) : INTEGER =
  BEGIN RETURN NUMBER(desc.values^); END Count;

BEGIN
END CastEnum.
