(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

MODULE MipsMemory;
IMPORT CastObject, CastM3;
IMPORT Word, Rd, FileRd, Text, OSError, Process;
IMPORT Thread;

<*FATAL Thread.Alerted*>

CONST
  DefaultSize = 65536;      (* 64 KB default *)
  WordSize    = 4;

TYPE
  MemArray = REF ARRAY OF Word.T;

VAR
  mem      : MemArray := NIL;
  memBytes : INTEGER  := 0;

PROCEDURE EnsureInit () =
  BEGIN
    IF mem = NIL THEN DoInit(DefaultSize) END
  END EnsureInit;

PROCEDURE DoInit (nBytes : INTEGER) =
  VAR nWords := nBytes DIV WordSize;
  BEGIN
    mem := NEW(MemArray, nWords);
    FOR i := 0 TO nWords - 1 DO mem[i] := 0 END;
    memBytes := nBytes
  END DoInit;

PROCEDURE Init (size : CastObject.T) =
  VAR n := CastM3.ToInteger(size);
  BEGIN
    <*ASSERT n > 0 AND n MOD WordSize = 0*>
    DoInit(n)
  END Init;

PROCEDURE Read (addr : CastObject.T) : CastObject.T =
  VAR a := CastM3.ToInteger(addr);
      idx := a DIV WordSize;
  BEGIN
    EnsureInit();
    <*ASSERT a >= 0 AND a MOD WordSize = 0 AND idx < NUMBER(mem^)*>
    RETURN CastM3.FromInteger(mem[idx])
  END Read;

PROCEDURE Write (addr : CastObject.T; val : CastObject.T) =
  VAR a := CastM3.ToInteger(addr);
      v := CastM3.ToInteger(val);
      idx := a DIV WordSize;
  BEGIN
    EnsureInit();
    <*ASSERT a >= 0 AND a MOD WordSize = 0 AND idx < NUMBER(mem^)*>
    mem[idx] := Word.And(v, 16_FFFFFFFF)
  END Write;

PROCEDURE ReadByte (addr : CastObject.T) : CastObject.T =
  VAR a    := CastM3.ToInteger(addr);
      idx  := a DIV WordSize;
      off  := a MOD WordSize;    (* 0 = MSB, 3 = LSB (big-endian) *)
      word : Word.T;
      byte : Word.T;
  BEGIN
    EnsureInit();
    <*ASSERT a >= 0 AND idx < NUMBER(mem^)*>
    word := mem[idx];
    byte := Word.And(Word.RightShift(word, (3 - off) * 8), 16_FF);
    RETURN CastM3.FromInteger(byte)
  END ReadByte;

PROCEDURE WriteByte (addr : CastObject.T; val : CastObject.T) =
  VAR a    := CastM3.ToInteger(addr);
      v    := Word.And(CastM3.ToInteger(val), 16_FF);
      idx  := a DIV WordSize;
      off  := a MOD WordSize;
      shift := (3 - off) * 8;
      mask  : Word.T;
  BEGIN
    EnsureInit();
    <*ASSERT a >= 0 AND idx < NUMBER(mem^)*>
    mask := Word.Not(Word.LeftShift(16_FF, shift));
    mem[idx] := Word.Or(Word.And(mem[idx], mask),
                        Word.LeftShift(v, shift))
  END WriteByte;

PROCEDURE HexVal (c : CHAR) : INTEGER =
  BEGIN
    IF c >= '0' AND c <= '9' THEN RETURN ORD(c) - ORD('0') END;
    IF c >= 'a' AND c <= 'f' THEN RETURN ORD(c) - ORD('a') + 10 END;
    IF c >= 'A' AND c <= 'F' THEN RETURN ORD(c) - ORD('A') + 10 END;
    RETURN -1
  END HexVal;

PROCEDURE LoadHex (filename : CastObject.T) =
  VAR
    fname := CastM3.ToText(filename);
    rd    : Rd.T;
    line  : TEXT;
    idx   := 0;
    ch    : CHAR;
    acc   : Word.T;
    d     : INTEGER;
  BEGIN
    EnsureInit();
    TRY
      rd := FileRd.Open(fname)
    EXCEPT
    | OSError.E =>
        Process.Crash("MipsMemory.LoadHex: cannot open " & fname)
    END;
    TRY
      WHILE NOT Rd.EOF(rd) DO
        (* Read a line *)
        line := "";
        TRY
          LOOP
            ch := Rd.GetChar(rd);
            IF ch = '\n' OR ch = '\r' THEN EXIT END;
            line := line & Text.FromChar(ch)
          END
        EXCEPT Rd.EndOfFile => (* last line without newline *) END;
        (* Skip empty lines and comments *)
        IF Text.Length(line) > 0 AND
           NOT (Text.Length(line) >= 2 AND
                Text.GetChar(line, 0) = '/' AND
                Text.GetChar(line, 1) = '/') THEN
          (* Parse hex word *)
          acc := 0;
          FOR i := 0 TO Text.Length(line) - 1 DO
            ch := Text.GetChar(line, i);
            IF ch # ' ' AND ch # '\t' THEN
              d := HexVal(ch);
              IF d >= 0 THEN acc := Word.Or(Word.LeftShift(acc, 4), d) END
            END
          END;
          IF idx < NUMBER(mem^) THEN
            mem[idx] := acc;
            INC(idx)
          END
        END
      END;
      Rd.Close(rd)
    EXCEPT
    | Rd.Failure => (* ignore read errors after we started *)
    END
  END LoadHex;

PROCEDURE Size () : CastObject.T =
  BEGIN
    EnsureInit();
    RETURN CastM3.FromInteger(memBytes)
  END Size;

BEGIN
END MipsMemory.
