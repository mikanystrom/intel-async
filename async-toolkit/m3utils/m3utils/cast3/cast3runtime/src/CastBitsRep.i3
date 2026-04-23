(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

INTERFACE CastBitsRep;
IMPORT CastBits, Mpz;

PROCEDURE New  (v : Mpz.T; w : INTEGER) : CastBits.T;
PROCEDURE NewI (n : INTEGER; w : INTEGER) : CastBits.T;

END CastBitsRep.
