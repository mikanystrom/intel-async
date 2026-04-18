(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastGhost — Ghost types: seq, set, map, option.

   Ghost types exist only for specification.  They are erased at
   synthesis but available at simulation time.  This interface
   provides runtime representations for external procedures that
   need to inspect or manipulate ghost state. *)

INTERFACE CastGhost;
IMPORT CastType;

CONST Brand = "CastGhost";

TYPE
  (* seq of T — ordered sequence *)
  Seq <: PublicSeq;
  PublicSeq = CastType.T OBJECT METHODS
    len    ()               : CARDINAL;
    nth    (i : CARDINAL)   : CastType.T;  (* aborts if out of range *)
    append (val : CastType.T);
  END;

  (* set of T — unordered finite set *)
  Set <: PublicSet;
  PublicSet = CastType.T OBJECT METHODS
    card     ()             : CARDINAL;
    contains (val : CastType.T) : BOOLEAN;
    insert   (val : CastType.T);
    remove   (val : CastType.T);
  END;

  (* map from K to V *)
  Map <: PublicMap;
  PublicMap = CastType.T OBJECT METHODS
    has (key : CastType.T)                  : BOOLEAN;
    get (key : CastType.T)                  : CastType.T;
    put (key : CastType.T; val : CastType.T);
  END;

  (* option T *)
  Option <: PublicOption;
  PublicOption = CastType.T OBJECT METHODS
    isSome () : BOOLEAN;
    isNone () : BOOLEAN;
    unwrap () : CastType.T;     (* aborts if none *)
  END;

PROCEDURE NewSeq    ()                         : Seq;
PROCEDURE NewSet    ()                         : Set;
PROCEDURE NewMap    ()                         : Map;
PROCEDURE Some      (val : CastType.T)         : Option;
PROCEDURE None      ()                         : Option;

END CastGhost.
