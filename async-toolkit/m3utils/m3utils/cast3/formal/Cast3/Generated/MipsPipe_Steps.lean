/-
  Pipeline stage step functions for the MiniMIPS.
  Each stage is a pure function composing into pipelineCycle.
  Imports helpers from MipsSeq_Step.
-/
import Cast3.Generated.MipsSeq_Step

namespace Cast3.Generated.MipsPipe

open Cast3.Generated.MipsSeq_Step (mask32 extractBits signExt writeReg signedLt Word)

structure FetchState where
  pc          : Word := 0
  inDelaySlot : Bool := false
  delayTarget : Word := 0
  deriving Inhabited

/-- Fetch: read imem(pc), apply delay-slot feedback. -/
def fetchStep
    (s : FetchState) (imem : Word → Word)
    (fbTaken : Bool) (fbTarget : Word) :
    FetchState × Word × Word :=
  let instr := imem (s.pc / 4)
  let pcOut := s.pc
  let newState :=
    if s.inDelaySlot then
      { s with pc := s.delayTarget, inDelaySlot := false }
    else if fbTaken then
      { s with pc := s.pc + 4, inDelaySlot := true, delayTarget := fbTarget }
    else
      { s with pc := s.pc + 4 }
  (newState, pcOut, instr)

/-- Decode: extract fields, read register file. -/
def decodeStep
    (pc instr : Word) (regFile : Fin 32 → Word) :
    Word × Word × Word × Word × Word :=
  let rs    := extractBits instr 25 21
  let rt    := extractBits instr 20 16
  let imm16 := extractBits instr 15 0
  let immSx := signExt imm16 16
  let rsVal := regFile ⟨rs % 32, by omega⟩
  let rtVal := regFile ⟨rt % 32, by omega⟩
  (pc, instr, rsVal, rtVal, immSx)

/-- Execute: ALU + branch resolution. -/
def executeStep
    (pc instr rsVal rtVal imm : Word) (hi lo : Word) :
    Word × Word × Fin 32 × Bool × Nat × Bool × Word × Word × Word :=
  let opcode := extractBits instr 31 26
  let rs     := extractBits instr 25 21
  let rt     := extractBits instr 20 16
  let rd     := extractBits instr 15 11
  let shamt  := extractBits instr 10 6
  let funct  := extractBits instr 5 0
  let jtgt   := extractBits instr 25 0
  let imm16  := extractBits instr 15 0

  -- Defaults
  let result    : Word   := 0
  let storeData : Word   := rtVal
  let dest      : Fin 32 := ⟨0, by omega⟩
  let regWrite  : Bool   := false
  let memop     : Nat    := 0
  let taken     : Bool   := false
  let target    : Word   := 0
  let newHi     : Word   := hi
  let newLo     : Word   := lo

  if opcode == 0 then -- R-type
    let d : Fin 32 := ⟨rd % 32, by omega⟩
    if funct == 0x00 then (mask32 (rtVal <<< shamt), storeData, d, true, 0, false, 0, hi, lo)
    else if funct == 0x08 then (0, storeData, ⟨0, by omega⟩, false, 0, true, rsVal, hi, lo)  -- JR
    else if funct == 0x09 then (pc + 8, storeData, d, true, 0, true, rsVal, hi, lo)  -- JALR
    else if funct == 0x20 then (mask32 (rsVal + rtVal), storeData, d, true, 0, false, 0, hi, lo)  -- ADD
    else if funct == 0x21 then (mask32 (rsVal + rtVal), storeData, d, true, 0, false, 0, hi, lo)  -- ADDU
    else if funct == 0x22 then (mask32 (rsVal - rtVal), storeData, d, true, 0, false, 0, hi, lo)  -- SUB
    else if funct == 0x24 then (rsVal &&& rtVal, storeData, d, true, 0, false, 0, hi, lo)  -- AND
    else if funct == 0x25 then (rsVal ||| rtVal, storeData, d, true, 0, false, 0, hi, lo)  -- OR
    else if funct == 0x26 then (rsVal ^^^ rtVal, storeData, d, true, 0, false, 0, hi, lo)  -- XOR
    else if funct == 0x2A then ((if signedLt rsVal rtVal then 1 else 0), storeData, d, true, 0, false, 0, hi, lo)  -- SLT
    else if funct == 0x2B then ((if rsVal < rtVal then 1 else 0), storeData, d, true, 0, false, 0, hi, lo)  -- SLTU
    else (result, storeData, dest, regWrite, memop, taken, target, newHi, newLo)

  else if opcode == 2 then -- J
    (0, storeData, dest, false, 0, true, ((pc + 4) &&& 0xF0000000) ||| (jtgt <<< 2), hi, lo)

  else if opcode == 3 then -- JAL
    (pc + 8, storeData, ⟨31 % 32, by omega⟩, true, 0, true,
     ((pc + 4) &&& 0xF0000000) ||| (jtgt <<< 2), hi, lo)

  else if opcode == 4 then -- BEQ
    let brOff := mask32 (pc + 4 + (imm <<< 2))
    (0, storeData, dest, false, 0, rsVal == rtVal, brOff, hi, lo)

  else if opcode == 5 then -- BNE
    let brOff := mask32 (pc + 4 + (imm <<< 2))
    (0, storeData, dest, false, 0, rsVal != rtVal, brOff, hi, lo)

  else if opcode == 8 || opcode == 9 then -- ADDI/ADDIU
    let t : Fin 32 := ⟨rt % 32, by omega⟩
    (mask32 (rsVal + imm), storeData, t, true, 0, false, 0, hi, lo)

  else if opcode == 10 then -- SLTI
    let t : Fin 32 := ⟨rt % 32, by omega⟩
    ((if signedLt rsVal imm then 1 else 0), storeData, t, true, 0, false, 0, hi, lo)

  else if opcode == 12 then -- ANDI
    let t : Fin 32 := ⟨rt % 32, by omega⟩
    (rsVal &&& imm16, storeData, t, true, 0, false, 0, hi, lo)

  else if opcode == 13 then -- ORI
    let t : Fin 32 := ⟨rt % 32, by omega⟩
    (rsVal ||| imm16, storeData, t, true, 0, false, 0, hi, lo)

  else if opcode == 15 then -- LUI
    let t : Fin 32 := ⟨rt % 32, by omega⟩
    (mask32 (imm16 <<< 16), storeData, t, true, 0, false, 0, hi, lo)

  else if opcode == 35 then -- LW
    let t : Fin 32 := ⟨rt % 32, by omega⟩
    let addr := mask32 (rsVal + imm)
    (addr, storeData, t, true, 5, false, 0, hi, lo)  -- memop=5 for LW

  else if opcode == 43 then -- SW
    let addr := mask32 (rsVal + imm)
    (addr, rtVal, dest, false, 8, false, 0, hi, lo)  -- memop=8 for SW

  else -- Unknown: NOP
    (result, storeData, dest, regWrite, memop, taken, target, newHi, newLo)

/-- MemStage: memory load/store via data memory. -/
def memStageStep
    (result storeData : Word) (dest : Fin 32) (regWrite : Bool)
    (memop : Nat) (taken : Bool) (target : Word)
    (dmem : Word → Word) :
    Word × Fin 32 × Bool × Bool × Word × (Word → Word) :=
  if memop == 0 then -- NOP
    (result, dest, regWrite, taken, target, dmem)
  else if memop == 5 then -- LW
    let addr := result &&& 0xFFFC
    let val := mask32 ((dmem (addr + 3) <<< 24) ||| (dmem (addr + 2) <<< 16)
                       ||| (dmem (addr + 1) <<< 8) ||| dmem addr)
    (val, dest, regWrite, taken, target, dmem)
  else if memop == 8 then -- SW
    let addr := result &&& 0xFFFC
    let newMem : Word → Word := fun a =>
      if a == addr then storeData &&& 0xFF
      else if a == addr + 1 then (storeData >>> 8) &&& 0xFF
      else if a == addr + 2 then (storeData >>> 16) &&& 0xFF
      else if a == addr + 3 then (storeData >>> 24) &&& 0xFF
      else dmem a
    (0, dest, false, taken, target, newMem)
  else -- Other memops: pass through
    (result, dest, regWrite, taken, target, dmem)

/-- Writeback: forward results to register file and branch feedback. -/
def writebackStep
    (result : Word) (dest : Fin 32) (rw taken : Bool) (target : Word) :
    Bool × Fin 32 × Word × Bool × Word :=
  (rw, dest, result, taken, target)

/-- RegFile: serve read requests, apply write. -/
def regFileStep
    (reg : Fin 32 → Word) (rsIdx rtIdx : Fin 32)
    (wen : Bool) (wreg : Fin 32) (wval : Word) :
    (Fin 32 → Word) × Word × Word :=
  let newReg := if wen && wreg != ⟨0, by omega⟩
                then fun i => if i == wreg then wval else reg i
                else reg
  (newReg, reg rsIdx, reg rtIdx)

/-- DataMem: serve load/store requests. -/
def dataMemStep
    (mem : Word → Word) (op : Nat) (addr wdata : Word) :
    (Word → Word) × Word :=
  if op == 0 then (mem, 0)
  else if op == 5 then -- LW
    let wa := addr &&& 0xFFFC
    let val := mask32 ((mem (wa + 3) <<< 24) ||| (mem (wa + 2) <<< 16)
                       ||| (mem (wa + 1) <<< 8) ||| mem wa)
    (mem, val)
  else if op == 8 then -- SW
    let wa := addr &&& 0xFFFC
    let newMem : Word → Word := fun a =>
      if a == wa then wdata &&& 0xFF
      else if a == wa + 1 then (wdata >>> 8) &&& 0xFF
      else if a == wa + 2 then (wdata >>> 16) &&& 0xFF
      else if a == wa + 3 then (wdata >>> 24) &&& 0xFF
      else mem a
    (newMem, 0)
  else (mem, 0)

/-- Compose one pipeline cycle. -/
def pipelineCycle
    (fetch : FetchState) (regFile : Fin 32 → Word)
    (dmem : Word → Word) (hi lo : Word)
    (imem : Word → Word) :
    FetchState × (Fin 32 → Word) × (Word → Word) × Word × Word :=
  -- This is a simplified single-cycle composition.
  -- A real pipeline would have in-flight instructions across stages.
  -- For the proof, we model the "flushed" steady-state behavior.
  let (newFetch, pcOut, instr) := fetchStep fetch imem false 0
  let (_, _, rsVal, rtVal, immSx) := decodeStep pcOut instr regFile
  let (exResult, storeData, dest, regWrite, memop, taken, target, newHi, newLo) :=
    executeStep pcOut instr rsVal rtVal immSx hi lo
  let (mwResult, mwDest, mwRw, mwTaken, mwTarget, newDmem) :=
    memStageStep exResult storeData dest regWrite memop taken target dmem
  let (wen, wreg, wval, fbTaken, fbTarget) :=
    writebackStep mwResult mwDest mwRw mwTaken mwTarget
  let (newRegFile, _, _) :=
    regFileStep regFile ⟨0, by omega⟩ ⟨0, by omega⟩ wen wreg wval
  -- Apply branch feedback to fetch (next cycle)
  let (finalFetch, _, _) := fetchStep newFetch imem fbTaken fbTarget
  (finalFetch, newRegFile, newDmem, newHi, newLo)

/-- Pipeline cycle with NOP (for flushing). -/
def pipelineCycleNop
    (fetch : FetchState) (regFile : Fin 32 → Word)
    (dmem : Word → Word) (hi lo : Word) :
    FetchState × (Fin 32 → Word) × (Word → Word) × Word × Word :=
  -- NOP = instruction 0x00000000 = SLL $0, $0, 0
  let nopImem : Word → Word := fun _ => 0
  pipelineCycle fetch regFile dmem hi lo nopImem

end Cast3.Generated.MipsPipe
