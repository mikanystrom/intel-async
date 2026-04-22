(* Copyright (c) 2026 Mika Nyström.  All rights reserved. *)
(* SPDX-License-Identifier: Apache-2.0 *)

(* MipsMemory — word-addressable memory for the MIPS interpreter.

   All arguments and return values cross the Cast* ABI boundary
   as CastObject.T.  The implementation unwraps via CastM3 and
   wraps results back.

   Memory is backed by a flat array of 32-bit words, addressable
   in both word-aligned (Read/Write) and byte (ReadByte/WriteByte)
   modes.  Byte ordering is big-endian (MIPS convention). *)

INTERFACE MipsMemory;
IMPORT CastObject;

PROCEDURE Init      (size : CastObject.T);
  (* Allocate size BYTES of memory, zero-filled.
     size must be a positive multiple of 4. *)

PROCEDURE Read      (addr : CastObject.T) : CastObject.T;
  (* Word-aligned 32-bit read.  addr is a byte address,
     must be a multiple of 4.  Returns the word as CastInt. *)

PROCEDURE Write     (addr : CastObject.T; val : CastObject.T);
  (* Word-aligned 32-bit write.  addr is a byte address. *)

PROCEDURE ReadByte  (addr : CastObject.T) : CastObject.T;
  (* Single-byte read.  Returns 0..255 as CastInt. *)

PROCEDURE WriteByte (addr : CastObject.T; val : CastObject.T);
  (* Single-byte write.  val must be 0..255. *)

PROCEDURE LoadHex   (filename : CastObject.T);
  (* Load an Intel HEX–style file (one 32-bit hex word per line,
     comments start with //).  Words are loaded starting at
     address 0, incrementing by 4 per word. *)

PROCEDURE Size      () : CastObject.T;
  (* Return the memory size in bytes as CastInt. *)

END MipsMemory.
