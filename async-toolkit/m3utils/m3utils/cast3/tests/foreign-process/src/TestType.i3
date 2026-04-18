(* TestType — Channel type descriptor for 64-bit integer channels. *)
INTERFACE TestType;
IMPORT Word;

TYPE T = INTEGER;

CONST
  Brand  = "TestType";
  Width  = BITSIZE(Word.T);  (* 64 on ARM64 *)
  Signed = FALSE;
  Wide   = FALSE;

END TestType.
