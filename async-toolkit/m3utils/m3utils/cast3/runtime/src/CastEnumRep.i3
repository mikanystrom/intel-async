(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastEnumRep — Internal constructors for CastEnum.T.
   Not part of the public API. *)

INTERFACE CastEnumRep;
IMPORT CastEnum;

(* Create an enum at ordinal position i.  The desc is optional;
   if NIL, the enum has no type metadata (bare ordinal). *)
PROCEDURE NewBareOrd (ordinal : INTEGER) : CastEnum.T;

END CastEnumRep.
