(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastProcess — Foreign process interface for CHP-3.

   A foreign process has a normal CHP-3 port signature but its
   body is implemented in M3, Scheme, C, or Python.  From the
   rest of the system it is indistinguishable from a CHP process.

   The foreign code writes straight-line blocking calls:

     PROCEDURE MyProcess(ports: CastProcess.PortTable) =
     VAR cmd: CastType.T;
     BEGIN
       LOOP
         cmd := CastProcess.Recv(ports.get(CmdPort));
         CastProcess.Send(ports.get(RespPort), result);
       END;
     END MyProcess;

   Send and Recv block from the foreign code's perspective.
   The runtime handles suspend/resume with the CHP scheduler
   behind the scenes.  The foreign code never sees closures,
   frames, or scheduler internals. *)

INTERFACE CastProcess;
IMPORT Atom;
IMPORT CastType;
IMPORT Mpz;

CONST Brand = "CastProcess";

TYPE
  (* Opaque port handle. *)
  Port <: ROOT;

  (* Port table — maps Atom.T names to Port handles. *)
  PortTable <: PublicPortTable;

  PublicPortTable = OBJECT METHODS
    get   (name : Atom.T) : Port;   (* aborts if not found *)
    count () : CARDINAL;
    nth   (i : CARDINAL) : Port;
    name  (i : CARDINAL) : Atom.T;
  END;

  (* Entry point signature for a foreign process body. *)
  Entry = PROCEDURE (ports : PortTable);

(* --- Blocking channel operations ---

   These block until the operation completes.  The runtime
   suspends the foreign process and resumes it when the
   channel partner is ready.  From the caller's perspective
   they are ordinary blocking procedure calls. *)

PROCEDURE Send  (p : Port; val : CastType.T);
  (* Send val on output port p.  Blocks until receiver ready. *)

PROCEDURE Recv  (p : Port) : CastType.T;
  (* Receive from input port p.  Blocks until sender ready.
     Returns the received value. *)

PROCEDURE Probe (p : Port) : BOOLEAN;
  (* TRUE if the corresponding send/recv would complete
     without blocking.  Does not consume data. *)

PROCEDURE Peek  (p : Port) : CastType.T;
  (* Returns the pending value without consuming it.
     Blocks until a value is available. *)

(* --- Value constructors for Send ---

   Foreign code uses these to create CastType.T values
   suitable for Send.  Recv returns values of the same kind. *)

PROCEDURE FromInteger (val : INTEGER) : CastType.T;
PROCEDURE FromMpz     (val : Mpz.T; width : CARDINAL) : CastType.T;
PROCEDURE ToInteger   (val : CastType.T) : INTEGER;
PROCEDURE ToMpz       (val : CastType.T) : Mpz.T;

END CastProcess.
