(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastPort — Port handle for foreign processes.

   A port is one end of a channel, with a direction and a name.
   Foreign code uses ports for blocking send/recv/probe/peek. *)

INTERFACE CastPort;
IMPORT Atom;
IMPORT CastObject;

CONST Brand = "CastPort";

TYPE
  T <: ROOT;

  (* Port table — maps Atom.T names to ports. *)
  Table <: PublicTable;

  PublicTable = OBJECT METHODS
    get   (name : Atom.T) : T;   (* aborts if not found *)
    count () : CARDINAL;
    nth   (i : CARDINAL) : T;
    name  (i : CARDINAL) : Atom.T;
  END;

(* --- Blocking channel operations --- *)

PROCEDURE Send  (p : T; val : CastObject.T);
PROCEDURE Recv  (p : T) : CastObject.T;
PROCEDURE Probe (p : T) : BOOLEAN;
PROCEDURE Peek  (p : T) : CastObject.T;

END CastPort.
