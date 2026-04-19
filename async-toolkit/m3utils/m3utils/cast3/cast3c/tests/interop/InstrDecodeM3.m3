(* InstrDecodeM3.m3 — M3 implementation of instruction decode.

   Demonstrates how record and enum types cross the FFI boundary:

   Input:  CastObject.T (actually a CastBits or CastNumeric)
           representing a 32-bit instruction word.

   Output: CastRecord.T with fields:
     op    : CastEnum.T    — opcode enum value
     rs    : CastNumeric.T — 5-bit register number
     rt    : CastNumeric.T — 5-bit register number
     rd    : CastNumeric.T — 5-bit register number
     funct : CastNumeric.T — 6-bit function code

   Field extraction uses Word.Extract (M3's bit-field operation).
   Enum creation uses CastEnum.FromOrd with the Atom.T enum name.

   The record is built field-by-field using CastRecord.T methods. *)

MODULE InstrDecodeM3;
IMPORT CastObject, CastOrdinal, CastM3;
IMPORT CastRecord, CastEnum;
IMPORT Atom, Word;

(* MIPS R-type field positions:
     [31:26] opcode  [25:21] rs  [20:16] rt
     [15:11] rd      [10:6] shamt  [5:0] funct *)

(* Opcode enum names — must match the CHP-3 enum declaration order *)
VAR
  OpNames := ARRAY [0..6] OF Atom.T {
    Atom.FromText("ADD"),
    Atom.FromText("SUB"),
    Atom.FromText("AND"),
    Atom.FromText("OR"),
    Atom.FromText("XOR"),
    Atom.FromText("SLT"),
    Atom.FromText("NOP")
  };

(* Field name atoms *)
VAR
  OpAtom    := Atom.FromText("op");
  RsAtom    := Atom.FromText("rs");
  RtAtom    := Atom.FromText("rt");
  RdAtom    := Atom.FromText("rd");
  FunctAtom := Atom.FromText("funct");

PROCEDURE Decode (word : CastObject.T) : CastObject.T =
  VAR
    w      : CARDINAL;
    opcode : CARDINAL;
    rs     : CARDINAL;
    rt     : CARDINAL;
    rd     : CARDINAL;
    funct  : CARDINAL;
    result : CastRecord.T;
  BEGIN
    (* Extract the raw word value *)
    w := CastM3.ToCardinal(NARROW(word, CastOrdinal.T));

    (* Extract fields using M3 Word.Extract *)
    opcode := Word.Extract(w, 26, 6);
    rs     := Word.Extract(w, 21, 5);
    rt     := Word.Extract(w, 16, 5);
    rd     := Word.Extract(w, 11, 5);
    funct  := Word.Extract(w,  0, 6);

    (* Map opcode to enum index (simplified: funct field for R-type) *)
    VAR opIdx : CARDINAL; BEGIN
      CASE funct OF
      | 16_20 => opIdx := 0;  (* ADD *)
      | 16_22 => opIdx := 1;  (* SUB *)
      | 16_24 => opIdx := 2;  (* AND *)
      | 16_25 => opIdx := 3;  (* OR  *)
      | 16_26 => opIdx := 4;  (* XOR *)
      | 16_2A => opIdx := 5;  (* SLT *)
      ELSE       opIdx := 6;  (* NOP *)
      END;

      (* Build the result record.
         In a full implementation, CastRecord would be created
         with a field list from the type descriptor.  Here we
         demonstrate the field-by-field construction pattern. *)
      result := NEW(CastRecord.T);
      result.setField(OpAtom,    CastEnum.FromOrd(opIdx, OpNames));
      result.setField(RsAtom,    CastM3.FromCardinal(rs));
      result.setField(RtAtom,    CastM3.FromCardinal(rt));
      result.setField(RdAtom,    CastM3.FromCardinal(rd));
      result.setField(FunctAtom, CastM3.FromCardinal(funct));
    END;

    RETURN result;
  END Decode;

BEGIN
END InstrDecodeM3.
