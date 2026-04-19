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

(* --- Multi-port selection --- *)

TYPE
  Guard = RECORD
    port  : T;       (* the port to probe *)
    ready : BOOLEAN;  (* set by Select: TRUE if this port is ready *)
  END;

PROCEDURE Select (VAR guards : ARRAY OF Guard) : CARDINAL;
  (* Block until at least one guard's port is ready for its
     direction (recv for input ports, send for output ports).
     Sets guard[i].ready for each ready port.
     Returns the index of a nondeterministically chosen ready port.
     Equivalent to CHP-3's guarded selection on probes:
       *[ [#P0 -> ... [] #P1 -> ... ] ]
     but expressed as a single blocking call. *)

END CastPort.
