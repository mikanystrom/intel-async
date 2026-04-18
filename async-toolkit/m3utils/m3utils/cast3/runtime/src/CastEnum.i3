(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastEnum — Enumeration: { val0, val1, ... }.

   Ordinal position is 0-based.  The ordinal-to-name mapping is
   stored in the type descriptor, not in each value. *)

INTERFACE CastEnum;
IMPORT Atom;
IMPORT CastType;

CONST Brand = "CastEnum";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    ord       () : CARDINAL;       (* ordinal position *)
    name      () : Atom.T;        (* enum value name *)
    setByOrd  (i : CARDINAL);     (* aborts if out of range *)
    setByName (n : Atom.T);       (* aborts if not a member *)
  END;

  TypeDesc <: PublicTypeDesc;

  PublicTypeDesc = OBJECT METHODS
    count     () : CARDINAL;
    valueName (i : CARDINAL) : Atom.T;
    ordOf     (name : Atom.T) : CARDINAL;  (* aborts if not found *)
  END;

PROCEDURE NewType (typeName : Atom.T;
                   values   : REF ARRAY OF Atom.T) : TypeDesc;

PROCEDURE New (desc : TypeDesc; initial : CARDINAL) : T;

PROCEDURE First (desc : TypeDesc) : T;
PROCEDURE Last  (desc : TypeDesc) : T;

END CastEnum.
