(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastBool;

REVEAL
  T = Public BRANDED Brand OBJECT
    val : BOOLEAN;
  OVERRIDES
    typeName := TypeNameM;
    toText   := ToTextM;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TypeNameM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN Brand END TypeNameM;

PROCEDURE ToTextM (self : T) : TEXT =
  BEGIN
    IF self.val THEN RETURN "true" ELSE RETURN "false" END;
  END ToTextM;

PROCEDURE Get (self : T) : BOOLEAN =
  BEGIN RETURN self.val END Get;

PROCEDURE Set (self : T; v : BOOLEAN) =
  BEGIN self.val := v END Set;

PROCEDURE New (val : BOOLEAN) : T =
  BEGIN
    RETURN NEW(T, val := val);
  END New;

PROCEDURE FromBool (b : BOOLEAN) : T =
  BEGIN RETURN New(b) END FromBool;

PROCEDURE IsTrue (b : T) : BOOLEAN =
  BEGIN RETURN b.val END IsTrue;

BEGIN
END CastBool.
