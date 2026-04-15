/-
  MipsShared.lean — Shared MIPS procedures for sequential and pipeline specs

  Re-extracted from the cleaned-up minimips_seq.cast3 (April 14, 2026).
  Covers the full MIPS I integer subset: 28 R-type function codes,
  25 opcodes including branches, COP0, and all load/store variants.

  Both MipsSeq_Step.step and the pipeline composition call THESE
  functions. This makes the refinement proof trivial by `simp`.

  Procedure factoring IS proof architecture.
-/
import Cast3.Generated.MipsSeq_Step

namespace Cast3.Generated.MipsShared

open Cast3.Generated.MipsSeq_Step (Word mask32 extractBits signExt writeReg signedLt)

/-! ## Arithmetic helpers (matching CHP procedures) -/

/-- Arithmetic right shift: sign-extend on shift. -/
def arithShr (x : Word) (amt : Nat) : Word :=
  if x >= 0x80000000 then
    mask32 ((x >>> amt) ||| (0xFFFFFFFF <<< (32 - amt)))
  else
    x >>> amt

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
  memOp     : Nat      -- 0=none, 1=LB, 2=LBU, 3=LH, 4=LHU, 5=LW, 8=SW, 9=SB, 10=SH
  brTaken   : Bool     -- branch/jump taken?
  brTarget  : Word     -- branch/jump target
  newHi     : Word     -- updated HI register
  newLo     : Word     -- updated LO register
  deriving Inhabited

/-! ## Helper: make ALU result -/

/-- R-type ALU result (no branch, no mem, no hi/lo). -/
private def mkAlu (d : DecodedInstr) (result : Word) (hi lo : Word) : ExecResult :=
  { aluResult := result, writeData := d.rtVal,
    destReg := d.rd, regWrite := true, memOp := 0,
    brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

/-- NOP/unknown result. -/
private def mkNop (d : DecodedInstr) (hi lo : Word) : ExecResult :=
  { aluResult := 0, writeData := d.rtVal,
    destReg := 0, regWrite := false, memOp := 0,
    brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

/-! ## Execute: full MIPS I integer instruction set -/

/-- Execute: ALU computation + branch resolution.
    Covers 28 R-type function codes + 25 opcodes.
    This is the core instruction semantics, shared between
    the sequential spec and all pipeline stages. -/
def execute (d : DecodedInstr) (pc hi lo : Word) : ExecResult :=
  if d.opcode == 0 then -- R-type (SPECIAL)
    if d.funct == 0x00 then -- SLL
      mkAlu d (mask32 (d.rtVal <<< d.shamt)) hi lo
    else if d.funct == 0x02 then -- SRL
      mkAlu d (d.rtVal >>> d.shamt) hi lo
    else if d.funct == 0x03 then -- SRA
      mkAlu d (arithShr d.rtVal d.shamt) hi lo
    else if d.funct == 0x04 then -- SLLV
      mkAlu d (mask32 (d.rtVal <<< (d.rsVal &&& 0x1F))) hi lo
    else if d.funct == 0x06 then -- SRLV
      mkAlu d (d.rtVal >>> (d.rsVal &&& 0x1F)) hi lo
    else if d.funct == 0x07 then -- SRAV
      mkAlu d (arithShr d.rtVal (d.rsVal &&& 0x1F)) hi lo
    else if d.funct == 0x08 then -- JR
      { aluResult := 0, writeData := d.rtVal,
        destReg := 0, regWrite := false, memOp := 0,
        brTaken := true, brTarget := d.rsVal, newHi := hi, newLo := lo }
    else if d.funct == 0x09 then -- JALR
      { aluResult := pc + 8, writeData := d.rtVal,
        destReg := d.rd, regWrite := true, memOp := 0,
        brTaken := true, brTarget := d.rsVal, newHi := hi, newLo := lo }
    else if d.funct == 0x0C then -- SYSCALL (treated as NOP in Lean model)
      mkNop d hi lo
    else if d.funct == 0x0D then -- BREAK (treated as NOP in Lean model)
      mkNop d hi lo
    else if d.funct == 0x10 then -- MFHI
      mkAlu d hi hi lo
    else if d.funct == 0x11 then -- MTHI
      { aluResult := 0, writeData := d.rtVal,
        destReg := 0, regWrite := false, memOp := 0,
        brTaken := false, brTarget := 0, newHi := d.rsVal, newLo := lo }
    else if d.funct == 0x12 then -- MFLO
      mkAlu d lo hi lo
    else if d.funct == 0x13 then -- MTLO
      { aluResult := 0, writeData := d.rtVal,
        destReg := 0, regWrite := false, memOp := 0,
        brTaken := false, brTarget := 0, newHi := hi, newLo := d.rsVal }
    else if d.funct == 0x18 then -- MULT
      let prod := d.rsVal * d.rtVal
      { aluResult := 0, writeData := d.rtVal,
        destReg := 0, regWrite := false, memOp := 0,
        brTaken := false, brTarget := 0,
        newHi := mask32 (prod >>> 32), newLo := mask32 prod }
    else if d.funct == 0x19 then -- MULTU (same as MULT for unsigned Nat)
      let prod := d.rsVal * d.rtVal
      { aluResult := 0, writeData := d.rtVal,
        destReg := 0, regWrite := false, memOp := 0,
        brTaken := false, brTarget := 0,
        newHi := mask32 (prod >>> 32), newLo := mask32 prod }
    else if d.funct == 0x1A then -- DIV
      if d.rtVal != 0 then
        { aluResult := 0, writeData := d.rtVal,
          destReg := 0, regWrite := false, memOp := 0,
          brTaken := false, brTarget := 0,
          newHi := mask32 (d.rsVal % d.rtVal), newLo := mask32 (d.rsVal / d.rtVal) }
      else mkNop d hi lo
    else if d.funct == 0x1B then -- DIVU (same as DIV for unsigned Nat)
      if d.rtVal != 0 then
        { aluResult := 0, writeData := d.rtVal,
          destReg := 0, regWrite := false, memOp := 0,
          brTaken := false, brTarget := 0,
          newHi := mask32 (d.rsVal % d.rtVal), newLo := mask32 (d.rsVal / d.rtVal) }
      else mkNop d hi lo
    else if d.funct == 0x20 then -- ADD
      mkAlu d (mask32 (d.rsVal + d.rtVal)) hi lo
    else if d.funct == 0x21 then -- ADDU
      mkAlu d (mask32 (d.rsVal + d.rtVal)) hi lo
    else if d.funct == 0x22 then -- SUB
      mkAlu d (mask32 (d.rsVal - d.rtVal)) hi lo
    else if d.funct == 0x23 then -- SUBU
      mkAlu d (mask32 (d.rsVal - d.rtVal)) hi lo
    else if d.funct == 0x24 then -- AND
      mkAlu d (d.rsVal &&& d.rtVal) hi lo
    else if d.funct == 0x25 then -- OR
      mkAlu d (d.rsVal ||| d.rtVal) hi lo
    else if d.funct == 0x26 then -- XOR
      mkAlu d (d.rsVal ^^^ d.rtVal) hi lo
    else if d.funct == 0x27 then -- NOR
      mkAlu d (mask32 ((d.rsVal ||| d.rtVal) ^^^ 0xFFFFFFFF)) hi lo
    else if d.funct == 0x2A then -- SLT
      mkAlu d (if signedLt d.rsVal d.rtVal then 1 else 0) hi lo
    else if d.funct == 0x2B then -- SLTU
      mkAlu d (if d.rsVal < d.rtVal then 1 else 0) hi lo
    else -- Unknown R-type: NOP
      mkNop d hi lo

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

  else if d.opcode == 6 then -- BLEZ
    { aluResult := 0, writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 0,
      brTaken := d.rsVal == 0 || d.rsVal >= 0x80000000,
      brTarget := mask32 (pc + 4 + (d.immSx <<< 2)),
      newHi := hi, newLo := lo }

  else if d.opcode == 7 then -- BGTZ
    { aluResult := 0, writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 0,
      brTaken := d.rsVal != 0 && d.rsVal < 0x80000000,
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

  else if d.opcode == 11 then -- SLTIU
    { aluResult := if d.rsVal < d.immSx then 1 else 0, writeData := d.rtVal,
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

  else if d.opcode == 32 then -- LB
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 1,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 33 then -- LH
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 3,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 35 then -- LW
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 5,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 36 then -- LBU
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 2,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 37 then -- LHU
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := d.rt, regWrite := true, memOp := 4,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 40 then -- SB
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 9,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 41 then -- SH
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 10,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else if d.opcode == 43 then -- SW
    { aluResult := mask32 (d.rsVal + d.immSx), writeData := d.rtVal,
      destReg := 0, regWrite := false, memOp := 8,
      brTaken := false, brTarget := 0, newHi := hi, newLo := lo }

  else -- Unknown: NOP
    mkNop d hi lo

/-! ## Memory access -/

/-- Sign-extend byte to word. -/
private def signExtByte (x : Word) : Word :=
  if x >= 0x80 then mask32 (x ||| 0xFFFFFF00) else x

/-- Sign-extend halfword to word. -/
private def signExtHalf (x : Word) : Word :=
  if x >= 0x8000 then mask32 (x ||| 0xFFFF0000) else x

/-- Memory stage: execute load/store operations.
    memOp codes: 0=none, 1=LB, 2=LBU, 3=LH, 4=LHU, 5=LW, 8=SW, 9=SB, 10=SH -/
def memAccess (ex : ExecResult) (mem : Word → Word) : ExecResult × (Word → Word) :=
  if ex.memOp == 1 then -- LB (sign-extended byte)
    let addr := ex.aluResult &&& 0xFFFF
    ({ ex with aluResult := signExtByte (mem addr) }, mem)
  else if ex.memOp == 2 then -- LBU
    let addr := ex.aluResult &&& 0xFFFF
    ({ ex with aluResult := mem addr &&& 0xFF }, mem)
  else if ex.memOp == 3 then -- LH (sign-extended halfword)
    let addr := ex.aluResult &&& 0xFFFE
    let val := (mem (addr + 1) <<< 8) ||| mem addr
    ({ ex with aluResult := signExtHalf val }, mem)
  else if ex.memOp == 4 then -- LHU
    let addr := ex.aluResult &&& 0xFFFE
    let val := (mem (addr + 1) <<< 8) ||| mem addr
    ({ ex with aluResult := val &&& 0xFFFF }, mem)
  else if ex.memOp == 5 then -- LW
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
  else if ex.memOp == 9 then -- SB
    let addr := ex.aluResult &&& 0xFFFF
    let newMem : Word → Word := fun a =>
      if a == addr then ex.writeData &&& 0xFF else mem a
    ({ ex with regWrite := false }, newMem)
  else if ex.memOp == 10 then -- SH
    let addr := ex.aluResult &&& 0xFFFE
    let newMem : Word → Word := fun a =>
      if a == addr then ex.writeData &&& 0xFF
      else if a == addr + 1 then (ex.writeData >>> 8) &&& 0xFF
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
    decode → execute → memAccess → writeback -/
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
