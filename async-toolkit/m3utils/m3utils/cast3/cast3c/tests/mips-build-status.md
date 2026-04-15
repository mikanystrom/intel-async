# MIPS M3 Build Status

**Date:** April 15, 2026
**Agent:** D

## Pipeline Results

| Step | Status | Details |
|------|--------|---------|
| Parse (cast3fe) | PASS | 434-line S-expression (with `-nat` → `nat` workaround) |
| Function inlining | PASS | 5 procedures (sign_ext, signed_lt, arith_shr, add_overflows, sub_overflows) |
| Record registration | PASS | 3 record types (rtype_fields 32b, itype_fields 32b, jtype_fields 32b) |
| Adapter conversion | PASS | All CHP-3 constructs converted to cspc format |
| Pack/unpack expansion | PASS | Expanded to bit operations (shift, mask, or) |
| compile! (9 passes) | PASS | All passes complete, integer ranges computed |
| do-m3! (codegen) | PASS | M3 files generated (1.9MB process module) |
| cm3 build | **PASS** | Links to 2.3MB simulation binary |
| Simulation run | BLOCKED | Needs instruction loader process (not yet written) |

## Fix: Parser Precedence in S-expression

The parser generates `(bit-and X (ne (int-lit 1) (int-lit 0)))` for
`X & 1 # 0`, interpreting `#` (not-equal) as higher precedence than
`&` (bitwise AND).  The correct interpretation is `(ne (bit-and X
(int-lit 1)) (int-lit 0))`.

5 instances fixed manually in `mips-seq.sexp`.  The adapter also
adds constant folding for literal comparisons (`(ne 1 0)` → `1`) to
handle any remaining cases.

## What's Missing for Running

The MIPS binary needs a **loader process** that:
1. Reads a `.hex` file into an instruction memory array
2. Receives address requests on `LoadAddr` channel
3. Sends instruction words on `LoadData` channel
4. Receives and prints results on `Result` channel
5. Detects the halt sentinel (`0xDEADBEEF`) to stop

Hex test files available: trivial, arith, branch, loop, jal, memory,
count10, sort, count10k, count100k.

## Generated Files

- `m3__MipsSeq.m3` (1.9MB) — process body with 50+ instruction handlers
- `m3__MipsSeq.i3` — interface with Build() and Frame type
- `m3__MipsSeq_procs.m3` — compiled M3 procedures (currently unused — procedures are inlined at call sites)
- `CspDebug.i3` — debug interface
- `UInt*.i3/.m3` — 21 integer width modules (1,2,5,6,7,9,16-22,26,27,29,31-35)
- `SimMain.m3` — standalone test harness (deadlocks without loader)
