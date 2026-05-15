(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

INTERFACE StringType;

TYPE T = TEXT;
CONST Width = 0;
CONST Brand = "String";

PROCEDURE Copy(VAR dst : T; READONLY src : T);
PROCEDURE Init(VAR x : T);

END StringType.
