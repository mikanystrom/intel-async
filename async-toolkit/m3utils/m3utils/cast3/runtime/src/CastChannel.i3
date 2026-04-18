(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastChannel — Channel handle.

   Opaque handle to a point-to-point communication channel.
   The channel itself is managed by the CSP scheduler;
   this type exists so external procedures can reference
   channels by handle. *)

INTERFACE CastChannel;

CONST Brand = "CastChannel";

TYPE T <: ROOT;

END CastChannel.
