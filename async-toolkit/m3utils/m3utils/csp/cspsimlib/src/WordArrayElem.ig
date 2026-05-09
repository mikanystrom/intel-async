(* Copyright (c) 2026 Mika Nystrom.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* WordArrayElem: element type for Channel generic (backward compat).
   Wraps the existing ARRAY [0..NWords-1] OF Word.T buffer element
   with a trivial Copy (M3 array assignment).
   Parameterized on Type (same Type that Channel uses — provides Width). *)

GENERIC INTERFACE WordArrayElem(Type);
IMPORT Word;

CONST
  NWords = (Type.Width - 1) DIV BITSIZE(Word.T) + 1;

TYPE
  T = ARRAY [0 .. NWords - 1] OF Word.T;

CONST Brand = "WordArray(" & Type.Brand & ")";

PROCEDURE Copy(VAR dst : T; READONLY src : T);
PROCEDURE Init(VAR x : T);

END WordArrayElem.
