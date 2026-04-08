# svfe Notes for the CAST-3 Synthesis Pipeline

**Reporter:** Agent B (elaboration/synthesis)
**Date:** 2026-04-08
**svfe binary:** `/Users/mika/cm3/install/pkg/svparse/ARM64_DARWIN/svfe`

---

## 1. Compiler directives require svpp preprocessing

svfe is a *parser*, not a preprocessor.  Compiler directives
(`` `default_nettype ``, `` `define ``, `` `ifdef ``, `` `include ``,
etc.) must be handled by `svpp` (the SystemVerilog preprocessor)
before the output is fed to svfe.  The intended workflow is:

```
svpp file.sv | svfe --scm
```

If directives are passed directly to svfe, it crashes (ASSERT
failure at `svParse.m3:2352`) because the parser has no productions
for preprocessor constructs — by design, since `svpp` is supposed
to strip them first.

**Resolution for synth-rtl.scm:** The generated SystemVerilog no
longer emits `` `default_nettype none `` or any other directive.
Since we control the generated output and don't use macros or
conditional compilation, no preprocessing step is needed — the
generated `.sv` files can be fed directly to `svfe --scm`.

If we later need to parse hand-written SV that uses directives,
the correct pipeline is `svpp | svfe`, not modifying svfe.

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
