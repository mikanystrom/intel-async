(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastEnum;
IMPORT Atom, Process;

REVEAL
  TypeDesc = PublicTypeDesc BRANDED "CastEnumTypeDesc" OBJECT
    typeName : Atom.T;
    values   : REF ARRAY OF Atom.T;
  OVERRIDES
    count     := TDCount;
    valueName := TDValueName;
    ordOf     := TDOrdOf;
  END;

  T = Public BRANDED Brand OBJECT
    desc   : TypeDesc;
    ordVal : CARDINAL;
  OVERRIDES
    typeName  := TypeNameM;
    toText    := ToTextM;
    ord       := Ord;
    name      := Name;
    setByOrd  := SetByOrd;
    setByName := SetByName;
  END;

(* --- TypeDesc methods --- *)

PROCEDURE TDCount (self : TypeDesc) : CARDINAL =
  BEGIN RETURN NUMBER(self.values^) END TDCount;

PROCEDURE TDValueName (self : TypeDesc; i : CARDINAL) : Atom.T =
  BEGIN
    IF i >= NUMBER(self.values^) THEN
      Process.Crash("CastEnum.TypeDesc.valueName: index out of range");
    END;
    RETURN self.values[i];
  END TDValueName;

PROCEDURE TDOrdOf (self : TypeDesc; name : Atom.T) : CARDINAL =
  BEGIN
    FOR i := 0 TO NUMBER(self.values^) - 1 DO
      IF self.values[i] = name THEN RETURN i END;
    END;
    Process.Crash("CastEnum.TypeDesc.ordOf: \"" & Atom.ToText(name)
                   & "\" not a member of " & Atom.ToText(self.typeName));
    RETURN 0;
  END TDOrdOf;

(* --- T methods --- *)

PROCEDURE TypeNameM (self : T) : TEXT =
  BEGIN RETURN Atom.ToText(self.desc.typeName) END TypeNameM;

PROCEDURE ToTextM (self : T) : TEXT =
  BEGIN
    RETURN Atom.ToText(self.desc.typeName) & "."
           & Atom.ToText(self.desc.values[self.ordVal]);
  END ToTextM;

PROCEDURE Ord (self : T) : CARDINAL =
  BEGIN RETURN self.ordVal END Ord;

PROCEDURE Name (self : T) : Atom.T =
  BEGIN RETURN self.desc.values[self.ordVal] END Name;

PROCEDURE SetByOrd (self : T; i : CARDINAL) =
  BEGIN
    IF i >= NUMBER(self.desc.values^) THEN
      Process.Crash("CastEnum.SetByOrd: ordinal out of range");
    END;
    self.ordVal := i;
  END SetByOrd;

PROCEDURE SetByName (self : T; n : Atom.T) =
  BEGIN
    self.ordVal := self.desc.ordOf(n);
  END SetByName;

(* --- Constructors --- *)

PROCEDURE NewType (typeName : Atom.T;
                   values   : REF ARRAY OF Atom.T) : TypeDesc =
  BEGIN
    RETURN NEW(TypeDesc, typeName := typeName, values := values);
  END NewType;

PROCEDURE New (desc : TypeDesc; initial : CARDINAL) : T =
  BEGIN
    IF initial >= NUMBER(desc.values^) THEN
      Process.Crash("CastEnum.New: initial ordinal out of range");
    END;
    RETURN NEW(T, desc := desc, ordVal := initial);
  END New;

PROCEDURE First (desc : TypeDesc) : T =
  BEGIN RETURN New(desc, 0) END First;

PROCEDURE Last (desc : TypeDesc) : T =
  BEGIN RETURN New(desc, NUMBER(desc.values^) - 1) END Last;

BEGIN
END CastEnum.
