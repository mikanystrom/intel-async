# svfe Gaps Found During CAST-3 Synthesis Pipeline

**Reporter:** Agent B (elaboration/synthesis)
**Date:** 2026-04-08
**svfe binary:** `/Users/mika/cm3/install/pkg/svparse/ARM64_DARWIN/svfe`

---

## 1. Compiler directives crash the parser

**Symptom:** `svfe --scm` crashes with `ASSERT failed: FALSE` at
`svParse.m3:2352` when the input contains any compiler directive.

**Reproduction:**

```
$ cat > /tmp/test.sv << 'EOF'
`default_nettype none
module Foo (input logic clk);
endmodule
EOF
$ svfe --scm /tmp/test.sv
***
*** runtime error:
***    <*ASSERT*> failed: FALSE
***    file "svParse.m3", line 2352
***
```

**Root cause:** The lexer produces a token for the backtick-prefixed
directive, but the parser has no production to consume it.  The
`ASSERT(FALSE)` is a catch-all in the parser's error path.

**Affected directives:** At minimum `` `default_nettype ``.  Likely
all compiler directives (`` `timescale ``, `` `define ``,
`` `ifdef ``/`` `endif ``, `` `include ``).  Not tested exhaustively.

**Workaround:** Omit compiler directives from generated
SystemVerilog.  `` `default_nettype none `` is a lint aid that
prevents implicit net declarations; it is not required for
synthesis correctness.  The generated SV from `synth-rtl.scm` no
longer emits this directive.

**Impact:** Low for the synthesis pipeline (we control the
generated SV).  Medium if svfe is used on hand-written or
third-party SV files, which routinely use directives.

**Recommendation:** Add a lexer-level skip for compiler directives
(consume through end of line), or add a parser production that
accepts and discards them.  The IEEE 1800-2017 standard treats
compiler directives as preprocessor constructs (§22), separate
from the grammar proper, so skipping them at the lexer level is
the standard approach.

---

## 2. SystemVerilog features confirmed working

The following IEEE 1800-2017 constructs parse correctly with
`svfe --scm --no-lines`:

| Construct | Example | Status |
|-----------|---------|--------|
| `input logic` / `output logic` | Port declarations | OK |
| `logic [N:0]` | Variable declarations | OK |
| `typedef enum logic { ... }` | State enum | OK |
| User-defined type in declarations | `state_t state_r` | OK |
| `always_comb begin ... end` | Combinational block | OK |
| `always_ff @(posedge clk or negedge rst_n)` | Sequential block | OK |
| `case` / `default` | State machine | OK |
| `if` / `else` | Conditional | OK |
| Blocking assign (`=`) | Combinational | OK |
| Non-blocking assign (`<=`) | Sequential | OK |
| `'0` literal | Fill-zero | OK (emitted as `:0`) |
| `1'b0`, `1'b1` | Bit literals | OK |
| Named enum values in case arms | `S0:`, `S1:` | OK (emitted as `(id S0)`) |

The elastic-channel synthesis subset (module, always_ff,
always_comb, typedef enum, logic, if/case) is solid.
