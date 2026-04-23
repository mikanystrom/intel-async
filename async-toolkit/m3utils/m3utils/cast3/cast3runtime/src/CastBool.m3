(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE CastBool EXPORTS CastBool, CastBoolRep;
IMPORT CastObject;

REVEAL T = CastObject.T BRANDED Brand OBJECT
  val : BOOLEAN := FALSE;
OVERRIDES
  typeName := TN;
  toText   := TT;
END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "bool"; END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN IF self.val THEN RETURN "true"; ELSE RETURN "false"; END; END TT;

PROCEDURE New (b : BOOLEAN) : T =
  BEGIN RETURN NEW(T, val := b); END New;

PROCEDURE IsTrue (self : T) : BOOLEAN =
  BEGIN RETURN self.val; END IsTrue;

BEGIN
END CastBool.
