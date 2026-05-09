(* Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* Channel generic — typed Send/Recv with one Type parameter.
   Distributed simulation (surrogates) disabled — see #92.
   Surrogate method stubs crash if called. *)

GENERIC MODULE Channel(Type, CspDebug);

IMPORT CspChannel;
IMPORT CspChannelRep;

IMPORT Debug; FROM Debug IMPORT UnNil;
IMPORT CspCompiledProcess AS Process;
FROM CspCompiledProcess IMPORT DebugClosure;
IMPORT CspCompiledScheduler1 AS Scheduler;
FROM Fmt IMPORT Int, F, Bool, FN;
IMPORT CspSim;

CONST sendDebug = CspDebug.DebugSend;
CONST recvDebug = CspDebug.DebugRecv;
CONST probDebug = CspDebug.DebugProbe;

TYPE
  Buff     = ARRAY OF Type.T;
  TA       = ARRAY OF TEXT;

REVEAL
  T = CspChannel.T BRANDED Brand OBJECT
    data           : REF Buff;       (* size slack + 1 *)
    waiter         : Process.Closure;
  OVERRIDES
    makeSurrogate    := NoMakeSurrogate;
    readSurrogate    := NoOp;
    clean            := Clean;

    getReadUpdate    := NoGetReadUpdate;
    applyWriteUpdate := NoApplyWriteUpdate;

    unmakeSurrogate  := NoUnmakeSurrogate;
    writeSurrogate   := NoOp;
    getWriteUpdate   := NoGetWriteUpdate;
    applyReadUpdate  := NoApplyReadUpdate;

    markWriter       := MarkWriter;
    markReader       := MarkReader;
    isSurrogate      := ReturnFalse;

    isNilClosure     := MIsNilClosure;
  END;

(* Surrogate stubs — distributed sim disabled (#92). *)
PROCEDURE NoMakeSurrogate(<*UNUSED*>t : T) : CspChannel.T =
  BEGIN
    Debug.Error("Channel.MakeSurrogate: distributed sim disabled (#92)");
    RETURN NIL
  END NoMakeSurrogate;

PROCEDURE NoUnmakeSurrogate(<*UNUSED*>t : T) : CspChannel.T =
  BEGIN
    Debug.Error("Channel.UnmakeSurrogate: distributed sim disabled (#92)");
    RETURN NIL
  END NoUnmakeSurrogate;

PROCEDURE NoOp(<*UNUSED*>t : T) =
  BEGIN END NoOp;

PROCEDURE NoGetReadUpdate(<*UNUSED*>t : T) : CspChannel.ReadUpdate =
  BEGIN
    Debug.Error("Channel.GetReadUpdate: distributed sim disabled (#92)");
    RETURN NIL
  END NoGetReadUpdate;

PROCEDURE NoGetWriteUpdate(<*UNUSED*>t : T) : CspChannel.WriteUpdate =
  BEGIN
    Debug.Error("Channel.GetWriteUpdate: distributed sim disabled (#92)");
    RETURN NIL
  END NoGetWriteUpdate;

PROCEDURE NoApplyWriteUpdate(<*UNUSED*>t : T;
                             <*UNUSED*>u : CspChannel.WriteUpdate) =
  BEGIN
    Debug.Error("Channel.ApplyWriteUpdate: distributed sim disabled (#92)")
  END NoApplyWriteUpdate;

PROCEDURE NoApplyReadUpdate(<*UNUSED*>t : T;
                            <*UNUSED*>u : CspChannel.ReadUpdate) =
  BEGIN
    Debug.Error("Channel.ApplyReadUpdate: distributed sim disabled (#92)")
  END NoApplyReadUpdate;

PROCEDURE ReturnFalse(<*UNUSED*>t : T) : BOOLEAN =
  BEGIN RETURN FALSE END ReturnFalse;

PROCEDURE Clean(t : T) =
  BEGIN t.dirty := FALSE END Clean;

  (**********************************************************************)

PROCEDURE MarkWriter(t : T; frame : Process.Frame) =
  BEGIN t.writer := frame END MarkWriter;

PROCEDURE MarkReader(t : T; frame : Process.Frame) =
  BEGIN t.reader := frame END MarkReader;

  (**********************************************************************)

VAR
  ReaderNil := NEW(Process.Closure, name := "**READER-NIL("&Brand&")**");
  WriterNil := NEW(Process.Closure, name := "**WRITER-NIL("&Brand&")**");
  InitiaNil := NEW(Process.Closure, name := "**INITIA-NIL("&Brand&")**");

PROCEDURE IsNilClosure(cl : Process.Closure) : BOOLEAN =
  BEGIN
    <*ASSERT cl # NIL*>
    RETURN cl = ReaderNil OR cl = WriterNil OR cl = InitiaNil
  END IsNilClosure;

PROCEDURE MIsNilClosure(<*UNUSED*>t : T; cl : Process.Closure) : BOOLEAN =
  BEGIN
    RETURN IsNilClosure(cl)
  END MIsNilClosure;

(**********************************************************************)

PROCEDURE SendProbe(c : T; cl : Process.Closure) : BOOLEAN =
  BEGIN
    WITH res = c.wr # c.rd OR c.waiter = cl DO
      IF probDebug THEN
        Debug.Out(F("%s : %s SendProbe : return %s state %s",
                    Int(cl.frameId), c.nm,
                    Bool(res),
                    ChanDebug(c)))
      END;
      RETURN res
    END
  END SendProbe;

PROCEDURE Full(c : T) : BOOLEAN =
  BEGIN
    RETURN c.wr = c.rd
  END Full;

PROCEDURE Send(         c : T;
               READONLY x : Type.T;
               cl         : Process.Closure) : BOOLEAN =
  BEGIN
    <*ASSERT cl # NIL*>
    IF sendDebug THEN
      Debug.Out(F("%s : %s Send called : %s",
                  DebugClosure(cl), UnNil(c.nm),
                  ChanDebug(c)))
    END;

    (*
       the buffer is always big enough to write into
       (it's one bigger than the slack); that is, if we didn't have
       space, we would have suspended on the previous Send
    *)

    Type.Copy(c.data[c.wr], x);

    IF NOT IsNilClosure(c.selecter) THEN
      IF sendDebug THEN
        Debug.Out(F("%s : %s Send unlock select : %s", DebugClosure(cl),
                    c.nm,
                    DebugClosure(c.selecter)))
      END;
      Scheduler.ScheduleWait(cl, c.selecter)
    END;

    IF c.wr = c.rd THEN
      (* channel is full *)
      IF IsNilClosure(c.waiter) THEN
        IF sendDebug THEN
          Debug.Out(F("%s : %s Send wait", DebugClosure(cl), UnNil(c.nm)))
        END;
        c.waiter := cl;
        RETURN FALSE
      ELSIF c.waiter # cl THEN
        IF sendDebug THEN
          Debug.Out(
              F("%s : %s Send schedule reader %s",
                DebugClosure(cl), c.nm,
                DebugClosure(c.waiter))
          )
        END;
        Scheduler.ScheduleComm(cl, c.waiter);

        INC(c.wr);
        INC(c.writes);
        IF c.wr = c.slack + 1 THEN c.wr := 0 END;

        IF sendDebug THEN
          Debug.Out(F("%s : %s Send/full go : %s",
                      DebugClosure(cl), c.nm,
                      ChanDebug(c)))
        END;

        c.waiter := WriterNil;

        RETURN TRUE
      ELSE
        <*ASSERT FALSE*>
      END
    ELSE
      (* write to non-full : update write pointer *)
      INC(c.wr);
      INC(c.writes);
      IF c.wr = c.slack + 1 THEN c.wr := 0 END;

      IF sendDebug THEN
          Debug.Out(F("%s : %s Send go : %s",
                      DebugClosure(cl), UnNil(c.nm),
                      ChanDebug(c)))
      END;

      (* if anyone is sleeping on the channel, wake them up *)
      IF NOT IsNilClosure(c.waiter) THEN
        <*ASSERT c.waiter.frameId = c.reader.id*>
        IF sendDebug THEN
          Debug.Out(F("%s : %s Send schedule : %s",
                      DebugClosure(cl), c.nm,
                      DebugClosure(c.waiter)))
        END;
        Scheduler.ScheduleComm(cl, c.waiter);
        c.waiter := WriterNil
      END;

      RETURN TRUE
    END

  END Send;

  (*
     Schedule = we know it CAN run
     Release  = we know it MAY run
  *)

PROCEDURE RecvProbe(c : T; cl : Process.Closure) : BOOLEAN =
  VAR
    nxtRd : CARDINAL;
  BEGIN
    IF probDebug THEN
      Debug.Out(F("%s : %s RecvProbe %s",
                  DebugClosure(cl), c.nm,
                  ChanDebug(c)))
    END;

    <*ASSERT IsNilClosure(c.waiter) OR c.waiter.frameId # c.reader.id*>

    IF c.rd = c.slack THEN
      nxtRd := 0
    ELSE
      nxtRd := c.rd + 1
    END;

    WITH res = c.wr # nxtRd OR (NOT IsNilClosure(c.waiter) AND c.waiter.frameId = c.writer.id) DO

      IF probDebug THEN
        Debug.Out(F("%s : %s RecvProbe : return %s state %s",
                    DebugClosure(cl), c.nm,
                    Bool(res),
                    ChanDebug(c)))
      END;

      RETURN res
    END
  END RecvProbe;

PROCEDURE IsEmpty(c : T) : BOOLEAN =
  VAR
    nxtRd : CARDINAL;
  BEGIN
    IF c.rd = c.slack THEN
      nxtRd := 0
    ELSE
      nxtRd := c.rd + 1
    END;
    RETURN c.wr = nxtRd
  END IsEmpty;

PROCEDURE Recv(         c : T;
               VAR      x : Type.T;
               cl         : Process.Closure) : BOOLEAN =
  BEGIN
    IF NOT IsNilClosure(c.selecter) THEN
      Debug.Out(F("%s : %s Recv unlock select : %s",
                  DebugClosure(cl),
                  c.nm,
                  DebugClosure(c.selecter)));
      Scheduler.ScheduleWait(cl, c.selecter)
    END;

    VAR
      nxtRd : CARDINAL;
    BEGIN
      IF c.rd = c.slack THEN
        nxtRd := 0
      ELSE
        nxtRd := c.rd + 1
      END;

      IF c.writer = NIL THEN
        Debug.Error("Receiving on an unconnected channel : " & c.nm)
      END;

      IF c.wr = nxtRd AND IsNilClosure(c.waiter) THEN
        (* channel is empty -- just block *)
        IF recvDebug THEN
          Debug.Out(F("%s : %s Recv : wait %s",
                      DebugClosure(cl), c.nm,
                      ChanDebug(c)))
        END;

        c.waiter := cl;
        RETURN FALSE
      ELSE
        (* there is something in the channel, copy it in *)
        Type.Copy(x, c.data[nxtRd]);
        c.rd := nxtRd;

        IF recvDebug THEN
          Debug.Out(F("%s : %s Recv go : %s",
                      DebugClosure(cl), c.nm,
                      ChanDebug(c)))
        END;

        IF NOT IsNilClosure(c.waiter) THEN
          IF recvDebug THEN
            Debug.Out(F("%s : %s Recv : schedule %s",
                        DebugClosure(cl), c.nm,
                        DebugClosure(c.waiter)))
          END;
          <*ASSERT c.waiter.frameId = c.writer.id *>

          Scheduler.ScheduleComm(cl, c.waiter);
          c.waiter := ReaderNil
        END;

        RETURN TRUE
      END
    END
  END Recv;

PROCEDURE ChanDebug(chan : T) : TEXT =
  VAR
    waiterStr : TEXT;
  BEGIN
    IF chan = NIL THEN
      RETURN "**ChanDebug(NIL)**"
    END;

    <*ASSERT chan.waiter # NIL*>
    <*ASSERT chan.selecter # NIL*>

    IF IsNilClosure(chan.waiter) THEN
      waiterStr := chan.waiter.name
    ELSIF chan.waiter.frameId = chan.writer.id THEN
      waiterStr := "writer " & chan.waiter.fr.name & ":" & chan.waiter.name
    ELSIF chan.waiter.frameId = chan.reader.id THEN
      waiterStr := "reader " & chan.waiter.fr.name & ":" & chan.waiter.name
    ELSE
      Debug.Error("Interloper waiting on channel : " & chan.waiter.fr.name)
    END;

    RETURN FN("chan \"%s\" wr=%s rd=%s waiter=%s empty=%s full=%s",
              TA {UnNil(chan.nm),
                  Int(chan.wr),
                  Int(chan.rd),
                  waiterStr,
                  Bool(IsEmpty(chan)),
                  Bool(Full(chan))
    }
    )
  END ChanDebug;

PROCEDURE New(nm : TEXT; id, slack : CARDINAL) : T =
  BEGIN
    WITH res = NEW(T,
                   nm     := nm,
                   id     := id,
                   width  := Type.Width,
                   slack  := slack,
                   wr     := 0,
                   writes := 0,
                   rd     := slack,

                   writer    := NIL,
                   reader    := NIL,

                   waiter    := InitiaNil,
                   selecter  := InitiaNil,

                   readerNil := ReaderNil,
                   writerNil := WriterNil,

                   data   := NEW(REF Buff, slack + 1)) DO
      FOR i := 0 TO slack DO
        Type.Init(res.data[i])
      END;
      CspSim.RegisterEdge(res);
      RETURN res
    END
  END New;

BEGIN END Channel.
