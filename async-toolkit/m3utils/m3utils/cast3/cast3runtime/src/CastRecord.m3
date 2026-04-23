(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastRecord — Record with named fields.
   Fields keyed by Atom.T. *)

MODULE CastRecord EXPORTS CastRecord;
IMPORT Atom, CastObject, Process, Fmt;

TYPE
  FieldEntry = RECORD
    name : Atom.T;
    val  : CastObject.T;
  END;

REVEAL T = Public BRANDED Brand OBJECT
  tname  : TEXT;
  fields : REF ARRAY OF FieldEntry;
OVERRIDES
  typeName  := TN;
  toText    := TT;
  getField  := GetField;
  setField  := SetField;
  numFields := NumFields;
  fieldName := FieldNameM;
END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN RETURN self.tname; END TN;

PROCEDURE TT (self : T) : TEXT =
  VAR r := self.tname & " {";
  BEGIN
    FOR i := 0 TO LAST(self.fields^) DO
      IF i > 0 THEN r := r & ", "; END;
      r := r & Atom.ToText(self.fields[i].name) & "=";
      IF self.fields[i].val # NIL THEN
        r := r & self.fields[i].val.toText();
      ELSE
        r := r & "NIL";
      END;
    END;
    RETURN r & "}";
  END TT;

PROCEDURE FindField (self : T; name : Atom.T) : INTEGER =
  BEGIN
    FOR i := 0 TO LAST(self.fields^) DO
      IF self.fields[i].name = name THEN RETURN i; END;
    END;
    RETURN -1;
  END FindField;

PROCEDURE GetField (self : T; name : Atom.T) : CastObject.T =
  VAR i := FindField(self, name);
  BEGIN
    IF i < 0 THEN
      Process.Crash("CastRecord.getField: no field '"
                    & Atom.ToText(name) & "' in " & self.tname);
    END;
    RETURN self.fields[i].val;
  END GetField;

PROCEDURE SetField (self : T; name : Atom.T; val : CastObject.T) =
  VAR i := FindField(self, name);
  BEGIN
    IF i < 0 THEN
      Process.Crash("CastRecord.setField: no field '"
                    & Atom.ToText(name) & "' in " & self.tname);
    END;
    self.fields[i].val := val;
  END SetField;

PROCEDURE NumFields (self : T) : CARDINAL =
  BEGIN RETURN NUMBER(self.fields^); END NumFields;

PROCEDURE FieldNameM (self : T; i : CARDINAL) : Atom.T =
  BEGIN
    IF i >= NUMBER(self.fields^) THEN
      Process.Crash("CastRecord.fieldName: index " & Fmt.Int(i)
                    & " >= " & Fmt.Int(NUMBER(self.fields^)));
    END;
    RETURN self.fields[i].name;
  END FieldNameM;

PROCEDURE New (name : TEXT; names : REF ARRAY OF Atom.T) : T =
  VAR r := NEW(T);
      f := NEW(REF ARRAY OF FieldEntry, NUMBER(names^));
  BEGIN
    r.tname := name;
    FOR i := 0 TO LAST(names^) DO
      f[i].name := names[i];
      f[i].val  := NIL;
    END;
    r.fields := f;
    RETURN r;
  END New;

BEGIN
END CastRecord.
