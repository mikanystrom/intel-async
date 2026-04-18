(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastNil — Nil type for synchronization-only channels.

   Carries no data. *)

INTERFACE CastNil;
IMPORT CastObject;

CONST Brand = "CastNil";

TYPE T <: CastObject.T;

END CastNil.
