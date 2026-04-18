(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastString;

REVEAL
  T = Public BRANDED Brand OBJECT
    val : TEXT;
  OVERRIDES
    typeName := TypeNameM;
    toText   := ToTextM;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TypeNameM (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN Brand END TypeNameM;

PROCEDURE ToTextM (self : T) : TEXT =
  BEGIN RETURN "\"" & self.val & "\"" END ToTextM;

PROCEDURE Get (self : T) : TEXT =
  BEGIN RETURN self.val END Get;

PROCEDURE Set (self : T; v : TEXT) =
  BEGIN self.val := v END Set;

PROCEDURE New (val : TEXT) : T =
  BEGIN
    RETURN NEW(T, val := val);
  END New;

PROCEDURE FromText (t : TEXT) : T =
  BEGIN RETURN New(t) END FromText;

BEGIN
END CastString.
