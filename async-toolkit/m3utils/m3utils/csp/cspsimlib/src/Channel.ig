(* Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* Channel generic — typed Send/Recv with one Type parameter.
   Type provides: T, Width, Brand, Copy, Init.
   Distributed simulation (surrogates) disabled — see #92. *)

GENERIC INTERFACE Channel(Type);
IMPORT CspChannel;
IMPORT CspChannelOps1 AS CspChannelOps;
IMPORT CspCompiledProcess AS Process;

TYPE
  Ref = T;

  T <: CspChannel.T;

CONST Brand = "Channel(" & Type.Brand & ")";

PROCEDURE SendProbe(c : T; cl : Process.Closure) : BOOLEAN;

PROCEDURE Send(         c : T;
               READONLY x : Type.T;
               cl         : Process.Closure) : BOOLEAN;

PROCEDURE RecvProbe(c : T; cl : Process.Closure) : BOOLEAN;

PROCEDURE Recv(         c : T;
               VAR      x : Type.T;
               cl         : Process.Closure) : BOOLEAN;

PROCEDURE ChanDebug(chan : T) : TEXT;

PROCEDURE New(nm : TEXT; id : CARDINAL; slack : CARDINAL := 0) : Ref;

(* the following could ACTUALLY be moved out of here. *)
CONST Lock   = CspChannelOps.Lock;
CONST Unlock = CspChannelOps.Unlock;
CONST Ready  = CspChannelOps.Ready;
CONST Wait   = CspChannelOps.Wait;
CONST Unwait = CspChannelOps.Unwait;

END Channel.
