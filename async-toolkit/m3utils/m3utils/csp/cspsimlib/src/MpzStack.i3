(* Copyright (c) 2026 Intel Corporation.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* MpzStack -- stack-allocated Mpz operations.
   Operates on MpzRep.Val directly (no heap object wrapper).
   For procedure-local temporaries in compiled CHP-3 code.

   Usage:
     VAR v: MpzStack.T;
     BEGIN
       MpzStack.Init(v);
       MpzStack.SetSi(v, 42);
       (* ... operations on v ... *)
       MpzStack.Clear(v);
     END

   Init MUST be called before any operation.
   Clear MUST be called before scope exit (frees GMP limbs).
*)

UNSAFE INTERFACE MpzStack;
IMPORT MpzRep, Mpz, Word;

TYPE T = MpzRep.Val;

(* Lifecycle *)
PROCEDURE Init(VAR t: T);
PROCEDURE Clear(VAR t: T);
PROCEDURE InitSi(VAR t: T; val: INTEGER);
PROCEDURE InitUi(VAR t: T; val: Word.T);

(* Assignment *)
PROCEDURE SetSi(VAR t: T; val: INTEGER);
PROCEDURE SetUi(VAR t: T; val: Word.T);
PROCEDURE Set(VAR dst: T; READONLY src: T);
PROCEDURE SetMpz(VAR dst: T; src: Mpz.T);
PROCEDURE ToMpz(READONLY src: T; dst: Mpz.T);

(* Conversion *)
PROCEDURE GetSi(READONLY t: T): INTEGER;
PROCEDURE GetUi(READONLY t: T): Word.T;

(* Arithmetic: dst := op(a, b) *)
PROCEDURE Add(VAR dst: T; READONLY a, b: T);
PROCEDURE Sub(VAR dst: T; READONLY a, b: T);
PROCEDURE Mul(VAR dst: T; READONLY a, b: T);
PROCEDURE Neg(VAR dst: T; READONLY a: T);
PROCEDURE Abs(VAR dst: T; READONLY a: T);

(* Bitwise *)
PROCEDURE And(VAR dst: T; READONLY a, b: T);
PROCEDURE Ior(VAR dst: T; READONLY a, b: T);
PROCEDURE Xor(VAR dst: T; READONLY a, b: T);
PROCEDURE Com(VAR dst: T; READONLY a: T);

(* Division *)
PROCEDURE FdivQ(VAR dst: T; READONLY a, b: T);
PROCEDURE FdivR(VAR dst: T; READONLY a, b: T);
PROCEDURE TdivQ(VAR dst: T; READONLY a, b: T);
PROCEDURE TdivR(VAR dst: T; READONLY a, b: T);

(* Shift *)
PROCEDURE LeftShift(VAR dst: T; READONLY src: T; amt: CARDINAL);
PROCEDURE RightShift(VAR dst: T; READONLY src: T; amt: CARDINAL);

(* Comparison *)
PROCEDURE Cmp(READONLY a, b: T): INTEGER;
PROCEDURE CmpSi(READONLY a: T; val: INTEGER): INTEGER;

END MpzStack.
