(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* Bit-vector backed set over an enumeration.
   Uses Word.T directly when count <= BITSIZE(Word.T),
   otherwise uses REF ARRAY OF Word.T. *)

MODULE CastSet;
IMPORT Word, CastEnum, Process, Atom;

CONST WordBits = BITSIZE(Word.T);

TYPE
  BitVec = REF ARRAY OF Word.T;

REVEAL
  T = Public BRANDED Brand OBJECT
    desc : CastEnum.TypeDesc;
    bits : BitVec;
  OVERRIDES
    typeName := TypeNameM;
    toText   := ToTextM;
    contains := Contains;
    insert   := Insert;
    remove   := Remove;
    isEmpty  := IsEmpty;
    card     := Card;
  END;

PROCEDURE WordCount (n : CARDINAL) : CARDINAL =
  BEGIN RETURN (n + WordBits - 1) DIV WordBits END WordCount;

PROCEDURE CheckOrd (self : T; ordinal : CARDINAL) =
  BEGIN
    IF ordinal >= self.desc.count() THEN
      Process.Crash("CastSet: ordinal out of range");
    END;
  END CheckOrd;

PROCEDURE TypeNameM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN Brand END TypeNameM;

PROCEDURE ToTextM (self : T) : TEXT =
  VAR result := "{";
      first  := TRUE;
      n      := self.desc.count();
  BEGIN
    FOR i := 0 TO n - 1 DO
      IF TestBit(self.bits, i) THEN
        IF NOT first THEN result := result & ", " END;
        result := result & Atom.ToText(self.desc.valueName(i));
        first := FALSE;
      END;
    END;
    result := result & "}";
    RETURN result;
  END ToTextM;

PROCEDURE TestBit (bits : BitVec; i : CARDINAL) : BOOLEAN =
  VAR w := i DIV WordBits;
      b := i MOD WordBits;
  BEGIN
    RETURN Word.And(bits[w], Word.LeftShift(1, b)) # 0;
  END TestBit;

PROCEDURE SetBit (bits : BitVec; i : CARDINAL) =
  VAR w := i DIV WordBits;
      b := i MOD WordBits;
  BEGIN
    bits[w] := Word.Or(bits[w], Word.LeftShift(1, b));
  END SetBit;

PROCEDURE ClearBit (bits : BitVec; i : CARDINAL) =
  VAR w := i DIV WordBits;
      b := i MOD WordBits;
  BEGIN
    bits[w] := Word.And(bits[w], Word.Not(Word.LeftShift(1, b)));
  END ClearBit;

PROCEDURE Contains (self : T; ordinal : CARDINAL) : BOOLEAN =
  BEGIN
    CheckOrd(self, ordinal);
    RETURN TestBit(self.bits, ordinal);
  END Contains;

PROCEDURE Insert (self : T; ordinal : CARDINAL) =
  BEGIN
    CheckOrd(self, ordinal);
    SetBit(self.bits, ordinal);
  END Insert;

PROCEDURE Remove (self : T; ordinal : CARDINAL) =
  BEGIN
    CheckOrd(self, ordinal);
    ClearBit(self.bits, ordinal);
  END Remove;

PROCEDURE IsEmpty (self : T) : BOOLEAN =
  BEGIN
    FOR i := 0 TO NUMBER(self.bits^) - 1 DO
      IF self.bits[i] # 0 THEN RETURN FALSE END;
    END;
    RETURN TRUE;
  END IsEmpty;

PROCEDURE Card (self : T) : CARDINAL =
  VAR count : CARDINAL := 0;
      n := self.desc.count();
  BEGIN
    FOR i := 0 TO n - 1 DO
      IF TestBit(self.bits, i) THEN INC(count) END;
    END;
    RETURN count;
  END Card;

(* --- Constructors --- *)

PROCEDURE New (desc : CastEnum.TypeDesc) : T =
  VAR nw := WordCount(desc.count());
      bits := NEW(BitVec, nw);
  BEGIN
    FOR i := 0 TO nw - 1 DO bits[i] := 0 END;
    RETURN NEW(T, desc := desc, bits := bits);
  END New;

PROCEDURE CopyBits (src : BitVec) : BitVec =
  VAR n := NUMBER(src^);
      dst := NEW(BitVec, n);
  BEGIN
    FOR i := 0 TO n - 1 DO dst[i] := src[i] END;
    RETURN dst;
  END CopyBits;

PROCEDURE Union (a, b : T) : T =
  VAR result := NEW(T, desc := a.desc, bits := CopyBits(a.bits));
  BEGIN
    FOR i := 0 TO NUMBER(result.bits^) - 1 DO
      result.bits[i] := Word.Or(result.bits[i], b.bits[i]);
    END;
    RETURN result;
  END Union;

PROCEDURE Inter (a, b : T) : T =
  VAR result := NEW(T, desc := a.desc, bits := CopyBits(a.bits));
  BEGIN
    FOR i := 0 TO NUMBER(result.bits^) - 1 DO
      result.bits[i] := Word.And(result.bits[i], b.bits[i]);
    END;
    RETURN result;
  END Inter;

PROCEDURE Diff (a, b : T) : T =
  VAR result := NEW(T, desc := a.desc, bits := CopyBits(a.bits));
  BEGIN
    FOR i := 0 TO NUMBER(result.bits^) - 1 DO
      result.bits[i] := Word.And(result.bits[i], Word.Not(b.bits[i]));
    END;
    RETURN result;
  END Diff;

BEGIN
END CastSet.
