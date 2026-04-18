(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastOrdinal — Ordinal values: anything that can index an array.

   Common parent of CastEnum and CastNumeric.  Supports the
   CHP-3 ordinal operations: ord, val, succ, pred, comparison.

   All operations use CHP-3 types.  M3-native conversions are
   in CastM3. *)

INTERFACE CastOrdinal;
IMPORT CastObject;

CONST Brand = "CastOrdinal";

TYPE
  T <: CastObject.T;

(* --- CHP-3 ordinal operations --- *)

PROCEDURE Ord  (a : T) : T;             (* ordinal position *)
PROCEDURE Val  (n : T; like : T) : T;   (* value at position n, typed like 'like' *)
PROCEDURE Succ (a : T) : T;             (* aborts on succ(last) *)
PROCEDURE Pred (a : T) : T;             (* aborts on pred(first) *)

PROCEDURE Equal  (a, b : T) : BOOLEAN;
PROCEDURE Less   (a, b : T) : BOOLEAN;
PROCEDURE LessEq (a, b : T) : BOOLEAN;

END CastOrdinal.
