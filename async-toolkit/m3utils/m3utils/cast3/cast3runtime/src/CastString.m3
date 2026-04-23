(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastString EXPORTS CastString, CastStringRep;
IMPORT CastObject;

REVEAL T = CastObject.T BRANDED Brand OBJECT
  val : TEXT := "";
OVERRIDES
  typeName := TN;
  toText   := TT;
END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "string"; END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN RETURN "\"" & self.val & "\""; END TT;

PROCEDURE New (t : TEXT) : T =
  BEGIN RETURN NEW(T, val := t); END New;

PROCEDURE GetText (self : T) : TEXT =
  BEGIN RETURN self.val; END GetText;

BEGIN
END CastString.
