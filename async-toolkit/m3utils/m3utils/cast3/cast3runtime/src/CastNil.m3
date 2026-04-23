(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastNil — Nil type for synchronization-only channels. *)

MODULE CastNil EXPORTS CastNil;
IMPORT CastObject;

REVEAL T = CastObject.T BRANDED Brand OBJECT
OVERRIDES
  typeName := TN;
  toText   := TT;
END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "nil"; END TN;

PROCEDURE TT (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "nil"; END TT;

PROCEDURE New () : T =
  BEGIN RETURN NEW(T); END New;

BEGIN
END CastNil.
