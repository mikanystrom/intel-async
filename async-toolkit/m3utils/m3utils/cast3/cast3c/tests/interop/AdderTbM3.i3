(* AdderTbM3.i3 — M3 testbench for an 8-bit CHP adder.

   Generates random stimulus, drives the DUT via CHP channels,
   and checks results against a reference model. *)

INTERFACE AdderTbM3;
IMPORT AtomCastPortTbl;

PROCEDURE Run (ports : AtomCastPortTbl.T);

END AdderTbM3.
