(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

GENERIC MODULE WordArrayElem(Type);

PROCEDURE Copy(VAR dst : T; READONLY src : T) =
  BEGIN dst := src END Copy;

BEGIN
  EVAL Type.Brand;  (* reference formal to suppress unused warning *)
END WordArrayElem.
