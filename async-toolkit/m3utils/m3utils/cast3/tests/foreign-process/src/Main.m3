(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* Test: CHP process sends integers, foreign M3 process receives
   and prints them.  Verifies that CastProcess blocking send/recv
   works correctly with the CHP scheduler. *)

MODULE Main;
IMPORT Atom, Fmt, IO;
IMPORT CspCompiledProcess AS Process;
IMPORT CspCompiledScheduler1 AS Scheduler;
IMPORT CspSim;
IMPORT TestChan;
IMPORT DynamicInt;
IMPORT Mpz;
IMPORT CastProcess;
IMPORT CastProcessRep;
IMPORT Thread;

CONST
  NumValues = 5;

(* ================================================================
   The channel, shared between sender and receiver
   ================================================================ *)

VAR
  chan : TestChan.T;

(* ================================================================
   CHP sender — sends integers 10, 20, 30, 40, 50
   using the cooperative closure model.
   ================================================================ *)

TYPE
  SenderFrame = Process.Frame OBJECT
    step : CARDINAL := 0;
  OVERRIDES
    start := SenderStart;
  END;

  SenderClosure = Process.Closure BRANDED "Sender" OBJECT
    sf : SenderFrame;
  OVERRIDES
    run := SenderRun;
  END;

VAR senderFrame : SenderFrame;

PROCEDURE SenderStart (self : SenderFrame) =
  VAR
    cl := NEW(SenderClosure,
              name    := "Sender$body",
              id      := Process.NextId(),
              fr      := self,
              frameId := self.id,
              sf      := self);
  BEGIN
    CspSim.RegisterClosure(cl);
    Scheduler.Schedule(cl);
  END SenderStart;

PROCEDURE SenderRun (self : SenderClosure) =
  VAR
    sf  := self.sf;
    val := Mpz.NewInt((sf.step + 1) * 10);
  BEGIN
    IF sf.step >= NumValues THEN
      IO.Put("Sender: done\n");
      RETURN;
    END;
    IF TestChan.SendDynamic(chan, val, self) THEN
      IO.Put("Sender: sent " & Fmt.Int((sf.step + 1) * 10) & "\n");
      INC(sf.step);
      Scheduler.Schedule(self);
    END;
  END SenderRun;

(* ================================================================
   TestChanOps — binds CastProcessRep.ChannelOps to TestChan
   ================================================================ *)

TYPE
  TestChanOps = CastProcessRep.ChannelOps OBJECT OVERRIDES
    sendDynamic := TCOSendDynamic;
    recvDynamic := TCORecvDynamic;
    sendProbe   := TCOSendProbe;
    recvProbe   := TCORecvProbe;
  END;

PROCEDURE TCOSendDynamic (<*UNUSED*> self : TestChanOps;
                          val  : DynamicInt.T;
                          cl   : Process.Closure) : BOOLEAN =
  BEGIN
    RETURN TestChan.SendDynamic(chan, val, cl);
  END TCOSendDynamic;

PROCEDURE TCORecvDynamic (<*UNUSED*> self : TestChanOps;
                          val  : DynamicInt.T;
                          cl   : Process.Closure) : BOOLEAN =
  BEGIN
    RETURN TestChan.RecvDynamic(chan, val, cl);
  END TCORecvDynamic;

PROCEDURE TCOSendProbe (<*UNUSED*> self : TestChanOps;
                        cl   : Process.Closure) : BOOLEAN =
  BEGIN
    RETURN TestChan.SendProbe(chan, cl);
  END TCOSendProbe;

PROCEDURE TCORecvProbe (<*UNUSED*> self : TestChanOps;
                        cl   : Process.Closure) : BOOLEAN =
  BEGIN
    RETURN TestChan.RecvProbe(chan, cl);
  END TCORecvProbe;

(* ================================================================
   Foreign receiver — receives and prints integers
   ================================================================ *)

PROCEDURE ForeignReceiver (ports : CastProcess.PortTable) =
  VAR
    inp := ports.get(Atom.FromText("inp"));
  BEGIN
    FOR i := 1 TO NumValues DO
      VAR val := CastProcess.Recv(inp); BEGIN
        IO.Put("Receiver: got "
               & Fmt.Int(CastProcess.ToInteger(val)) & "\n");
      END;
    END;
    IO.Put("Receiver: done\n");
  END ForeignReceiver;

(* ================================================================
   Main — wire everything up and run
   ================================================================ *)

BEGIN
  IO.Put("=== CastProcess foreign process test ===\n");

  (* Create channel: 64-bit, zero slack *)
  chan := TestChan.New("test_chan", 0, 1);

  (* Create sender frame *)
  VAR frameId := Process.NextFrameId(); BEGIN
    senderFrame := NEW(SenderFrame,
                       name     := "Sender",
                       typeName := "SenderProc",
                       id       := frameId);
    senderFrame.dummy := NEW(Process.DummyClosure,
                             name    := "Sender$dummy",
                             id      := Process.NextId(),
                             fr      := senderFrame,
                             frameId := frameId);
  END;

  (* Mark sender as writer *)
  chan.markWriter(senderFrame);

  (* Register sender with the simulator *)
  CspSim.RegisterProcess(senderFrame);

  (* Set up foreign receiver *)
  VAR
    recvOps   := NEW(TestChanOps);
    recvPort  := CastProcessRep.NewPort(
                     Atom.FromText("inp"),
                     CastProcessRep.Direction.Input,
                     recvOps,
                     TestChan.Bitwidth);
    portTable := CastProcessRep.NewPortTable(
                     ARRAY OF CastProcess.Port { recvPort });
  BEGIN
    (* Start foreign process — creates frame, wires ports,
       schedules start closure.  We pass Scheduler.Schedule
       as the callback since we can't call it from CastProcess
       directly (generic module). *)
    CastProcessRep.Start("Receiver",
                          ForeignReceiver,
                          portTable,
                          NIL, (* sched — will be set by Scheduler.Run *)
                          Scheduler.Schedule);

    (* Mark channel reader *)
    chan.markReader(CastProcessRep.GetFrame(recvPort));

    (* Register the foreign process frame *)
    CspSim.RegisterProcess(CastProcessRep.GetFrame(recvPort));
  END;

  IO.Put("Setup complete, starting scheduler...\n");

  (* Run scheduler — creates the scheduler object, sets process
     affinities, calls start() on all processes, and enters
     the scheduling loop. *)
  Scheduler.Run();

  (* Give the foreign thread time to finish *)
  Thread.Pause(2.0d0);

  IO.Put("=== Test complete ===\n");
END Main.
