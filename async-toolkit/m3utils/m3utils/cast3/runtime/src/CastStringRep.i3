(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

INTERFACE CastStringRep;
IMPORT CastString;

PROCEDURE New     (t : TEXT)       : CastString.T;
PROCEDURE GetText (self : CastString.T) : TEXT;

END CastStringRep.
