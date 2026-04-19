(* HammingM3.i3 — M3 implementation of Hamming weight (popcount).
   Called from CHP-3 via the FFI binding:
     external procedure hamming_weight(-n : bits[32]) : nat
       = m3 "HammingM3.Weight";

   The Cast* runtime converts the CHP-3 bits[32] argument to
   a CastBits.T, which CastM3.ToCardinal converts to CARDINAL
   for the M3 implementation. *)

INTERFACE HammingM3;

PROCEDURE Weight (n : CARDINAL) : CARDINAL;
  (* Returns the number of set bits in n. *)

END HammingM3.
