(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastArray;
IMPORT CastType, Process, Fmt;

REVEAL
  T = Public BRANDED Brand OBJECT
    loIdx : INTEGER;
    hiIdx : INTEGER;
    elems : REF ARRAY OF CastType.T;
  OVERRIDES
    typeName := TypeNameM;
    toText   := ToTextM;
    lo       := Lo;
    hi       := Hi;
    length   := Length;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TypeNameM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN Brand END TypeNameM;

PROCEDURE ToTextM (self : T) : TEXT =
  VAR result := "array[" & Fmt.Int(self.loIdx) & ".."
                & Fmt.Int(self.hiIdx) & "]: {";
      n := NUMBER(self.elems^);
  BEGIN
    FOR i := 0 TO n - 1 DO
      IF i > 0 THEN result := result & ", " END;
      IF self.elems[i] = NIL THEN
        result := result & "NIL";
      ELSE
        result := result & self.elems[i].toText();
      END;
    END;
    result := result & "}";
    RETURN result;
  END ToTextM;

PROCEDURE Lo (self : T) : INTEGER =
  BEGIN RETURN self.loIdx END Lo;

PROCEDURE Hi (self : T) : INTEGER =
  BEGIN RETURN self.hiIdx END Hi;

PROCEDURE Length (self : T) : CARDINAL =
  BEGIN RETURN NUMBER(self.elems^) END Length;

PROCEDURE CheckBounds (self : T; i : INTEGER) =
  BEGIN
    IF i < self.loIdx OR i > self.hiIdx THEN
      Process.Crash("CastArray: index " & Fmt.Int(i)
                     & " out of bounds [" & Fmt.Int(self.loIdx)
                     & ".." & Fmt.Int(self.hiIdx) & "]");
    END;
  END CheckBounds;

PROCEDURE Get (self : T; i : INTEGER) : CastType.T =
  BEGIN
    CheckBounds(self, i);
    RETURN self.elems[i - self.loIdx];
  END Get;

PROCEDURE Set (self : T; i : INTEGER; val : CastType.T) =
  BEGIN
    CheckBounds(self, i);
    self.elems[i - self.loIdx] := val;
  END Set;

PROCEDURE New (lo, hi : INTEGER) : T =
  VAR len : CARDINAL;
  BEGIN
    IF hi < lo THEN
      len := 0;
    ELSE
      len := hi - lo + 1;
    END;
    RETURN NEW(T, loIdx := lo, hiIdx := hi,
               elems := NEW(REF ARRAY OF CastType.T, len));
  END New;

BEGIN
END CastArray.
