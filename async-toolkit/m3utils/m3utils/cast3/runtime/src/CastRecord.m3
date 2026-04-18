(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* Record with named fields.  Field order is preserved via a
   parallel array.  Lookup is linear — records have few fields. *)

MODULE CastRecord;
IMPORT Atom, CastType, Process;

TYPE
  FieldEntry = RECORD
    name : Atom.T;
    val  : CastType.T;
  END;

REVEAL
  T = Public BRANDED Brand OBJECT
    tname  : Atom.T;
    fields : REF ARRAY OF FieldEntry;
  OVERRIDES
    typeName  := TypeNameM;
    toText    := ToTextM;
    getField  := GetField;
    setField  := SetField;
    numFields := NumFields;
    fieldName := FieldName;
  END;

PROCEDURE TypeNameM (self : T) : TEXT =
  BEGIN RETURN Atom.ToText(self.tname) END TypeNameM;

PROCEDURE ToTextM (self : T) : TEXT =
  VAR result := Atom.ToText(self.tname) & "(";
      n := NUMBER(self.fields^);
  BEGIN
    FOR i := 0 TO n - 1 DO
      IF i > 0 THEN result := result & ", " END;
      result := result & Atom.ToText(self.fields[i].name) & " := ";
      IF self.fields[i].val = NIL THEN
        result := result & "NIL";
      ELSE
        result := result & self.fields[i].val.toText();
      END;
    END;
    result := result & ")";
    RETURN result;
  END ToTextM;

PROCEDURE FindField (self : T; name : Atom.T) : INTEGER =
  (* Returns index or -1 if not found.  Atom.T comparison is
     pointer equality. *)
  BEGIN
    FOR i := 0 TO NUMBER(self.fields^) - 1 DO
      IF self.fields[i].name = name THEN RETURN i END;
    END;
    RETURN -1;
  END FindField;

PROCEDURE GetField (self : T; name : Atom.T) : CastType.T =
  VAR i := FindField(self, name);
  BEGIN
    IF i < 0 THEN
      Process.Crash("CastRecord.GetField: no field \""
                     & Atom.ToText(name) & "\" in "
                     & Atom.ToText(self.tname));
    END;
    RETURN self.fields[i].val;
  END GetField;

PROCEDURE SetField (self : T; name : Atom.T; val : CastType.T) =
  VAR i := FindField(self, name);
  BEGIN
    IF i < 0 THEN
      Process.Crash("CastRecord.SetField: no field \""
                     & Atom.ToText(name) & "\" in "
                     & Atom.ToText(self.tname));
    END;
    self.fields[i].val := val;
  END SetField;

PROCEDURE NumFields (self : T) : CARDINAL =
  BEGIN RETURN NUMBER(self.fields^) END NumFields;

PROCEDURE FieldName (self : T; i : CARDINAL) : Atom.T =
  BEGIN
    IF i >= NUMBER(self.fields^) THEN
      Process.Crash("CastRecord.FieldName: index out of bounds");
    END;
    RETURN self.fields[i].name;
  END FieldName;

PROCEDURE New (typeName : Atom.T; fieldNames : REF ARRAY OF Atom.T) : T =
  VAR n := NUMBER(fieldNames^);
      fields := NEW(REF ARRAY OF FieldEntry, n);
  BEGIN
    FOR i := 0 TO n - 1 DO
      fields[i].name := fieldNames[i];
      fields[i].val  := NIL;
    END;
    RETURN NEW(T, tname := typeName, fields := fields);
  END New;

BEGIN
END CastRecord.
