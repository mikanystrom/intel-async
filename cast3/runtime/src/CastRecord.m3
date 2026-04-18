MODULE CastRecord;
IMPORT CastType, Text, Process;

TYPE
  FieldEntry = RECORD
    name : TEXT;
    val  : CastType.T;
  END;

REVEAL
  T = Public BRANDED Brand OBJECT
    tname  : TEXT;
    fields : REF ARRAY OF FieldEntry;
  OVERRIDES
    typeName  := TN;
    toText    := TT;
    getField  := GetField;
    setField  := SetField;
    numFields := NumFields;
    fieldName := FieldName;
  END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN RETURN self.tname END TN;

PROCEDURE TT (self : T) : TEXT =
  VAR s := self.tname & " {";
  BEGIN
    FOR i := 0 TO LAST(self.fields^) DO
      IF i > 0 THEN s := s & ", " END;
      s := s & self.fields[i].name & " = ";
      IF self.fields[i].val = NIL THEN
        s := s & "NIL"
      ELSE
        s := s & self.fields[i].val.toText()
      END
    END;
    RETURN s & "}"
  END TT;

PROCEDURE FindField (self : T; name : TEXT) : INTEGER =
  BEGIN
    FOR i := 0 TO LAST(self.fields^) DO
      IF Text.Equal(self.fields[i].name, name) THEN RETURN i END
    END;
    RETURN -1
  END FindField;

PROCEDURE GetField (self : T; name : TEXT) : CastType.T =
  VAR i := FindField(self, name);
  BEGIN
    IF i < 0 THEN
      Process.Crash("CastRecord.getField: no field \"" & name &
                    "\" in " & self.tname)
    END;
    RETURN self.fields[i].val
  END GetField;

PROCEDURE SetField (self : T; name : TEXT; val : CastType.T) =
  VAR i := FindField(self, name);
  BEGIN
    IF i < 0 THEN
      Process.Crash("CastRecord.setField: no field \"" & name &
                    "\" in " & self.tname)
    END;
    self.fields[i].val := val
  END SetField;

PROCEDURE NumFields (self : T) : CARDINAL =
  BEGIN RETURN NUMBER(self.fields^) END NumFields;

PROCEDURE FieldName (self : T; i : CARDINAL) : TEXT =
  BEGIN
    IF i > LAST(self.fields^) THEN
      Process.Crash("CastRecord.fieldName: index out of range")
    END;
    RETURN self.fields[i].name
  END FieldName;

PROCEDURE New (typeName : TEXT; fieldNames : REF ARRAY OF TEXT) : T =
  VAR fields := NEW(REF ARRAY OF FieldEntry, NUMBER(fieldNames^));
  BEGIN
    FOR i := 0 TO LAST(fieldNames^) DO
      fields[i].name := fieldNames[i];
      fields[i].val := NIL
    END;
    RETURN NEW(T, tname := typeName, fields := fields)
  END New;

BEGIN
END CastRecord.
