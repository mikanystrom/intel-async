(* CastChpBindings.i3 — scratch variable bindings for CHP-3 procedures.
   See csp/doc/procedure-compilation.tex §CastChpBindings. *)
INTERFACE CastChpBindings;
IMPORT DynamicInt;
TYPE T = RECORD
  a, b, c : DynamicInt.T;
END;
END CastChpBindings.
