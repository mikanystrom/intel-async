(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastRecord — Record with named fields.

   Fields are accessed by name (Atom.T).  Each field is a CastType.T.
   Field order is preserved (MSB-first for pack). *)

INTERFACE CastRecord;
IMPORT Atom;
IMPORT CastType;

CONST Brand = "CastRecord";

TYPE
  T <: Public;

  Public = CastType.T OBJECT METHODS
    getField  (name : Atom.T) : CastType.T;
    setField  (name : Atom.T; val : CastType.T);
    numFields ()              : CARDINAL;
    fieldName (i : CARDINAL)  : Atom.T;    (* field name by index *)
  END;

PROCEDURE New (typeName : Atom.T; fieldNames : REF ARRAY OF Atom.T) : T;
  (* Creates a record with the given field names, all initialized
     to NIL.  The caller must setField each before use. *)

END CastRecord.
