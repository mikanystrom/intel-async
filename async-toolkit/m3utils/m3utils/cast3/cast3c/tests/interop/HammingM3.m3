(* HammingM3.m3 — Hamming weight (popcount) in Modula-3.

   Kernighan's bit-counting trick: v & (v-1) clears the
   lowest set bit, so we count iterations until zero. *)

MODULE HammingM3;
IMPORT Word;

PROCEDURE Weight (n : CARDINAL) : CARDINAL =
  VAR v := n; count : CARDINAL := 0;
  BEGIN
    WHILE v # 0 DO
      v := Word.And(v, v - 1);
      INC(count);
    END;
    RETURN count;
  END Weight;

BEGIN
END HammingM3.
