(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastNil;
IMPORT CastType;

REVEAL
  T = CastType.T BRANDED Brand OBJECT
  OVERRIDES
    typeName := TypeNameM;
    toText   := ToTextM;
  END;

VAR singleton : T := NIL;

PROCEDURE TypeNameM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN Brand END TypeNameM;

PROCEDURE ToTextM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "nil" END ToTextM;

PROCEDURE New () : T =
  BEGIN
    IF singleton = NIL THEN
      singleton := NEW(T);
    END;
    RETURN singleton;
  END New;

BEGIN
END CastNil.
