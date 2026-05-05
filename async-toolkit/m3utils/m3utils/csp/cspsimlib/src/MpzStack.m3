(* Copyright (c) 2026 Intel Corporation.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* MpzStack -- stack-allocated Mpz operations.
   Each procedure takes ADR of MpzRep.Val and calls the same
   GMP C functions that Mpz.m3/MpzOps.m3 use via MpzP. *)

UNSAFE MODULE MpzStack;
IMPORT MpzRep;
IMPORT MpzP AS P;
<*NOWARN*>IMPORT Mpz, Word;

(* Lifecycle *)

PROCEDURE Init(VAR t: T) =
  BEGIN P.c_init(ADR(t)) END Init;

PROCEDURE Clear(VAR t: T) =
  BEGIN P.c_clear(ADR(t)) END Clear;

PROCEDURE InitSi(VAR t: T; val: INTEGER) =
  BEGIN P.c_init_set_si(ADR(t), val) END InitSi;

PROCEDURE InitUi(VAR t: T; val: Word.T) =
  BEGIN P.c_init_set_ui(ADR(t), val) END InitUi;

(* Assignment *)

PROCEDURE SetSi(VAR t: T; val: INTEGER) =
  BEGIN P.c_set_si(ADR(t), val) END SetSi;

PROCEDURE SetUi(VAR t: T; val: Word.T) =
  BEGIN P.c_set_ui(ADR(t), val) END SetUi;

PROCEDURE Set(VAR dst: T; READONLY src: T) =
  BEGIN P.c_set(ADR(dst), ADR(src)) END Set;

PROCEDURE SetMpz(VAR dst: T; src: Mpz.T) =
  BEGIN
    (* MpzRep reveals Mpz.T with .val field *)
    P.c_set(ADR(dst), ADR(src.val))
  END SetMpz;

PROCEDURE ToMpz(READONLY src: T; dst: Mpz.T) =
  BEGIN
    P.c_set(ADR(dst.val), ADR(src))
  END ToMpz;

(* Conversion *)

PROCEDURE GetSi(READONLY t: T): INTEGER =
  BEGIN RETURN P.c_get_si(ADR(t)) END GetSi;

PROCEDURE GetUi(READONLY t: T): Word.T =
  BEGIN RETURN P.c_get_ui(ADR(t)) END GetUi;

(* Arithmetic *)

PROCEDURE Add(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_add(ADR(dst), ADR(a), ADR(b)) END Add;

PROCEDURE Sub(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_sub(ADR(dst), ADR(a), ADR(b)) END Sub;

PROCEDURE Mul(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_mul(ADR(dst), ADR(a), ADR(b)) END Mul;

PROCEDURE Neg(VAR dst: T; READONLY a: T) =
  BEGIN P.c_neg(ADR(dst), ADR(a)) END Neg;

PROCEDURE Abs(VAR dst: T; READONLY a: T) =
  BEGIN P.c_abs(ADR(dst), ADR(a)) END Abs;

(* Bitwise *)

PROCEDURE And(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_and(ADR(dst), ADR(a), ADR(b)) END And;

PROCEDURE Ior(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_ior(ADR(dst), ADR(a), ADR(b)) END Ior;

PROCEDURE Xor(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_xor(ADR(dst), ADR(a), ADR(b)) END Xor;

PROCEDURE Com(VAR dst: T; READONLY a: T) =
  BEGIN P.c_com(ADR(dst), ADR(a)) END Com;

(* Division *)

PROCEDURE FdivQ(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_fdiv_q(ADR(dst), ADR(a), ADR(b)) END FdivQ;

PROCEDURE FdivR(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_fdiv_r(ADR(dst), ADR(a), ADR(b)) END FdivR;

PROCEDURE TdivQ(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_tdiv_q(ADR(dst), ADR(a), ADR(b)) END TdivQ;

PROCEDURE TdivR(VAR dst: T; READONLY a, b: T) =
  BEGIN P.c_tdiv_r(ADR(dst), ADR(a), ADR(b)) END TdivR;

(* Shift *)

PROCEDURE LeftShift(VAR dst: T; READONLY src: T; amt: CARDINAL) =
  BEGIN P.c_mul_2exp(ADR(dst), ADR(src), amt) END LeftShift;

PROCEDURE RightShift(VAR dst: T; READONLY src: T; amt: CARDINAL) =
  BEGIN P.c_fdiv_q_2exp(ADR(dst), ADR(src), amt) END RightShift;

(* Comparison *)

PROCEDURE Cmp(READONLY a, b: T): INTEGER =
  BEGIN RETURN P.c_cmp(ADR(a), ADR(b)) END Cmp;

PROCEDURE CmpSi(READONLY a: T; val: INTEGER): INTEGER =
  BEGIN RETURN P.c_cmp_si(ADR(a), val) END CmpSi;

BEGIN END MpzStack.
