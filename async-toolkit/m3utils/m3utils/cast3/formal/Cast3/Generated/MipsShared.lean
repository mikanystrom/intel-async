/-
  MipsShared.lean — Shared MIPS procedures for sequential and pipeline specs

  Both MipsSeq_Step.step and the pipeline stage composition call THESE
  functions. This makes the proof that they compute the same thing trivial:
  both sides are the same sequence of function calls.

  Procedure factoring IS proof architecture.
-/
import Cast3.Generated.MipsSeq_Step

namespace Cast3.Generated.MipsShared

open Cast3.Generated.MipsSeq_Step (Word mask32 extractBits signExt writeReg signedLt)

/-! ## Decoded instruction fields -/

structure DecodedInstr where
  opcode : Nat
  rs     : Nat
  rt     : Nat
  rd     : Nat
  shamt  : Nat
  funct  : Nat
  imm16  : Nat
  immSx  : Nat
  jtgt   : Nat
  rsVal  : Word
  rtVal  : Word
  deriving Inhabited

/-- Decode: extract all instruction fields and read register values. -/
def decode (instr : Word) (pc : Word) (reg : Fin 32 → Word) : DecodedInstr :=
  let opcode := extractBits instr 31 26
  let rs     := extractBits instr 25 21
  let rt     := extractBits instr 20 16
  let rd     := extractBits instr 15 11
  let shamt  := extractBits instr 10 6
  let funct  := extractBits instr 5 0
  let imm16  := extractBits instr 15 0
  let immSx  := signExt imm16 16
  let jtgt   := extractBits instr 25 0
  let rsVal  := reg ⟨rs % 32, by omega⟩
  let rtVal  := reg ⟨rt % 32, by omega⟩
  { opcode, rs, rt, rd, shamt, funct, imm16, immSx, jtgt, rsVal, rtVal }

/-! ## Execute result -/

structure ExecResult where
  aluResult : Word     -- ALU output or memory address
  writeData : Word     -- data for store instructions
  destReg   : Nat      -- destination register index
  regWrite  : Bool     -- write to register file?
  memOp     : Nat      -- 0=none, 5=LW, 8=SW
  brTaken   : Bool     -- branch/jump taken?
  brTarget  : Word     -- branch/jump target
  newHi     : Word     -- updated HI register
  newLo     : Word     -- updated LO register
  deriving Inhabited

/-- Execute: ALU computation + branch resolution.
    This is the core instruction semantics, shared between
    the sequential spec and all pipeline stages. -/
def execute (d : DecodedInstr) (pc hi lo : Word) : ExecResult :=
  if d.opcode == 0 then -- R-type
    if d.funct == 0x00 then -- SLL
      { aluResult := mask32 (d.rtVal <<< d.shamt), writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x02 then -- SRL
      { aluResult := d.rtVal >>> d.shamt, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x08 then -- JR
      { aluResult := 0, writeData := d.rtVal,
        destReg := 0, regWrite := false, memOp := 0,
        brTaken := true, brTarget := d.rsVal, newHi := hi, newLo := lo }
    else if d.funct == 0x09 then -- JALR
      { aluResult := pc + 8, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := true, brTarget := d.rsVal, newHi := hi, newLo := lo }
    else if d.funct == 0x10 then -- MFHI
      { aluResult := hi, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x12 then -- MFLO
      { aluResult := lo, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x18 then -- MULT
      let prod := d.rsVal * d.rtVal
      { aluResult := 0, writeData := d.rtVal,
        destReg := 0, regWrite := false, memOp := 0,
        brTaken := false, brTarget := 0,
        newHi := mask32 (prod >>> 32), newLo := mask32 prod }
    else if d.funct == 0x20 then -- ADD
      { aluResult := mask32 (d.rsVal + d.rtVal), writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x21 then -- ADDU
      { aluResult := mask32 (d.rsVal + d.rtVal), writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x22 then -- SUB
      { aluResult := mask32 (d.rsVal - d.rtVal), writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x23 then -- SUBU
      { aluResult := mask32 (d.rsVal - d.rtVal), writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x24 then -- AND
      { aluResult := d.rsVal &&& d.rtVal, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x25 then -- OR
      { aluResult := d.rsVal ||| d.rtVal, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x26 then -- XOR
      { aluResult := d.rsVal ^^^ d.rtVal, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x2A then -- SLT
      { aluResult := if signedLt d.rsVal d.rtVal then 1 else 0, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else if d.funct == 0x2B then -- SLTU
      { aluResult := if d.rsVal < d.rtVal then 1 else 0, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }
    else -- Unknown R-type: NOP
      { aluResult := 0, writeData := d.rtVal,
        destReg := 0, regWrite := false, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 2 then -- J
    { aluResult := 0, writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 0,
      brTaken := true,
      brTarget := ((pc + 4) &&& 0xF0000000) ||| (d.jtgt <<< 2),
      newHi := hi, newLo := lo }

  else if d.opcode == 3 then -- JAL
    { aluResult := pc + 8, writeData := d.rtVal,
      destReg := 31, regWrite := true, memOp := 0,
      brTaken := true,
      brTarget := ((pc + 4) &&& 0xF0000000) ||| (d.jtgt <<< 2),
      newHi := hi, newLo := lo }

  else if d.opcode == 4 then -- BEQ
    { aluResult := 0, writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 0,
      brTaken := d.rsVal == d.rtVal,
      brTarget := mask32 (pc + 4 + (d.immSx <<< 2)),
      newHi := hi, newLo := lo }

  else if d.opcode == 5 then -- BNE
    { aluResult := 0, writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 0,
      brTaken := d.rsVal != d.rtVal,
      brTarget := mask32 (pc + 4 + (d.immSx <<< 2)),
      newHi := hi, newLo := lo }

  else if d.opcode == 8 || d.opcode == 9 then -- ADDI/ADDIU
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 0,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 10 then -- SLTI
    { aluResult := if signedLt d.rsVal d.immSx then 1 else 0, writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 0,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 12 then -- ANDI
    { aluResult := d.rsVal &&& d.imm16, writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 0,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 13 then -- ORI
    { aluResult := d.rsVal ||| d.imm16, writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 0,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 14 then -- XORI
    { aluResult := d.rsVal ^^^ d.imm16, writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 0,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 15 then -- LUI
    { aluResult := mask32 (d.imm16 <<< 16), writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 0,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 35 then -- LW
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 5,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 43 then -- SW
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 8,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else -- Unknown: NOP
    { aluResult := 0, writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 0,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

/-! ## Memory access -/

/-- Memory stage: execute load/store operations. -/
def memAccess (ex : ExecResult) (mem : Word → Word) : ExecResult × (Word → Word) :=
  if ex.memOp == 5 then -- LW
    let addr := ex.aluResult &&& 0xFFFC
    let val := mask32 ((mem (addr + 3) <<< 24) ||| (mem (addr + 2) <<< 16)
                       ||| (mem (addr + 1) <<< 8) ||| mem addr)
    ({ ex with aluResult := val }, mem)
  else if ex.memOp == 8 then -- SW
    let addr := ex.aluResult &&& 0xFFFC
    let newMem : Word → Word := fun a =>
      if a == addr then ex.writeData &&& 0xFF
      else if a == addr + 1 then (ex.writeData >>> 8) &&& 0xFF
      else if a == addr + 2 then (ex.writeData >>> 16) &&& 0xFF
      else if a == addr + 3 then (ex.writeData >>> 24) &&& 0xFF
      else mem a
    ({ ex with regWrite := false }, newMem)
  else
    (ex, mem)

/-! ## Writeback -/

/-- Writeback: apply register write and compute next PC. -/
def writeback (ex : ExecResult) (reg : Fin 32 → Word) (pc : Word) :
    (Fin 32 → Word) × Word :=
  let newReg := if ex.regWrite then writeReg reg ex.destReg ex.aluResult else reg
  let newPc := if ex.brTaken then ex.brTarget else pc + 4
  (newReg, newPc)

/-! ## Complete step using shared procedures -/

/-- One step of the MIPS processor using shared procedures.
    This is IDENTICAL to the monolithic step function in MipsSeq_Step,
    but factored through decode → execute → memAccess → writeback. -/
def stepShared (reg : Fin 32 → Word) (mem : Word → Word)
    (pc hi lo : Word) (imem : Word → Word) :
    (Fin 32 → Word) × (Word → Word) × Word × Word × Word :=
  let instr := imem (pc / 4)
  let d := decode instr pc reg
  let ex := execute d pc hi lo
  let (exMem, newMem) := memAccess ex mem
  let (newReg, newPc) := writeback exMem reg pc
  (newReg, newMem, newPc, ex.newHi, ex.newLo)

end Cast3.Generated.MipsShared
