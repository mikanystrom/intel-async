# Contradictions: minimips designs vs parser

Date: April 20, 2026.

## Expression parser bug

Same bug as documented in `cast3/tests/ch11-process/CONTRADICTIONS.md`.

17 of 29 non-REFERENCE files fail because the parser rejects
full expressions after `:=`, `!`, and in guards/comparisons.

Examples from MiniMIPS code:
- `running = true` in guard — fails at `=` (equality comparison)
- `pc := pc + 4` — fails at `+` (addition in assignment)
- `LoadAddr!pc` followed by computation — fails at operator
- `x{15:0}` bit-range — some fail at shift/bitwise operators
- `op in branch_ops` — fails at `in` (set membership)
- `unpack(instr).op` — fails at `.` (field on expression)

### Files that pass (10/29)

DataMem, Decode, Execute, Fetch, MemStage, MiniMIPS,
mips_types, refinement/MipsPipelineRefinesSeq, RegFile, Writeback

### Files blocked by expression bug (17/29)

ArithOps, Loader, MipsExecute, MipsTypes, SignExt,
levels/MipsBits, levels/MipsChunked, levels/MipsMath,
pipeline/DataMem, pipeline/Decode, pipeline/Execute,
pipeline/Fetch, pipeline/MemStage, pipeline/MiniMipsPipeline,
pipeline/RegFile, pipeline/Writeback

### Expected failures (2/29, correct)

levels/BitsToMath — `abstraction` keyword (removed feature)
levels/ChunkedToBits — `abstraction` keyword (removed feature)

MipsSeq has .expected-error for `unpack(...).field` syntax gap.
