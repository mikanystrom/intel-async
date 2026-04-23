(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastMap EXPORTS CastMap;
IMPORT CastObject, Process, Text;

TYPE
  MapEntry = RECORD
    key : CastObject.T;
    val : CastObject.T;
  END;

REVEAL T = Public BRANDED Brand OBJECT
  entries : REF ARRAY OF MapEntry;
  cnt     : CARDINAL := 0;
OVERRIDES
  typeName := TN;
  toText   := TT;
  has      := Has;
  get      := GetM;
  put      := Put;
END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT = BEGIN RETURN "map"; END TN;

PROCEDURE TT (self : T) : TEXT =
  VAR r := "map{";
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF i > 0 THEN r := r & ", "; END;
      r := r & self.entries[i].key.toText() & " => "
             & self.entries[i].val.toText();
    END;
    RETURN r & "}";
  END TT;

PROCEDURE FindKey (self : T; key : CastObject.T) : INTEGER =
  VAR kt := key.toText();
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF Text.Equal(self.entries[i].key.toText(), kt) THEN RETURN i; END;
    END;
    RETURN -1;
  END FindKey;

PROCEDURE Has (self : T; key : CastObject.T) : BOOLEAN =
  BEGIN RETURN FindKey(self, key) >= 0; END Has;

PROCEDURE GetM (self : T; key : CastObject.T) : CastObject.T =
  VAR i := FindKey(self, key);
  BEGIN
    IF i < 0 THEN
      Process.Crash("CastMap.get: key " & key.toText() & " not found");
    END;
    RETURN self.entries[i].val;
  END GetM;

PROCEDURE Put (self : T; key, val : CastObject.T) =
  VAR i := FindKey(self, key);
      newCap : CARDINAL;
  BEGIN
    IF i >= 0 THEN
      self.entries[i].val := val;
    ELSE
      IF self.cnt >= NUMBER(self.entries^) THEN
        IF NUMBER(self.entries^) < 4 THEN newCap := 8;
        ELSE newCap := NUMBER(self.entries^) * 2; END;
        VAR newArr := NEW(REF ARRAY OF MapEntry, newCap);
        BEGIN
          FOR j := 0 TO self.cnt - 1 DO newArr[j] := self.entries[j]; END;
          self.entries := newArr;
        END;
      END;
      self.entries[self.cnt].key := key;
      self.entries[self.cnt].val := val;
      INC(self.cnt);
    END;
  END Put;

PROCEDURE New () : T =
  BEGIN
    RETURN NEW(T, entries := NEW(REF ARRAY OF MapEntry, 8), cnt := 0);
  END New;

BEGIN
END CastMap.
