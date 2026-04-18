(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastPort — Port handle for foreign processes.

   A port is one end of a channel, with a direction and a name.
   Foreign code uses ports for blocking send/recv/probe/peek.

   Port lookup by name: use AtomCastPortTbl.T (generic Table
   instantiation in m3makefile). *)

INTERFACE CastPort;
IMPORT CastObject;

CONST Brand = "CastPort";

TYPE T <: ROOT;

(* --- Blocking channel operations --- *)

PROCEDURE Send  (p : T; val : CastObject.T);
PROCEDURE Recv  (p : T) : CastObject.T;
PROCEDURE Probe (p : T) : BOOLEAN;
PROCEDURE Peek  (p : T) : CastObject.T;

END CastPort.
