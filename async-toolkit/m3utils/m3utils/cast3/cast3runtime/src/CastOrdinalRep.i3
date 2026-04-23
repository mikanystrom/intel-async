(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastOrdinalRep — Revelation of CastOrdinal.T.

   Imports this interface to access the internal Mpz.T value
   of any CastOrdinal.T.  Only cast3runtime modules should
   import this. *)

INTERFACE CastOrdinalRep;
IMPORT CastObject, CastOrdinal, Mpz;

REVEAL CastOrdinal.T = CastObject.T BRANDED CastOrdinal.Brand OBJECT METHODS
  getMpz () : Mpz.T;
END;

END CastOrdinalRep.
