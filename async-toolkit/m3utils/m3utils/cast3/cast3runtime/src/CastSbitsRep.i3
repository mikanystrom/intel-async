(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastSbitsRep — Internal constructors for CastSbits.T.
   Not part of the public API. *)

INTERFACE CastSbitsRep;
IMPORT CastSbits, Mpz;

PROCEDURE New  (v : Mpz.T; w : INTEGER) : CastSbits.T;
PROCEDURE NewI (n : INTEGER; w : INTEGER) : CastSbits.T;
PROCEDURE Set  (self : CastSbits.T; v : Mpz.T);

END CastSbitsRep.
