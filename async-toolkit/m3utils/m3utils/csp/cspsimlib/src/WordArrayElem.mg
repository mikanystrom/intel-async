(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

GENERIC MODULE WordArrayElem(Type);

<*NOWARN*>IMPORT Type;

PROCEDURE Copy(VAR dst : T; READONLY src : T) =
  BEGIN dst := src END Copy;

BEGIN END WordArrayElem.
