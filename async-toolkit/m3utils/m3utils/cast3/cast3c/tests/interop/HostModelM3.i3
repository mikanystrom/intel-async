(* HostModelM3.i3 — M3 implementation of a foreign host model.

   Entry point for the CHP-3 FPI (Foreign Process Interface).
   The CHP-3 module declares:
     reveal T = external process = m3 "HostModelM3.Run";
   and the runtime calls Run(ports) on a dedicated thread.

   The process receives commands, processes them, and sends
   responses — acting as a memory-mapped register model. *)

INTERFACE HostModelM3;
IMPORT AtomCastPortTbl;

PROCEDURE Run (ports : AtomCastPortTbl.T);
  (* Foreign process entry point.  Called on a dedicated thread.
     Loops forever, receiving commands on "Cmd" and sending
     responses on "Resp".  The thread is killed when the
     simulation ends. *)

END HostModelM3.
