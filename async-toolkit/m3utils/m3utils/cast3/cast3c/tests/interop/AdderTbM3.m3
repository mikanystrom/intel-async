(* AdderTbM3.m3 — M3 testbench driving a CHP adder.

   Pattern:
   1. Look up ports A (output to DUT), B (output), S (input from DUT).
   2. For each test vector:
      a. Generate random a, b values.
      b. Send a on port A, send b on port B (parallel sends
         from the M3 side happen sequentially; the CHP adder
         uses a parallel receive "A?a, B?b" so both must
         complete before it produces a sum).
      c. Receive sum on port S.
      d. Compare against reference: (a + b) MOD 512.
   3. Print PASS/FAIL summary. *)

MODULE AdderTbM3;
IMPORT AtomCastPortTbl, CastPort, CastObject, CastOrdinal, CastM3;
IMPORT Atom, IO, Fmt, Word;

CONST NumTests = 100;
      Mask     = 16_FF;   (* 8-bit operand mask *)
      SumMask  = 16_1FF;  (* 9-bit result mask *)

VAR
  AAtom := Atom.FromText("A");
  BAtom := Atom.FromText("B");
  SAtom := Atom.FromText("S");

(* Simple PRNG: xorshift32.  Deterministic for reproducibility. *)
VAR seed : Word.T := 16_DEADBEEF;

PROCEDURE Rand () : Word.T =
  BEGIN
    seed := Word.Xor(seed, Word.LeftShift(seed, 13));
    seed := Word.Xor(seed, Word.RightShift(seed, 17));
    seed := Word.Xor(seed, Word.LeftShift(seed, 5));
    RETURN seed;
  END Rand;

PROCEDURE Run (ports : AtomCastPortTbl.T) =
  VAR
    aPort, bPort, sPort : CastPort.T;
    found  : BOOLEAN;
    a, b   : CARDINAL;
    expect : CARDINAL;
    got    : CARDINAL;
    result : CastObject.T;
    errors : CARDINAL := 0;
  BEGIN
    found := ports.get(AAtom, aPort); <*ASSERT found*>
    found := ports.get(BAtom, bPort); <*ASSERT found*>
    found := ports.get(SAtom, sPort); <*ASSERT found*>

    FOR i := 0 TO NumTests - 1 DO
      a := Word.And(Rand(), Mask);
      b := Word.And(Rand(), Mask);
      expect := Word.And(a + b, SumMask);

      (* Send operands to the DUT *)
      CastPort.Send(aPort, CastM3.FromCardinal(a));
      CastPort.Send(bPort, CastM3.FromCardinal(b));

      (* Receive result *)
      result := CastPort.Recv(sPort);
      got := CastM3.ToCardinal(NARROW(result, CastOrdinal.T));

      IF got # expect THEN
        IO.Put("FAIL test " & Fmt.Int(i)
               & ": " & Fmt.Int(a) & " + " & Fmt.Int(b)
               & " = " & Fmt.Int(got)
               & ", expected " & Fmt.Int(expect) & "\n");
        INC(errors);
      END;
    END;

    IF errors = 0 THEN
      IO.Put("PASS: all " & Fmt.Int(NumTests) & " tests passed\n");
    ELSE
      IO.Put("FAIL: " & Fmt.Int(errors) & " / "
             & Fmt.Int(NumTests) & " tests failed\n");
    END;
  END Run;

BEGIN
END AdderTbM3.
