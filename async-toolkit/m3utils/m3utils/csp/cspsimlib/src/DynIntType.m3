(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE DynIntType;
<*NOWARN*>IMPORT DynamicInt, Mpz;

PROCEDURE Copy(VAR dst : T; READONLY src : T) =
  BEGIN Mpz.set(dst, src) END Copy;

PROCEDURE Init(VAR x : T) =
  BEGIN x := Mpz.NewInt(0) END Init;

BEGIN END DynIntType.
