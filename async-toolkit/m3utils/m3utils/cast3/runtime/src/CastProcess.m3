(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastProcess — Foreign process runtime.

   Bridges between CHP cooperative scheduling and M3 threads.
   Each foreign process runs in its own thread.  Channel operations
   are executed on the scheduler thread via closures to maintain
   thread safety and keep the scheduler alive.

   Design: when the foreign thread calls Send or Recv, it sets up
   the operation on the port and signals the scheduler to run the
   port's closure.  The closure performs the channel operation on
   the scheduler thread.  If the operation completes, the closure
   signals the foreign thread.  If it blocks, the channel stores
   the closure as the waiter, and it will be rescheduled by the
   partner via ScheduleComm. *)

MODULE CastProcess EXPORTS CastProcess, CastProcessRep;
IMPORT Atom, Thread, Mpz;
IMPORT CastObject;
IMPORT CspCompiledProcess AS Process;
IMPORT CspScheduler;
<*NOWARN*>IMPORT DynamicInt;
IMPORT RTProcess;

(* ================================================================
   Port — revealed type
   ================================================================ *)

TYPE
  OpKind = { None, Send, Recv, SendProbe, RecvProbe, Peek };

REVEAL
  Port = ROOT BRANDED Brand & ".Port" OBJECT
    portName : Atom.T;
    dir      : Direction;
    ops      : ChannelOps;
    width    : CARDINAL;
    maker    : RecvFactory;
    frame    : Process.Frame;        (* set by Start *)
    closure  : PortClosure;          (* set by Start *)
    mu       : Thread.Mutex;
    cond     : Thread.Condition;
    wakeup   : BOOLEAN := FALSE;
    opKind   : OpKind := OpKind.None;
    sendBuf  : Mpz.T;               (* value for Send *)
    recvBuf  : Mpz.T;               (* value from Recv *)
    peekBuf  : Mpz.T;               (* buffered value from Peek *)
    peekValid: BOOLEAN := FALSE;     (* TRUE if peekBuf holds a value *)
    probeRes : BOOLEAN := FALSE;     (* result of Probe *)
    schedFn  : ScheduleProc;        (* set by Start *)
  END;

(* ================================================================
   PortTable — revealed type
   ================================================================ *)

TYPE
  PortEntry = RECORD
    name : Atom.T;
    port : Port;
  END;

REVEAL
  PortTable = PublicPortTable BRANDED Brand & ".PortTable" OBJECT
    entries : REF ARRAY OF PortEntry;
    nPorts  : CARDINAL;
  OVERRIDES
    get   := PTGet;
    count := PTCount;
    nth   := PTNth;
    name  := PTName;
  END;

PROCEDURE PTGet (self : PortTable; nm : Atom.T) : Port =
  BEGIN
    FOR i := 0 TO self.nPorts - 1 DO
      IF self.entries[i].name = nm THEN
        RETURN self.entries[i].port;
      END;
    END;
    RTProcess.Crash("CastProcess.PortTable.get: port not found: "
                    & Atom.ToText(nm));
    <*ASSERT FALSE*>
  END PTGet;

PROCEDURE PTCount (self : PortTable) : CARDINAL =
  BEGIN RETURN self.nPorts END PTCount;

PROCEDURE PTNth (self : PortTable; i : CARDINAL) : Port =
  BEGIN
    <*ASSERT i < self.nPorts*>
    RETURN self.entries[i].port;
  END PTNth;

PROCEDURE PTName (self : PortTable; i : CARDINAL) : Atom.T =
  BEGIN
    <*ASSERT i < self.nPorts*>
    RETURN self.entries[i].name;
  END PTName;

(* ================================================================
   PortClosure — executes channel operations on the scheduler thread
   ================================================================ *)

TYPE
  PortClosure = Process.Closure BRANDED Brand & ".PortCl" OBJECT
    port : Port;
  OVERRIDES
    run := PortClosureRun;
  END;

PROCEDURE PortClosureRun (self : PortClosure) =
  (* Called by the scheduler.  Performs the pending channel
     operation.  If it succeeds, signals the foreign thread.
     If it blocks, the channel stores this closure as the
     waiter; when the partner communicates, ScheduleComm
     reschedules us and we retry. *)
  VAR
    p  := self.port;
    ok : BOOLEAN;
  BEGIN
    CASE p.opKind OF
    | OpKind.Send =>
      ok := p.ops.sendDynamic(p.sendBuf, self);
      IF ok THEN
        LOCK p.mu DO
          p.opKind := OpKind.None;
          p.wakeup := TRUE;
          Thread.Signal(p.cond);
        END;
      END;
      (* If !ok, channel stored us as waiter — we'll be rescheduled. *)
    | OpKind.Recv =>
      ok := p.ops.recvDynamic(p.recvBuf, self);
      IF ok THEN
        LOCK p.mu DO
          p.opKind := OpKind.None;
          p.wakeup := TRUE;
          Thread.Signal(p.cond);
        END;
      END;
    | OpKind.SendProbe =>
      LOCK p.mu DO
        p.probeRes := p.ops.sendProbe(self);
        p.opKind := OpKind.None;
        p.wakeup := TRUE;
        Thread.Signal(p.cond);
      END;
    | OpKind.RecvProbe =>
      LOCK p.mu DO
        p.probeRes := p.ops.recvProbe(self);
        p.opKind := OpKind.None;
        p.wakeup := TRUE;
        Thread.Signal(p.cond);
      END;
    | OpKind.Peek =>
      (* Peek: read the value but mark it as buffered so a
         subsequent Recv returns the same value without another
         channel operation.  The channel token IS consumed here
         (cspc channels don't support non-consuming read), but
         the value is cached in peekBuf so the foreign code sees
         non-consuming semantics. *)
      ok := p.ops.recvDynamic(p.recvBuf, self);
      IF ok THEN
        LOCK p.mu DO
          Mpz.set(p.peekBuf, p.recvBuf);
          p.peekValid := TRUE;
          p.opKind := OpKind.None;
          p.wakeup := TRUE;
          Thread.Signal(p.cond);
        END;
      END;
    | OpKind.None =>
      (* Spurious run — nothing to do *)
    END;
  END PortClosureRun;

(* ================================================================
   ForeignFrame — Process.Frame for foreign processes
   ================================================================ *)

TYPE
  ForeignFrame = Process.Frame OBJECT
    entry        : Entry;
    ports        : PortTable;
    scheduleProc : ScheduleProc;
    startCl      : StartClosure := NIL;
    aliveMu      : Thread.Mutex;      (* protects alive flag *)
    alive        : BOOLEAN := TRUE;   (* foreign thread still running *)
  OVERRIDES
    start := ForeignStart;
  END;

  StartClosure = Process.Closure BRANDED Brand & ".Start" OBJECT
    ff : ForeignFrame;
  OVERRIDES
    run := StartRun;
  END;

  (* MonitorClosure keeps the scheduler alive while the foreign
     thread is running.  It reschedules itself every timestep,
     and also checks for pending port operations submitted by
     the foreign thread — scheduling them on the scheduler
     thread to avoid concurrent Schedule calls. *)
  MonitorClosure = Process.Closure BRANDED Brand & ".Monitor" OBJECT
    ff       : ForeignFrame;
    schedFn  : ScheduleProc;
  OVERRIDES
    run := MonitorRun;
  END;

  ForeignThread = Thread.Closure OBJECT
    ff : ForeignFrame;
  OVERRIDES
    apply := ForeignApply;
  END;

PROCEDURE ForeignStart (self : ForeignFrame) =
  BEGIN
    self.scheduleProc(self.startCl);
  END ForeignStart;

PROCEDURE StartRun (self : StartClosure) =
  VAR
    monitor := NEW(MonitorClosure,
                   name    := self.ff.name & "$monitor",
                   id      := Process.NextId(),
                   fr      := self.ff,
                   frameId := self.ff.id,
                   ff      := self.ff,
                   schedFn := self.ff.scheduleProc);
  BEGIN
    (* Fork the foreign thread *)
    EVAL Thread.Fork(NEW(ForeignThread, ff := self.ff));
    (* Schedule the monitor to keep the scheduler alive *)
    monitor.schedFn(monitor);
  END StartRun;

PROCEDURE MonitorRun (self : MonitorClosure) =
  VAR pending : BOOLEAN;
      isAlive : BOOLEAN;
  BEGIN
    LOCK self.ff.aliveMu DO isAlive := self.ff.alive END;
    IF isAlive THEN
      (* Check each port for pending operations *)
      FOR i := 0 TO self.ff.ports.nPorts - 1 DO
        VAR p := self.ff.ports.entries[i].port; BEGIN
          LOCK p.mu DO pending := p.opKind # OpKind.None END;
          IF pending THEN
            self.schedFn(p.closure);
          END;
        END;
      END;
      (* Keep the scheduler alive *)
      self.schedFn(self);
    END;
  END MonitorRun;

PROCEDURE ForeignApply (self : ForeignThread) : REFANY =
  BEGIN
    self.ff.entry(self.ff.ports);
    LOCK self.ff.aliveMu DO self.ff.alive := FALSE END;
    RETURN NIL;
  END ForeignApply;

(* ================================================================
   Type conversion: CastObject.T -> Mpz.T for sending
   ================================================================ *)

PROCEDURE TypeToMpz (val : CastObject.T; buf : Mpz.T) =
  BEGIN
    TYPECASE val OF
    | NULL =>
      Mpz.set_si(buf, 0);
    | MpzValue(mv) =>
      Mpz.set(buf, mv.mpz);
    ELSE
      RTProcess.Crash("CastProcess.Send: unsupported type: "
                      & val.typeName()
                      & " — use CastProcess.FromInteger or "
                      & "CastProcess.FromMpz to create sendable values");
    END;
  END TypeToMpz;

(* ================================================================
   MpzValue — minimal CastObject.T wrapper for Mpz values
   ================================================================ *)

TYPE
  MpzValue = CastObject.T OBJECT
    mpz : Mpz.T;
    w   : CARDINAL;
  OVERRIDES
    typeName := MpzTypeName;
    toText   := MpzToText;
  END;

PROCEDURE MpzTypeName (<*UNUSED*> self : MpzValue) : TEXT =
  BEGIN RETURN "bits" END MpzTypeName;

PROCEDURE MpzToText (self : MpzValue) : TEXT =
  BEGIN RETURN Mpz.FormatDecimal(self.mpz) END MpzToText;

(* ================================================================
   Blocking channel operations
   ================================================================ *)

PROCEDURE SubmitAndWait (p : Port) =
  (* Set the pending operation and wait for the MonitorClosure
     (running on the scheduler thread) to schedule and complete
     it.  The operation kind is already set by the caller. *)
  BEGIN
    LOCK p.mu DO
      WHILE NOT p.wakeup DO
        Thread.Wait(p.mu, p.cond);
      END;
      p.wakeup := FALSE;
    END;
  END SubmitAndWait;

PROCEDURE Send (p : Port; val : CastObject.T) =
  BEGIN
    <*ASSERT p.dir = Direction.Output*>
    TypeToMpz(val, p.sendBuf);
    LOCK p.mu DO p.opKind := OpKind.Send END;
    SubmitAndWait(p);
  END Send;

PROCEDURE Recv (p : Port) : CastObject.T =
  BEGIN
    <*ASSERT p.dir = Direction.Input*>
    (* If a Peek buffered a value, return that instead of
       doing another channel receive.  This ensures Peek
       followed by Recv returns the same value. *)
    LOCK p.mu DO
      IF p.peekValid THEN
        p.peekValid := FALSE;
        IF p.maker # NIL THEN
          RETURN p.maker(p.peekBuf, p.width);
        ELSE
          VAR copy := Mpz.New(); BEGIN
            Mpz.set(copy, p.peekBuf);
            RETURN NEW(MpzValue, mpz := copy, w := p.width);
          END;
        END;
      END;
    END;
    LOCK p.mu DO p.opKind := OpKind.Recv END;
    SubmitAndWait(p);
    IF p.maker # NIL THEN
      RETURN p.maker(p.recvBuf, p.width);
    ELSE
      VAR copy := Mpz.New(); BEGIN
        Mpz.set(copy, p.recvBuf);
        RETURN NEW(MpzValue, mpz := copy, w := p.width);
      END;
    END;
  END Recv;

PROCEDURE Probe (p : Port) : BOOLEAN =
  (* Non-blocking: check channel state directly.
     For input ports: TRUE if a value is available (or peeked).
     For output ports: TRUE if the receiver is ready.
     Does NOT block the foreign thread. *)
  BEGIN
    (* If a peeked value is buffered, input probe is TRUE *)
    IF p.dir = Direction.Input THEN
      LOCK p.mu DO
        IF p.peekValid THEN RETURN TRUE END;
      END;
      RETURN p.ops.recvProbe(p.closure);
    ELSE
      RETURN p.ops.sendProbe(p.closure);
    END;
  END Probe;

PROCEDURE Peek (p : Port) : CastObject.T =
  (* Read the next value WITHOUT consuming it.  The value is
     buffered in peekBuf so a subsequent Recv returns the same
     value.  If a peek is already buffered, return it directly. *)
  BEGIN
    <*ASSERT p.dir = Direction.Input*>
    LOCK p.mu DO
      IF p.peekValid THEN
        (* Already peeked — return buffered value *)
        IF p.maker # NIL THEN
          RETURN p.maker(p.peekBuf, p.width);
        ELSE
          VAR copy := Mpz.New(); BEGIN
            Mpz.set(copy, p.peekBuf);
            RETURN NEW(MpzValue, mpz := copy, w := p.width);
          END;
        END;
      END;
    END;
    (* No buffered value — do a real receive via the scheduler,
       but buffer the result so Recv can return it later. *)
    LOCK p.mu DO p.opKind := OpKind.Peek END;
    SubmitAndWait(p);
    (* peekBuf and peekValid are now set by PortClosureRun *)
    IF p.maker # NIL THEN
      RETURN p.maker(p.peekBuf, p.width);
    ELSE
      VAR copy := Mpz.New(); BEGIN
        Mpz.set(copy, p.peekBuf);
        RETURN NEW(MpzValue, mpz := copy, w := p.width);
      END;
    END;
  END Peek;

(* ================================================================
   Construction API (exported via CastProcessRep)
   ================================================================ *)

PROCEDURE NewPort (name  : Atom.T;
                   dir   : Direction;
                   ops   : ChannelOps;
                   width : CARDINAL;
                   maker : RecvFactory := NIL) : Port =
  BEGIN
    RETURN NEW(Port,
               portName := name,
               dir      := dir,
               ops      := ops,
               width    := width,
               maker    := maker,
               frame    := NIL,
               closure  := NIL,
               sendBuf  := Mpz.New(),
               recvBuf  := Mpz.New(),
               peekBuf  := Mpz.New(),
               mu       := NEW(Thread.Mutex),
               cond     := NEW(Thread.Condition));
  END NewPort;

PROCEDURE NewPortTable (READONLY ports : ARRAY OF Port) : PortTable =
  VAR
    n   := NUMBER(ports);
    ent := NEW(REF ARRAY OF PortEntry, n);
  BEGIN
    FOR i := 0 TO n - 1 DO
      ent[i].name := ports[i].portName;
      ent[i].port := ports[i];
    END;
    RETURN NEW(PortTable, entries := ent, nPorts := n);
  END NewPortTable;

PROCEDURE GetFrame (port : Port) : Process.Frame =
  BEGIN
    RETURN port.frame;
  END GetFrame;

PROCEDURE Start (name     : TEXT;
                 entry    : Entry;
                 ports    : PortTable;
                 sched    : CspScheduler.T;
                 schedule : ScheduleProc) =
  VAR
    frameId := Process.NextFrameId();
    frame   := NEW(ForeignFrame,
                   name         := name,
                   typeName     := "CastProcess.Foreign",
                   id           := frameId,
                   affinity     := sched,
                   entry        := entry,
                   ports        := ports,
                   scheduleProc := schedule,
                   aliveMu      := NEW(Thread.Mutex));
  BEGIN
    (* Create the dummy closure for the frame *)
    frame.dummy := NEW(Process.DummyClosure,
                       name    := name & "$dummy",
                       id      := Process.NextId(),
                       fr      := frame,
                       frameId := frameId);

    (* Wire up each port with a PortClosure tied to this frame *)
    FOR i := 0 TO ports.nPorts - 1 DO
      VAR
        p  := ports.entries[i].port;
        cl := NEW(PortClosure,
                   name    := name & "$" & Atom.ToText(p.portName),
                   id      := Process.NextId(),
                   fr      := frame,
                   frameId := frameId,
                   port    := p);
      BEGIN
        p.frame   := frame;
        p.closure := cl;
        p.schedFn := schedule;
      END;
    END;

    (* Create the start closure *)
    frame.startCl := NEW(StartClosure,
                         name    := name & "$start",
                         id      := Process.NextId(),
                         fr      := frame,
                         frameId := frameId,
                         ff      := frame);
  END Start;

(* ================================================================
   Value constructors and extractors (exported via CastProcess)
   ================================================================ *)

PROCEDURE FromInteger (val : INTEGER) : CastObject.T =
  BEGIN
    RETURN NEW(MpzValue,
               mpz := Mpz.NewInt(val),
               w   := BITSIZE(INTEGER));
  END FromInteger;

PROCEDURE FromMpz (val : Mpz.T; width : CARDINAL) : CastObject.T =
  VAR copy := Mpz.New();
  BEGIN
    Mpz.set(copy, val);
    RETURN NEW(MpzValue, mpz := copy, w := width);
  END FromMpz;

PROCEDURE ToInteger (val : CastObject.T) : INTEGER =
  BEGIN
    TYPECASE val OF
    | MpzValue(mv) => RETURN Mpz.ToInteger(mv.mpz);
    ELSE
      RTProcess.Crash("CastProcess.ToInteger: not an MpzValue");
      RETURN 0;
    END;
  END ToInteger;

PROCEDURE ToMpz (val : CastObject.T) : Mpz.T =
  BEGIN
    TYPECASE val OF
    | MpzValue(mv) => RETURN mv.mpz;
    ELSE
      RTProcess.Crash("CastProcess.ToMpz: not an MpzValue");
      RETURN NIL;
    END;
  END ToMpz;

BEGIN
END CastProcess.
