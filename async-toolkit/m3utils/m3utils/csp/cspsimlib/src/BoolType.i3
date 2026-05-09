(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

INTERFACE BoolType;

TYPE T = BOOLEAN;
CONST Width = 1;
CONST Brand = "Bool";

PROCEDURE Copy(VAR dst : T; READONLY src : T);
PROCEDURE Init(VAR x : T);

END BoolType.
