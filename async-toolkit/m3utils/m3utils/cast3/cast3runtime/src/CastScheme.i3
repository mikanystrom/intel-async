(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* CastScheme — Bridge between CHP-3 runtime values and mscheme.

   Converts Cast* values to Scheme objects and back.  Uses the
   real mscheme API: Scheme.T.evalInGlobalEnv, Scheme.T.bind,
   SchemeSymbol, SchemePair, etc.

   This is NOT a general-purpose Scheme bridge.  It covers the
   subset needed for CHP-3 external procedures implemented in
   Scheme:
     - Integer values  (CastNumeric <-> SchemeObject via integer)
     - Boolean values  (CastBool <-> SchemeBoolean)
     - String values   (CastString <-> TEXT <-> SchemeString)
     - Procedure call  (call a Scheme procedure with Cast* args)

   Does NOT handle records, arrays, or channels — those must be
   decomposed into scalars before crossing the Scheme boundary. *)

INTERFACE CastScheme;
IMPORT CastObject;
IMPORT Scheme;

CONST Brand = "CastScheme";

EXCEPTION Error(TEXT);

PROCEDURE ToScheme (val : CastObject.T; interp : Scheme.T)
  : Scheme.Object RAISES { Error };
  (* Convert a Cast* value to a Scheme object.
     CastNumeric -> Scheme integer
     CastBool -> Scheme boolean
     CastString -> Scheme string
     CastNil -> Scheme '()
     Others -> RAISE Error *)

PROCEDURE FromScheme (obj : Scheme.Object; interp : Scheme.T)
  : CastObject.T RAISES { Error };
  (* Convert a Scheme object to a Cast* value.
     Scheme integer -> CastInt (unbounded)
     Scheme boolean -> CastBool
     Scheme string -> CastString
     Scheme '() -> CastNil
     Others -> RAISE Error *)

PROCEDURE Call (interp    : Scheme.T;
                procName  : TEXT;
                args      : ARRAY OF CastObject.T)
  : CastObject.T RAISES { Error, Scheme.E };
  (* Call a Scheme procedure by name with Cast* arguments.
     Converts args to Scheme, builds (proc arg1 arg2 ...),
     evaluates in interp's global environment, converts result
     back to Cast*.

     This is the primary entry point for CHP-3 external
     procedures implemented in Scheme. *)

END CastScheme.
