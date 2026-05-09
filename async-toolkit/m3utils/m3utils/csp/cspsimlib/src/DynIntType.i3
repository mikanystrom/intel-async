(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* Type module for unbounded integers (DynamicInt).
   Satisfies the Channel generic contract: T, Width, Brand, Copy, Init. *)

INTERFACE DynIntType;
IMPORT DynamicInt;

TYPE T = DynamicInt.T;
CONST Width = -1;
CONST Brand = "DynInt";

PROCEDURE Copy(VAR dst : T; READONLY src : T);
PROCEDURE Init(VAR x : T);

END DynIntType.
