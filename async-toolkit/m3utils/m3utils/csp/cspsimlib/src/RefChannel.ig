(* Copyright (c) 2025-2026 Intel Corporation.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* RefChannel — channel generic for unbounded (reference) types.
   Unlike Channel.ig which uses packed Word.T arrays, RefChannel
   passes DynamicInt.T values by reference.  CHP-3 only. *)

GENERIC INTERFACE RefChannel();
IMPORT CspChannel;
IMPORT CspChannelOps1 AS CspChannelOps;
IMPORT CspCompiledProcess AS Process;
IMPORT DynamicInt;

TYPE
  Ref = T;

  T <: CspChannel.T;

  Surrogate <: CspChannel.T;

  Item = DynamicInt.T;

CONST Brand = "RefChannel";

PROCEDURE SendProbe(c : T; cl : Process.Closure) : BOOLEAN;

PROCEDURE Send(         c : T;
               READONLY x : Item;
               cl         : Process.Closure) : BOOLEAN;

PROCEDURE SendNative(    c : T;
                     x     : INTEGER;
                     cl    : Process.Closure) : BOOLEAN;

PROCEDURE SendDynamic(    c : T;
                      x     : DynamicInt.T;
                      cl    : Process.Closure) : BOOLEAN;

PROCEDURE SendBoolean(    c : T;
                      x     : BOOLEAN;
                      cl    : Process.Closure) : BOOLEAN;

PROCEDURE RecvProbe(c : T; cl : Process.Closure) : BOOLEAN;

PROCEDURE Recv(         c : T;
               VAR      x : Item;
               cl         : Process.Closure) : BOOLEAN;

PROCEDURE RecvNative(         c : T;
                     VAR      x : INTEGER;
                     cl         : Process.Closure) : BOOLEAN;

PROCEDURE RecvDynamic(         c : T;
                      x(*OUT*)   : DynamicInt.T;
                      cl         : Process.Closure) : BOOLEAN;

PROCEDURE ChanDebug(chan : T) : TEXT;

PROCEDURE New(nm : TEXT; id : CARDINAL; slack : CARDINAL := 0) : Ref;

CONST Lock   = CspChannelOps.Lock;
CONST Unlock = CspChannelOps.Unlock;
CONST Ready  = CspChannelOps.Ready;
CONST Wait   = CspChannelOps.Wait;
CONST Unwait = CspChannelOps.Unwait;

PROCEDURE MakeSurrogate  (t : T) : Surrogate;
PROCEDURE WriteSurrogate (s : Surrogate);
PROCEDURE ReadSurrogate  (t : T);
PROCEDURE UnmakeSurrogate(s : Surrogate) : T;

END RefChannel.
