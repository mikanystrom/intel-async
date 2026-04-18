MODULE CastEnum;
IMPORT CastType, Text, Process, Fmt;

REVEAL
  TypeDesc = PublicTypeDesc BRANDED "CastEnumTypeDesc" OBJECT
    tname  : TEXT;
    values : REF ARRAY OF TEXT;
  OVERRIDES
    count     := DescCount;
    valueName := DescValueName;
    ordOf     := DescOrdOf;
  END;

  T = Public BRANDED Brand OBJECT
    desc   : TypeDesc;
    ordVal : CARDINAL;
  OVERRIDES
    typeName  := TN;
    toText    := TT;
    ord       := Ord;
    name      := Name;
    setByOrd  := SetByOrd;
    setByName := SetByName;
  END;

PROCEDURE DescCount (self : TypeDesc) : CARDINAL =
  BEGIN RETURN NUMBER(self.values^) END DescCount;

PROCEDURE DescValueName (self : TypeDesc; i : CARDINAL) : TEXT =
  BEGIN
    IF i > LAST(self.values^) THEN
      Process.Crash("CastEnum.TypeDesc.valueName: index " &
                    Fmt.Int(i) & " out of range")
    END;
    RETURN self.values[i]
  END DescValueName;

PROCEDURE DescOrdOf (self : TypeDesc; n : TEXT) : CARDINAL =
  BEGIN
    FOR i := 0 TO LAST(self.values^) DO
      IF Text.Equal(self.values[i], n) THEN RETURN i END
    END;
    Process.Crash("CastEnum.TypeDesc.ordOf: \"" & n &
                  "\" is not a member of " & self.tname);
    <*ASSERT FALSE*>
  END DescOrdOf;

PROCEDURE TN (self : T) : TEXT =
  BEGIN RETURN self.desc.tname END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN
    RETURN self.desc.tname & ": " & self.desc.values[self.ordVal]
  END TT;

PROCEDURE Ord (self : T) : CARDINAL =
  BEGIN RETURN self.ordVal END Ord;

PROCEDURE Name (self : T) : TEXT =
  BEGIN RETURN self.desc.values[self.ordVal] END Name;

PROCEDURE SetByOrd (self : T; i : CARDINAL) =
  BEGIN
    IF i >= NUMBER(self.desc.values^) THEN
      Process.Crash("CastEnum.setByOrd: ordinal " & Fmt.Int(i) &
                    " out of range for " & self.desc.tname)
    END;
    self.ordVal := i
  END SetByOrd;

PROCEDURE SetByName (self : T; n : TEXT) =
  BEGIN
    self.ordVal := self.desc.ordOf(n)
  END SetByName;

PROCEDURE NewType (typeName : TEXT;
                   values   : REF ARRAY OF TEXT) : TypeDesc =
  BEGIN
    RETURN NEW(TypeDesc, tname := typeName, values := values)
  END NewType;

PROCEDURE New (desc : TypeDesc; initial : CARDINAL) : T =
  BEGIN
    IF initial >= NUMBER(desc.values^) THEN
      Process.Crash("CastEnum.New: initial ordinal out of range")
    END;
    RETURN NEW(T, desc := desc, ordVal := initial)
  END New;

PROCEDURE First (desc : TypeDesc) : T =
  BEGIN RETURN New(desc, 0) END First;

PROCEDURE Last (desc : TypeDesc) : T =
  BEGIN RETURN New(desc, NUMBER(desc.values^) - 1) END Last;

BEGIN
END CastEnum.
