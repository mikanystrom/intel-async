MODULE CastArray;
IMPORT CastType, Process, Fmt;

REVEAL
  T = Public BRANDED Brand OBJECT
    loVal  : INTEGER;
    hiVal  : INTEGER;
    elts   : REF ARRAY OF CastType.T;
  OVERRIDES
    typeName := TN;
    toText   := TT;
    lo       := Lo;
    hi       := Hi;
    length   := Length;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN
    RETURN "array[" & Fmt.Int(self.loVal) & ".." &
           Fmt.Int(self.hiVal) & "]"
  END TN;

PROCEDURE TT (self : T) : TEXT =
  VAR s := self.typeName() & " {";
  BEGIN
    FOR i := 0 TO LAST(self.elts^) DO
      IF i > 0 THEN s := s & ", " END;
      IF self.elts[i] = NIL THEN
        s := s & "NIL"
      ELSE
        s := s & self.elts[i].toText()
      END
    END;
    RETURN s & "}"
  END TT;

PROCEDURE Lo (self : T) : INTEGER =
  BEGIN RETURN self.loVal END Lo;

PROCEDURE Hi (self : T) : INTEGER =
  BEGIN RETURN self.hiVal END Hi;

PROCEDURE Length (self : T) : CARDINAL =
  BEGIN RETURN NUMBER(self.elts^) END Length;

PROCEDURE Get (self : T; i : INTEGER) : CastType.T =
  VAR idx := i - self.loVal;
  BEGIN
    IF idx < 0 OR idx > LAST(self.elts^) THEN
      Process.Crash("CastArray.get: index " & Fmt.Int(i) &
                    " out of bounds [" & Fmt.Int(self.loVal) &
                    ".." & Fmt.Int(self.hiVal) & "]")
    END;
    RETURN self.elts[idx]
  END Get;

PROCEDURE Set (self : T; i : INTEGER; val : CastType.T) =
  VAR idx := i - self.loVal;
  BEGIN
    IF idx < 0 OR idx > LAST(self.elts^) THEN
      Process.Crash("CastArray.set: index " & Fmt.Int(i) &
                    " out of bounds [" & Fmt.Int(self.loVal) &
                    ".." & Fmt.Int(self.hiVal) & "]")
    END;
    self.elts[idx] := val
  END Set;

PROCEDURE New (lo, hi : INTEGER) : T =
  VAR len : CARDINAL;
  BEGIN
    IF hi < lo THEN len := 0 ELSE len := hi - lo + 1 END;
    RETURN NEW(T, loVal := lo, hiVal := hi,
               elts := NEW(REF ARRAY OF CastType.T, len))
  END New;

BEGIN
END CastArray.
