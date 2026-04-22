(* Copyright (c) 2025-2026 Intel Corporation.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* RefChannel �� channel implementation for unbounded (reference) types.
   Buffer stores DynamicInt.T values directly (not packed into Word.T).
   CHP-3 only. *)

GENERIC MODULE RefChannel(CspDebug);

IMPORT CspChannel;
FROM CspChannel IMPORT ReadUpdate, WriteUpdate;
IMPORT CspChannelRep;
FROM CspChannelRep IMPORT End;

IMPORT Debug; FROM Debug IMPORT UnNil;
IMPORT CspCompiledProcess AS Process;
FROM CspCompiledProcess IMPORT DebugClosure;
IMPORT CspCompiledScheduler1 AS Scheduler;
FROM Fmt IMPORT Int, F, FN;
IMPORT DynamicInt;
IMPORT Mpz;
IMPORT CspSim;

CONST sendDebug = CspDebug.DebugSend;
CONST recvDebug = CspDebug.DebugRecv;
CONST probDebug = CspDebug.DebugProbe;
CONST surrDebug = sendDebug AND recvDebug;

TYPE
  Buff     = ARRAY OF Item;

REVEAL
  T = CspChannel.T BRANDED Brand OBJECT
    data           : REF Buff;       (* size slack + 1 *)
    surrog         : Surrogate := NIL;
    waiter         : Process.Closure;
  OVERRIDES
    makeSurrogate    := GenericMakeSurrogate;
    readSurrogate    := ReadSurrogate;
    clean            := Clean;
    getReadUpdate    := GetReadUpdate;
    applyWriteUpdate := ApplyWriteUpdate;
    markWriter       := MarkWriter;
    markReader       := MarkReader;
    isSurrogate      := ReturnFalse;
    isNilClosure     := MIsNilClosure;
  END;

REVEAL
  Surrogate = T BRANDED Brand & " Surrogate" OBJECT
    target : T;
    lastPwr        : CARDINAL;
  OVERRIDES
    unmakeSurrogate  := GenericUnmakeSurrogate;
    writeSurrogate   := WriteSurrogate;
    getWriteUpdate   := GetWriteUpdate;
    applyReadUpdate  := ApplyReadUpdate;
    isSurrogate      := ReturnTrue;
  END;

PROCEDURE ReturnFalse(<*UNUSED*>t : T) : BOOLEAN =
  BEGIN RETURN FALSE END ReturnFalse;

PROCEDURE ReturnTrue(<*UNUSED*>t : T) : BOOLEAN =
  BEGIN RETURN TRUE END ReturnTrue;

PROCEDURE Clean(t : T) =
  BEGIN t.dirty := FALSE END Clean;

PROCEDURE MarkWriter(t : T; frame : Process.Frame) =
  BEGIN t.writer := frame END MarkWriter;

PROCEDURE MarkReader(t : T; frame : Process.Frame) =
  BEGIN t.reader := frame END MarkReader;

PROCEDURE GenericMakeSurrogate(t : T) : CspChannel.T =
  BEGIN RETURN MakeSurrogate(t) END GenericMakeSurrogate;

PROCEDURE GenericUnmakeSurrogate(s : Surrogate) : CspChannel.T =
  BEGIN RETURN UnmakeSurrogate(s) END GenericUnmakeSurrogate;

VAR
  ReaderNil := NEW(Process.Closure, name := "**READER-NIL(" & Brand & ")**");
  WriterNil := NEW(Process.Closure, name := "**WRITER-NIL(" & Brand & ")**");
  InitiaNil := NEW(Process.Closure, name := "**INITIA-NIL(" & Brand & ")**");

PROCEDURE IsNilClosure(cl : Process.Closure) : BOOLEAN =
  BEGIN
    <*ASSERT cl # NIL*>
    RETURN cl = ReaderNil OR cl = WriterNil OR cl = InitiaNil
  END IsNilClosure;

PROCEDURE MIsNilClosure(<*UNUSED*>t : T; cl : Process.Closure) : BOOLEAN =
  BEGIN RETURN IsNilClosure(cl) END MIsNilClosure;

  (**********************************************************************)
  (* Channel operations: reference-based Send/Recv.                     *)
  (* Values are DynamicInt.T — copied via Mpz.set, not packed.          *)
  (**********************************************************************)

PROCEDURE SendProbe(c : T; cl : Process.Closure) : BOOLEAN =
  VAR
    poked := FALSE;
  BEGIN
    Scheduler.Lock(cl);
    IF probDebug THEN
      Debug.Out("RefChan.SendProbe " & c.nm & ": ")
    END;
    IF CspSim.CircIdx(c.wr + 1, c.slack + 1) = c.rd THEN
      IF probDebug THEN Debug.Out("NO" & "\n") END;
    ELSE
      poked := TRUE;
      IF probDebug THEN Debug.Out("YES" & "\n") END;
    END;
    Scheduler.Unlock(cl);
    RETURN poked
  END SendProbe;

PROCEDURE Send(         c : T;
               READONLY x : Item;
               cl         : Process.Closure) : BOOLEAN =
  BEGIN
    Scheduler.Lock(cl);
    IF sendDebug THEN
      Debug.Out("RefChan.Send " & c.nm & "\n")
    END;
    IF CspSim.CircIdx(c.wr + 1, c.slack + 1) = c.rd THEN
      c.waiter := cl;
      IF sendDebug THEN Debug.Out("  BLOCKED\n") END;
      Scheduler.Wait(cl);
      Scheduler.Unlock(cl);
      RETURN FALSE
    END;
    (* Copy value into buffer *)
    IF c.data[c.wr] = NIL THEN
      c.data[c.wr] := DynamicInt.New()
    END;
    Mpz.set(c.data[c.wr], x);
    c.wr := CspSim.CircIdx(c.wr + 1, c.slack + 1);
    c.writes := c.writes + 1;
    c.dirty := TRUE;
    (* Wake blocked receiver *)
    IF NOT IsNilClosure(c.waiter) AND c.waiter # cl THEN
      Scheduler.Ready(c.waiter);
      c.waiter := ReaderNil
    END;
    Scheduler.Unlock(cl);
    RETURN TRUE
  END Send;

PROCEDURE SendNative(    c : T;
                     x     : INTEGER;
                     cl    : Process.Closure) : BOOLEAN =
  VAR tmp := DynamicInt.FromInt(x);
  BEGIN
    RETURN Send(c, tmp, cl)
  END SendNative;

PROCEDURE SendDynamic(    c : T;
                      x     : DynamicInt.T;
                      cl    : Process.Closure) : BOOLEAN =
  BEGIN
    RETURN Send(c, x, cl)
  END SendDynamic;

PROCEDURE SendBoolean(    c : T;
                      x     : BOOLEAN;
                      cl    : Process.Closure) : BOOLEAN =
  BEGIN
    IF x THEN RETURN SendNative(c, 1, cl)
    ELSE RETURN SendNative(c, 0, cl)
    END
  END SendBoolean;

PROCEDURE RecvProbe(c : T; cl : Process.Closure) : BOOLEAN =
  VAR
    poked := FALSE;
  BEGIN
    Scheduler.Lock(cl);
    IF probDebug THEN
      Debug.Out("RefChan.RecvProbe " & c.nm & ": ")
    END;
    IF c.rd = c.wr THEN
      IF probDebug THEN Debug.Out("NO" & "\n") END;
    ELSE
      poked := TRUE;
      IF probDebug THEN Debug.Out("YES" & "\n") END;
    END;
    Scheduler.Unlock(cl);
    RETURN poked
  END RecvProbe;

PROCEDURE Recv(         c : T;
               VAR      x : Item;
               cl         : Process.Closure) : BOOLEAN =
  BEGIN
    Scheduler.Lock(cl);
    IF recvDebug THEN
      Debug.Out("RefChan.Recv " & c.nm & "\n")
    END;
    IF c.rd = c.wr THEN
      c.waiter := cl;
      IF recvDebug THEN Debug.Out("  BLOCKED\n") END;
      Scheduler.Wait(cl);
      Scheduler.Unlock(cl);
      RETURN FALSE
    END;
    (* Copy value from buffer *)
    IF x = NIL THEN x := DynamicInt.New() END;
    Mpz.set(x, c.data[c.rd]);
    c.rd := CspSim.CircIdx(c.rd + 1, c.slack + 1);
    c.dirty := TRUE;
    (* Wake blocked sender *)
    IF NOT IsNilClosure(c.waiter) AND c.waiter # cl THEN
      Scheduler.Ready(c.waiter);
      c.waiter := WriterNil
    END;
    Scheduler.Unlock(cl);
    RETURN TRUE
  END Recv;

PROCEDURE RecvNative(     c : T;
                     VAR      x : INTEGER;
                     cl         : Process.Closure) : BOOLEAN =
  VAR tmp := DynamicInt.New();
  BEGIN
    IF Recv(c, tmp, cl) THEN
      x := DynamicInt.IsNat(tmp);
      RETURN TRUE
    ELSE
      RETURN FALSE
    END
  END RecvNative;

PROCEDURE RecvDynamic(         c : T;
                      x(*OUT*)   : DynamicInt.T;
                      cl         : Process.Closure) : BOOLEAN =
  BEGIN
    RETURN Recv(c, x, cl)
  END RecvDynamic;

  (**********************************************************************)
  (* Surrogate operations                                               *)
  (**********************************************************************)

PROCEDURE MakeSurrogate(t : T) : Surrogate =
  VAR
    res := NEW(Surrogate,
               nm         := t.nm,
               id         := t.id,
               surrogate  := TRUE,
               slack      := t.slack,
               writer     := t.writer,
               reader     := t.reader,
               width      := t.width,
               readerNil  := ReaderNil,
               writerNil  := WriterNil,
               wr         := t.wr,
               writes     := t.writes,
               rd         := t.rd,
               waiter     := InitiaNil,
               selecter   := InitiaNil,
               lockwr     := FALSE,
               lockrd     := FALSE,
               dirty      := FALSE,
               target     := t,
               lastPwr    := t.wr);
  BEGIN
    res.data := NEW(REF Buff, t.slack + 1);
    FOR i := 0 TO t.slack DO
      res.data[i] := DynamicInt.New();
      IF t.data[i] # NIL THEN Mpz.set(res.data[i], t.data[i]) END
    END;
    t.surrog := res;
    RETURN res
  END MakeSurrogate;

PROCEDURE WriteSurrogate(s : Surrogate) =
  BEGIN
    IF surrDebug THEN
      Debug.Out("RefChan.WriteSurrogate " & s.nm & "\n")
    END;
    (* Copy written data to target *)
    WHILE s.lastPwr # s.wr DO
      IF s.target.data[s.lastPwr] = NIL THEN
        s.target.data[s.lastPwr] := DynamicInt.New()
      END;
      Mpz.set(s.target.data[s.lastPwr], s.data[s.lastPwr]);
      s.lastPwr := CspSim.CircIdx(s.lastPwr + 1, s.slack + 1)
    END;
    s.target.wr := s.wr;
    s.target.writes := s.writes
  END WriteSurrogate;

PROCEDURE ReadSurrogate(t : T) =
  BEGIN
    IF surrDebug THEN
      Debug.Out("RefChan.ReadSurrogate " & t.nm & "\n")
    END;
    IF t.surrog # NIL THEN
      t.surrog.rd := t.rd
    END
  END ReadSurrogate;

PROCEDURE UnmakeSurrogate(s : Surrogate) : T =
  BEGIN
    WriteSurrogate(s);
    s.target.surrog := NIL;
    RETURN s.target
  END UnmakeSurrogate;

PROCEDURE GetReadUpdate(t : T) : ReadUpdate =
  BEGIN RETURN NEW(ReadUpdate, rd := t.rd) END GetReadUpdate;

PROCEDURE ApplyWriteUpdate(t : T; upd : WriteUpdate) =
  BEGIN
    t.wr := upd.wr;
    t.writes := upd.writes
  END ApplyWriteUpdate;

PROCEDURE GetWriteUpdate(s : Surrogate) : WriteUpdate =
  BEGIN RETURN NEW(WriteUpdate, wr := s.wr, writes := s.writes)
  END GetWriteUpdate;

PROCEDURE ApplyReadUpdate(s : Surrogate; upd : ReadUpdate) =
  BEGIN s.rd := upd.rd END ApplyReadUpdate;

PROCEDURE ChanDebug(chan : T) : TEXT =
  BEGIN
    RETURN "RefChan(" & chan.nm & " rd=" & Int(chan.rd)
           & " wr=" & Int(chan.wr) & ")"
  END ChanDebug;

PROCEDURE New(nm : TEXT; id : CARDINAL; slack : CARDINAL := 0) : Ref =
  VAR
    res := NEW(T,
               nm        := nm,
               id        := id,
               slack     := slack,
               width     := 0,
               wr        := 0,
               writes    := 0,
               rd        := 0,
               readerNil := ReaderNil,
               writerNil := WriterNil,
               waiter    := InitiaNil,
               selecter  := InitiaNil,
               lockwr    := FALSE,
               lockrd    := FALSE,
               dirty     := FALSE,
               surrogate := FALSE);
  BEGIN
    res.data := NEW(REF Buff, slack + 1);
    FOR i := 0 TO slack DO
      res.data[i] := DynamicInt.New()
    END;
    RETURN res
  END New;

BEGIN END RefChannel.
