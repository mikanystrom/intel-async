(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastProcess — Foreign process entry point.

   A foreign process has a normal CHP-3 port signature but its
   body is implemented in M3, Scheme, C, or Python.  From the
   rest of the system it is indistinguishable from a CHP process.

   The foreign code writes straight-line blocking calls:

     PROCEDURE MyProcess(ports: CastPort.Table) =
     VAR cmd: CastObject.T;
     BEGIN
       LOOP
         cmd := CastPort.Recv(ports.get(CmdPort));
         CastPort.Send(ports.get(RespPort), result);
       END;
     END MyProcess;

   Send and Recv block from the foreign code's perspective.
   The runtime handles suspend/resume with the CHP scheduler
   behind the scenes.  Port operations are in CastPort. *)

INTERFACE CastProcess;
IMPORT CastPort;

CONST Brand = "CastProcess";

TYPE
  (* Entry point signature for a foreign process body. *)
  Entry = PROCEDURE (ports : CastPort.Table);

END CastProcess.
