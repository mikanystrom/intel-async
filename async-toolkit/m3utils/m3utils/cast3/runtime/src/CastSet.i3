(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastSet — Set of enumeration.

   Subset of an enumeration.  Backed by a bit vector. *)

INTERFACE CastSet;
IMPORT CastEnum;
IMPORT CastObject;

CONST Brand = "CastSet";

TYPE
  T <: Public;

  Public = CastObject.T OBJECT METHODS
    contains (e : CastEnum.T) : BOOLEAN;
    insert   (e : CastEnum.T);
    remove   (e : CastEnum.T);
    isEmpty  () : BOOLEAN;
    card     () : CARDINAL;
  END;

PROCEDURE Union (a, b : T) : T;
PROCEDURE Inter (a, b : T) : T;
PROCEDURE Diff  (a, b : T) : T;

END CastSet.
