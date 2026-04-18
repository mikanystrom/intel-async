(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastRepresentation — Enumeration encoding: represents E as enc.

   Maps abstract enumeration values to concrete bit patterns
   and back.  Encodings: ord, onehot, gray, explicit. *)

INTERFACE CastRepresentation;
IMPORT CastType, CastEnum, CastBits;
IMPORT Atom;

CONST Brand = "CastRepresentation";

TYPE
  Encoding = { Ord, Onehot, Gray, Explicit };

  T <: Public;

  Public = CastType.T OBJECT METHODS
    encoding  ()                    : Encoding;
    width     ()                    : CARDINAL;   (* bits needed *)
    enumDesc  ()                    : CastEnum.TypeDesc;
    encode    (abstract : CastEnum.T) : CastBits.T;
    decode    (concrete : CastBits.T) : CastEnum.T;
  END;

PROCEDURE NewOrd    (desc : CastEnum.TypeDesc) : T;
PROCEDURE NewOnehot (desc : CastEnum.TypeDesc) : T;
PROCEDURE NewGray   (desc : CastEnum.TypeDesc) : T;
PROCEDURE NewExplicit (desc    : CastEnum.TypeDesc;
                       mapping : REF ARRAY OF RECORD
                                   name : Atom.T;
                                   bits : CARDINAL;
                                 END) : T;

END CastRepresentation.
