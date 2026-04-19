(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastSet EXPORTS CastSet;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastEnum, Mpz, Word, Fmt;

CONST WS = BITSIZE(Word.T);

REVEAL T = Public BRANDED Brand OBJECT
  nwords : INTEGER;
  bits   : REF ARRAY OF Word.T;
OVERRIDES
  typeName := TN;
  toText   := TT;
  contains := ContainsM;
  insert   := InsertM;
  remove   := RemoveM;
  isEmpty  := IsEmptyM;
  card     := CardM;
END;

PROCEDURE GetOrd (e : CastEnum.T) : INTEGER =
  BEGIN RETURN Mpz.ToInteger(e.getMpz()); END GetOrd;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT = BEGIN RETURN "set"; END TN;

PROCEDURE TT (self : T) : TEXT =
  VAR r := "{"; first := TRUE;
  BEGIN
    FOR w := 0 TO self.nwords - 1 DO
      FOR b := 0 TO WS - 1 DO
        IF Word.And(self.bits[w], Word.LeftShift(1, b)) # 0 THEN
          IF NOT first THEN r := r & ", "; END;
          first := FALSE;
          r := r & Fmt.Int(w * WS + b);
        END;
      END;
    END;
    RETURN r & "}";
  END TT;

PROCEDURE ContainsM (self : T; e : CastEnum.T) : BOOLEAN =
  VAR o := GetOrd(e); w := o DIV WS;
  BEGIN
    IF w >= self.nwords THEN RETURN FALSE; END;
    RETURN Word.And(self.bits[w], Word.LeftShift(1, Word.And(o, WS-1))) # 0;
  END ContainsM;

PROCEDURE InsertM (self : T; e : CastEnum.T) =
  VAR o := GetOrd(e); w := o DIV WS;
  BEGIN
    IF w < self.nwords THEN
      self.bits[w] := Word.Or(self.bits[w],
                              Word.LeftShift(1, Word.And(o, WS-1)));
    END;
  END InsertM;

PROCEDURE RemoveM (self : T; e : CastEnum.T) =
  VAR o := GetOrd(e); w := o DIV WS;
  BEGIN
    IF w < self.nwords THEN
      self.bits[w] := Word.And(self.bits[w],
                               Word.Not(Word.LeftShift(1, Word.And(o, WS-1))));
    END;
  END RemoveM;

PROCEDURE IsEmptyM (self : T) : BOOLEAN =
  BEGIN
    FOR w := 0 TO self.nwords - 1 DO
      IF self.bits[w] # 0 THEN RETURN FALSE; END;
    END;
    RETURN TRUE;
  END IsEmptyM;

PROCEDURE CardM (self : T) : CARDINAL =
  VAR n := 0; v : Word.T;
  BEGIN
    FOR w := 0 TO self.nwords - 1 DO
      v := self.bits[w];
      WHILE v # 0 DO v := Word.And(v, v - 1); INC(n); END;
    END;
    RETURN n;
  END CardM;

PROCEDURE New (maxOrd : INTEGER) : T =
  VAR nw := (maxOrd + WS) DIV WS;
      r := NEW(T);
  BEGIN
    r.nwords := nw;
    r.bits := NEW(REF ARRAY OF Word.T, nw);
    FOR i := 0 TO nw - 1 DO r.bits[i] := 0; END;
    RETURN r;
  END New;

PROCEDURE CopyBits (self : T) : T =
  VAR r := NEW(T);
  BEGIN
    r.nwords := self.nwords;
    r.bits := NEW(REF ARRAY OF Word.T, self.nwords);
    FOR i := 0 TO self.nwords - 1 DO r.bits[i] := self.bits[i]; END;
    RETURN r;
  END CopyBits;

PROCEDURE MinInt (a, b : INTEGER) : INTEGER =
  BEGIN IF a < b THEN RETURN a; ELSE RETURN b; END; END MinInt;

PROCEDURE Union (a, b : T) : T =
  VAR r := CopyBits(a);
  BEGIN
    FOR i := 0 TO MinInt(a.nwords, b.nwords) - 1 DO
      r.bits[i] := Word.Or(a.bits[i], b.bits[i]);
    END;
    RETURN r;
  END Union;

PROCEDURE Inter (a, b : T) : T =
  VAR r := CopyBits(a);
  BEGIN
    FOR i := 0 TO MinInt(a.nwords, b.nwords) - 1 DO
      r.bits[i] := Word.And(a.bits[i], b.bits[i]);
    END;
    FOR i := b.nwords TO a.nwords - 1 DO r.bits[i] := 0; END;
    RETURN r;
  END Inter;

PROCEDURE Diff (a, b : T) : T =
  VAR r := CopyBits(a);
  BEGIN
    FOR i := 0 TO MinInt(a.nwords, b.nwords) - 1 DO
      r.bits[i] := Word.And(a.bits[i], Word.Not(b.bits[i]));
    END;
    RETURN r;
  END Diff;

BEGIN
END CastSet.
