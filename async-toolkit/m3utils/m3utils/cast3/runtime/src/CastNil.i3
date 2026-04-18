(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastNil — Nil type for synchronization-only channels.

   Carries no data.  A receive on a nil channel completes the
   handshake without yielding a value. *)

INTERFACE CastNil;
IMPORT CastType;

CONST Brand = "CastNil";

TYPE
  T <: CastType.T;

PROCEDURE New () : T;

END CastNil.
