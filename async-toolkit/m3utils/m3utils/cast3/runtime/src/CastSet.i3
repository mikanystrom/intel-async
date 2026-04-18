(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastSet — Set of enumeration: set of E.

   Subset of an enumeration.  Backed by a bit vector (one bit
   per enum value).  Operations: union, intersection, difference,
   membership. *)

INTERFACE CastSet;
IMPORT CastType;
IMPORT CastEnum;

CONST Brand = "CastSet";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    contains (ordinal : CARDINAL) : BOOLEAN;
    insert   (ordinal : CARDINAL);
    remove   (ordinal : CARDINAL);
    isEmpty  ()                   : BOOLEAN;
    card     ()                   : CARDINAL;
  END;

PROCEDURE New   (desc : CastEnum.TypeDesc) : T;  (* empty set *)
PROCEDURE Union (a, b : T) : T;
PROCEDURE Inter (a, b : T) : T;
PROCEDURE Diff  (a, b : T) : T;

END CastSet.
