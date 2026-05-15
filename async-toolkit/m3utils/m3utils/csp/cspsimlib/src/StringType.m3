(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE StringType;

PROCEDURE Copy(VAR dst : T; READONLY src : T) =
  BEGIN dst := src END Copy;

PROCEDURE Init(VAR x : T) =
  BEGIN x := "" END Init;

BEGIN END StringType.
