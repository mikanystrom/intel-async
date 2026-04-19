(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastArray EXPORTS CastArray;
<*NOWARN*>IMPORT CastOrdinalRep;
IMPORT CastOrdinal, CastObject, Mpz, Process;

REVEAL T = Public BRANDED Brand OBJECT
  loVal : CastOrdinal.T;
  hiVal : CastOrdinal.T;
  elems : REF ARRAY OF CastObject.T;
OVERRIDES
  typeName := TN;
  toText   := TT;
  lo       := Lo;
  hi       := Hi;
  length   := Length;
  get      := Get;
  set      := SetM;
END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "array"; END TN;

PROCEDURE TT (self : T) : TEXT =
  VAR r := "array[" & self.loVal.toText() & ".." & self.hiVal.toText() & "]{";
  BEGIN
    FOR i := 0 TO LAST(self.elems^) DO
      IF i > 0 THEN r := r & ", "; END;
      IF self.elems[i] # NIL THEN r := r & self.elems[i].toText();
      ELSE r := r & "NIL"; END;
    END;
    RETURN r & "}";
  END TT;

PROCEDURE Lo (self : T) : CastOrdinal.T = BEGIN RETURN self.loVal; END Lo;
PROCEDURE Hi (self : T) : CastOrdinal.T = BEGIN RETURN self.hiVal; END Hi;
PROCEDURE Length (self : T) : CARDINAL = BEGIN RETURN NUMBER(self.elems^); END Length;

PROCEDURE NormIdx (self : T; idx : CastOrdinal.T) : INTEGER =
  VAR off := Mpz.New();
  BEGIN
    Mpz.sub(off, idx.getMpz(), self.loVal.getMpz());
    VAR i := Mpz.ToInteger(off);
    BEGIN
      IF i < 0 OR i >= NUMBER(self.elems^) THEN
        Process.Crash("CastArray: index " & idx.toText()
                      & " out of bounds [" & self.loVal.toText()
                      & ".." & self.hiVal.toText() & "]");
      END;
      RETURN i;
    END;
  END NormIdx;

PROCEDURE Get (self : T; idx : CastOrdinal.T) : CastObject.T =
  BEGIN RETURN self.elems[NormIdx(self, idx)]; END Get;

PROCEDURE SetM (self : T; idx : CastOrdinal.T; val : CastObject.T) =
  BEGIN self.elems[NormIdx(self, idx)] := val; END SetM;

PROCEDURE New (lo, hi : CastOrdinal.T; len : CARDINAL) : T =
  BEGIN
    RETURN NEW(T, loVal := lo, hiVal := hi,
               elems := NEW(REF ARRAY OF CastObject.T, len));
  END New;

BEGIN
END CastArray.
