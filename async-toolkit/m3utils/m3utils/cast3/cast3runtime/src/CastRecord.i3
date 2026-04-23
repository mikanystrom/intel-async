(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastRecord — Record with named fields.

   Fields accessed by Atom.T name.  Field order preserved
   (MSB-first for pack). *)

INTERFACE CastRecord;
IMPORT Atom;
IMPORT CastObject;

CONST Brand = "CastRecord";

TYPE
  T <: Public;

  Public = CastObject.T OBJECT METHODS
    getField  (name : Atom.T) : CastObject.T;
    setField  (name : Atom.T; val : CastObject.T);
    numFields () : CARDINAL;
    fieldName (i : CARDINAL) : Atom.T;
  END;

END CastRecord.
