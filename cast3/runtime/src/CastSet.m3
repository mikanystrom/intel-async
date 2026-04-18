MODULE CastSet;
IMPORT CastEnum, Process, Fmt, Word;

REVEAL
  T = Public BRANDED Brand OBJECT
    desc : CastEnum.TypeDesc;
    bits : REF ARRAY OF Word.T;  (* bit vector *)
    nwords : CARDINAL;
  OVERRIDES
    typeName := TN;
    toText   := TT;
    contains := Contains;
    insert   := Insert;
    remove   := Remove;
    isEmpty  := IsEmpty;
    card     := Card;
  END;

CONST WBits = BITSIZE(Word.T);

PROCEDURE WordIdx (ord : CARDINAL) : CARDINAL =
  BEGIN RETURN ord DIV WBits END WordIdx;

PROCEDURE BitMask (ord : CARDINAL) : Word.T =
  BEGIN RETURN Word.LeftShift(1, ord MOD WBits) END BitMask;

PROCEDURE TN (self : T) : TEXT =
  BEGIN RETURN "set of " & Fmt.Int(self.desc.count()) & "-element enum" END TN;

PROCEDURE TT (self : T) : TEXT =
  VAR s := "{"; first := TRUE;
  BEGIN
    FOR i := 0 TO self.desc.count() - 1 DO
      IF ContainsOrd(self, i) THEN
        IF NOT first THEN s := s & ", " END;
        s := s & self.desc.valueName(i);
        first := FALSE
      END
    END;
    RETURN s & "}"
  END TT;

PROCEDURE ContainsOrd (self : T; ord : CARDINAL) : BOOLEAN =
  VAR w := WordIdx(ord);
  BEGIN
    IF w >= self.nwords THEN RETURN FALSE END;
    RETURN Word.And(self.bits[w], BitMask(ord)) # 0
  END ContainsOrd;

PROCEDURE Contains (self : T; ordinal : CARDINAL) : BOOLEAN =
  BEGIN
    IF ordinal >= self.desc.count() THEN
      Process.Crash("CastSet.contains: ordinal " &
                    Fmt.Int(ordinal) & " out of range")
    END;
    RETURN ContainsOrd(self, ordinal)
  END Contains;

PROCEDURE Insert (self : T; ordinal : CARDINAL) =
  VAR w := WordIdx(ordinal);
  BEGIN
    IF ordinal >= self.desc.count() THEN
      Process.Crash("CastSet.insert: ordinal out of range")
    END;
    self.bits[w] := Word.Or(self.bits[w], BitMask(ordinal))
  END Insert;

PROCEDURE Remove (self : T; ordinal : CARDINAL) =
  VAR w := WordIdx(ordinal);
  BEGIN
    IF ordinal >= self.desc.count() THEN
      Process.Crash("CastSet.remove: ordinal out of range")
    END;
    self.bits[w] := Word.And(self.bits[w],
                             Word.Not(BitMask(ordinal)))
  END Remove;

PROCEDURE IsEmpty (self : T) : BOOLEAN =
  BEGIN
    FOR i := 0 TO self.nwords - 1 DO
      IF self.bits[i] # 0 THEN RETURN FALSE END
    END;
    RETURN TRUE
  END IsEmpty;

PROCEDURE Card (self : T) : CARDINAL =
  VAR c : CARDINAL := 0; w : Word.T;
  BEGIN
    FOR i := 0 TO self.nwords - 1 DO
      w := self.bits[i];
      WHILE w # 0 DO
        INC(c);
        w := Word.And(w, w - 1)  (* clear lowest set bit *)
      END
    END;
    RETURN c
  END Card;

PROCEDURE AllocBits (n : CARDINAL) : REF ARRAY OF Word.T =
  VAR nw := (n + WBits - 1) DIV WBits;
      a := NEW(REF ARRAY OF Word.T, MAX(nw, 1));
  BEGIN
    FOR i := 0 TO LAST(a^) DO a[i] := 0 END;
    RETURN a
  END AllocBits;

PROCEDURE New (desc : CastEnum.TypeDesc) : T =
  VAR nw := (desc.count() + WBits - 1) DIV WBits;
  BEGIN
    RETURN NEW(T, desc := desc, bits := AllocBits(desc.count()),
               nwords := MAX(nw, 1))
  END New;

PROCEDURE CopySet (s : T) : T =
  VAR r := NEW(T, desc := s.desc, nwords := s.nwords,
                bits := NEW(REF ARRAY OF Word.T, s.nwords));
  BEGIN
    FOR i := 0 TO s.nwords - 1 DO r.bits[i] := s.bits[i] END;
    RETURN r
  END CopySet;

PROCEDURE Union (a, b : T) : T =
  VAR r := CopySet(a);
  BEGIN
    FOR i := 0 TO r.nwords - 1 DO
      r.bits[i] := Word.Or(r.bits[i], b.bits[i])
    END;
    RETURN r
  END Union;

PROCEDURE Inter (a, b : T) : T =
  VAR r := CopySet(a);
  BEGIN
    FOR i := 0 TO r.nwords - 1 DO
      r.bits[i] := Word.And(r.bits[i], b.bits[i])
    END;
    RETURN r
  END Inter;

PROCEDURE Diff (a, b : T) : T =
  VAR r := CopySet(a);
  BEGIN
    FOR i := 0 TO r.nwords - 1 DO
      r.bits[i] := Word.And(r.bits[i], Word.Not(b.bits[i]))
    END;
    RETURN r
  END Diff;

BEGIN
END CastSet.
