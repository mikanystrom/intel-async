(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastRepresentation — Represents encoding.

   Maps between abstract enum values and concrete bit
   patterns (onehot, ord, gray, or custom). *)

INTERFACE CastRepresentation;
IMPORT CastObject;
IMPORT CastEnum;
IMPORT CastBits;

CONST Brand = "CastRepresentation";

TYPE
  T <: Public;

  Public = CastObject.T OBJECT METHODS
    encode (abstract : CastEnum.T) : CastBits.T;
    decode (concrete : CastBits.T) : CastEnum.T;  (* aborts on invalid *)
  END;

END CastRepresentation.
