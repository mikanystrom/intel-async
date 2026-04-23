(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

INTERFACE CastBoolRep;
IMPORT CastBool;

PROCEDURE New    (b : BOOLEAN)  : CastBool.T;
PROCEDURE IsTrue (self : CastBool.T) : BOOLEAN;

END CastBoolRep.
