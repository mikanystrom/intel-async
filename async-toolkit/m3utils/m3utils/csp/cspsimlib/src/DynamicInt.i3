(* Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information. *)
(* SPDX-License-Identifier: Apache-2.0 *)

INTERFACE DynamicInt;
IMPORT Mpz;
IMPORT Word;

TYPE T = Mpz.T;

CONST Width = LAST(CARDINAL);
CONST Brand = "DynamicInt";

PROCEDURE Copy(VAR dst : T; READONLY src : T);
PROCEDURE Init(VAR x : T);

CONST Format = Mpz.Format;
CONST FormatHexadecimal = Mpz.FormatHexadecimal;

(* the following two routines convert the value into the scratch space
   and return it *)
PROCEDURE ConvertNativeInt(scratch : T; native : INTEGER) : T;
PROCEDURE ConvertNativeWord(scratch : T; native : Word.T) : T;

PROCEDURE ConvertWideInt(scratch : T; wide : T) : T;

CONST ConvertDynamicInt = ConvertWideInt; (* dumb *)

PROCEDURE FromWordArray(VAR t : T; READONLY a : ARRAY OF Word.T);

PROCEDURE ToWordArray(READONLY t : T; VAR a : ARRAY OF Word.T);

(* CSP style division defines that x/0 is zero and x%0 is x, implement blo: *)
PROCEDURE Remainder (f0 : T; f1 : T; f2 : T);
PROCEDURE Quotient (f0 : T; f1 : T; f2 : T);

(* Floored division per M3 SRC-RR-52 §6.  Division by zero is a
   checked runtime error (assert failure), NOT return-zero like CSP. *)
PROCEDURE FlooredQuotient  (f0 : T; f1 : T; f2 : T);
PROCEDURE FlooredRemainder (f0 : T; f1 : T; f2 : T);

END DynamicInt.
