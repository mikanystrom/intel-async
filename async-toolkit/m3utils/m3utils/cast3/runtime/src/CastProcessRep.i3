(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastProcessRep — Internal representation and construction API
   for CastProcess.

   Foreign process code should NOT use this interface.  It is for
   the runtime system that instantiates foreign processes and
   wires them to CHP channels. *)

INTERFACE CastProcessRep;
IMPORT Atom, Mpz;
IMPORT CastObject, CastPort, CastProcess;
IMPORT AtomCastPortTbl;
IMPORT CspCompiledProcess AS Process;
IMPORT CspScheduler;
IMPORT DynamicInt;

TYPE
  Direction = { Input, Output };

  (* Polymorphic channel operations.  A concrete subtype captures
     a reference to a specific Channel(Type) instantiation and
     forwards calls to the corresponding generic procedures.

     Example concrete subtype (in generated or bridge code):

       TYPE MyChanOps = ChannelOps OBJECT
         chan : MyTypeChan.T;
       OVERRIDES
         sendDynamic := MySendDynamic;
         recvDynamic := MyRecvDynamic;
         sendProbe   := MySendProbe;
         recvProbe   := MyRecvProbe;
       END;                                                    *)
  ChannelOps = OBJECT METHODS
    sendDynamic (val : DynamicInt.T; cl : Process.Closure) : BOOLEAN;
    recvDynamic (val : DynamicInt.T; cl : Process.Closure) : BOOLEAN;
    sendProbe   (cl : Process.Closure) : BOOLEAN;
    recvProbe   (cl : Process.Closure) : BOOLEAN;
  END;

  (* Factory: builds a CastObject.T from a received Mpz value.
     Called after a successful RecvDynamic to wrap the raw Mpz
     in the correct CHP-3 type (CastBits, CastNat, etc.).
     If NIL, Recv returns a MpzValue with the port's width. *)
  RecvFactory = PROCEDURE (val : Mpz.T; width : CARDINAL) : CastObject.T;

  (* Callback for scheduling a closure.  The caller passes
     the scheduler's Schedule procedure (e.g., Scheduler.Schedule)
     since the generic scheduler instantiation is not accessible
     from this module. *)
  ScheduleProc = PROCEDURE (cl : Process.Closure);

(* --- Port construction --- *)

PROCEDURE NewPort (name  : Atom.T;
                   dir   : Direction;
                   ops   : ChannelOps;
                   width : CARDINAL;
                   maker : RecvFactory := NIL) : CastPort.T;
  (* Create a port bound to a channel via ops.
     width is the channel bit-width (0 for CastNil sync channels).
     maker constructs the CastType for received values. *)

(* --- Port-table construction --- *)

PROCEDURE NewPortTable (READONLY ports : ARRAY OF CastPort.T)
  : AtomCastPortTbl.T;

(* --- Foreign process lifecycle --- *)

PROCEDURE Start (name     : TEXT;
                 entry    : CastProcess.Entry;
                 ports    : AtomCastPortTbl.T;
                 sched    : CspScheduler.T;
                 schedule : ScheduleProc);
  (* Create a process Frame with the given scheduler affinity,
     wire up all ports with wakeup closures, and schedule the
     start closure via the provided schedule callback.  When
     the scheduler runs the start closure it forks an M3 thread
     that executes entry(ports). *)

(* --- Port frame access --- *)

PROCEDURE GetFrame (port : CastPort.T) : Process.Frame;
  (* Return the Process.Frame associated with a port.
     Only valid after Start() has been called.  Useful for
     marking channel endpoints (chan.markReader/markWriter). *)

END CastProcessRep.
