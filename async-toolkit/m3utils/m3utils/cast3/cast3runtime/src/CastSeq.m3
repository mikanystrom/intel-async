(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastSeq EXPORTS CastSeq;
IMPORT CastObject, Process, Fmt;

REVEAL T = Public BRANDED Brand OBJECT
  elems : REF ARRAY OF CastObject.T;
  cnt   : CARDINAL := 0;
OVERRIDES
  typeName := TN;
  toText   := TT;
  len      := Len;
  nth      := Nth;
  append   := Append;
END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT = BEGIN RETURN "seq"; END TN;

PROCEDURE TT (self : T) : TEXT =
  VAR r := "seq[";
  BEGIN
    FOR i := 0 TO self.cnt - 1 DO
      IF i > 0 THEN r := r & ", "; END;
      IF self.elems[i] # NIL THEN r := r & self.elems[i].toText();
      ELSE r := r & "NIL"; END;
    END;
    RETURN r & "]";
  END TT;

PROCEDURE Len (self : T) : CARDINAL = BEGIN RETURN self.cnt; END Len;

PROCEDURE Nth (self : T; i : CARDINAL) : CastObject.T =
  BEGIN
    IF i >= self.cnt THEN
      Process.Crash("CastSeq.nth: index " & Fmt.Int(i)
                    & " >= len " & Fmt.Int(self.cnt));
    END;
    RETURN self.elems[i];
  END Nth;

PROCEDURE Append (self : T; val : CastObject.T) =
  VAR newCap : CARDINAL;
  BEGIN
    IF self.cnt >= NUMBER(self.elems^) THEN
      IF NUMBER(self.elems^) < 4 THEN newCap := 8;
      ELSE newCap := NUMBER(self.elems^) * 2; END;
      VAR newArr := NEW(REF ARRAY OF CastObject.T, newCap);
      BEGIN
        FOR i := 0 TO self.cnt - 1 DO newArr[i] := self.elems[i]; END;
        self.elems := newArr;
      END;
    END;
    self.elems[self.cnt] := val;
    INC(self.cnt);
  END Append;

PROCEDURE New () : T =
  BEGIN
    RETURN NEW(T, elems := NEW(REF ARRAY OF CastObject.T, 8), cnt := 0);
  END New;

BEGIN
END CastSeq.
