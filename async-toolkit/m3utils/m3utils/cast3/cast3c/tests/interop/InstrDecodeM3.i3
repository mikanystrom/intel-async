(* InstrDecodeM3.i3 — M3 interface for instruction decode.

   Demonstrates record and enum types at the FFI boundary.
   The CHP-3 record (decoded_instr) arrives as CastRecord.T;
   the CHP-3 enum (opcode) arrives as CastEnum.T. *)

INTERFACE InstrDecodeM3;
IMPORT CastObject;

PROCEDURE Decode (word : CastObject.T) : CastObject.T;
  (* Decode a 32-bit instruction word (CastBits) into a
     decoded_instr record (CastRecord) with fields:
       op    : CastEnum.T    (opcode enum)
       rs    : CastOrdinal.T (nat[5])
       rt    : CastOrdinal.T (nat[5])
       rd    : CastOrdinal.T (nat[5])
       funct : CastOrdinal.T (bits[6]) *)

END InstrDecodeM3.
