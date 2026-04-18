(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastBool — Boolean: true and false.

   Not implicitly convertible to integer.  Use b2i/i2b at
   the CHP-3 level, or CastM3.IsTrue/FromBool at the M3 level. *)

INTERFACE CastBool;
IMPORT CastObject;

CONST Brand = "CastBool";

TYPE T <: CastObject.T;

END CastBool.
