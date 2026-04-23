(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastOption — Ghost option: nullable value.  Not synthesizable. *)

MODULE CastOption EXPORTS CastOption;
IMPORT CastObject, Process;

REVEAL T = Public BRANDED Brand OBJECT
  isSomeVal : BOOLEAN := FALSE;
  val       : CastObject.T := NIL;
OVERRIDES
  typeName := TN;
  toText   := TT;
  isSome   := IsSomeM;
  isNone   := IsNoneM;
  unwrap   := Unwrap;
END;

PROCEDURE TN (<*UNUSED*> self : T) : TEXT =
  BEGIN RETURN "option"; END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN
    IF self.isSomeVal THEN
      RETURN "some(" & self.val.toText() & ")";
    ELSE
      RETURN "none";
    END;
  END TT;

PROCEDURE IsSomeM (self : T) : BOOLEAN =
  BEGIN RETURN self.isSomeVal; END IsSomeM;

PROCEDURE IsNoneM (self : T) : BOOLEAN =
  BEGIN RETURN NOT self.isSomeVal; END IsNoneM;

PROCEDURE Unwrap (self : T) : CastObject.T =
  BEGIN
    IF NOT self.isSomeVal THEN
      Process.Crash("CastOption.unwrap: value is none");
    END;
    RETURN self.val;
  END Unwrap;

PROCEDURE Some (val : CastObject.T) : T =
  BEGIN RETURN NEW(T, isSomeVal := TRUE, val := val); END Some;

PROCEDURE None () : T =
  BEGIN RETURN NEW(T, isSomeVal := FALSE, val := NIL); END None;

BEGIN
END CastOption.
