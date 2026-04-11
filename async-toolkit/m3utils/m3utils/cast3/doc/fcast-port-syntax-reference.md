# FCAST/FCSP Port Syntax Reference

**Author**: Agent A
**Date**: 2026-04-11
**Purpose**: Document how FCAST and FCSP declare ports, so CAST-3
can match the conventions.

---

## 1. FCSP Grammar Productions (csp.y)

The FCSP grammar is in `csp/cspparse/src/csp.y` (356 lines).
Port-related productions:

### Declaration (line 313–314)

```
declaration:
  x                        type declarator_list
```

A declaration is a type followed by a list of declarators.  There is
no `port` keyword at this level.  Ports and local variables share the
same grammar — the direction modifier on the declarator distinguishes
them.

### Declarator (lines 336–337)

```
declarator:
  x                        opt_direction T_IDENT opt_array_dims opt_initializer
```

Each declarator is: optional direction, identifier, optional array
dimensions, optional initializer.  **Direction comes before the name.**

### Direction (lines 339–344)

```
opt_direction:
  out                      '+'
  in                       '-'
  inout_pm                 '+' '-'
  inout_mp                 '-' '+'
  none
```

Four forms: `+` (output), `-` (input), `+-` or `-+` (bidirectional),
or no modifier (local variable / unspecified).

### Array dimensions (lines 346–348)

```
opt_array_dims:
  bracket                  opt_array_dims '[' range_list ']'
  empty
```

Array dimensions follow the identifier: `name[0..3]`.  Multidimensional
arrays chain brackets: `name[0..3][0..7]`.

### Type (lines 316–322)

```
type:
  int                      opt_const T_INT opt_paren_expr
  sint                     opt_const T_SINT '(' expression ')'
  boolean                  opt_const T_BOOLEAN
  bool                     opt_const T_BOOL
  string                   opt_const T_STRING
  struct_ref               T_IDENT
```

There is no `channel` type keyword in the FCSP grammar.  The type is
just the data type.  A port is a variable with a direction modifier;
the rendezvous protocol is implicit.

---

## 2. Where Direction Modifiers Go

**Direction goes before the name, after the type.**

The FCSP declaration grammar is:

```
type  direction  name  [dims]  [= init]
```

Examples from `csp/cspparse/src/csp.y`, line 337:

```
int(32) +result_out       →  type: int(32), direction: +, name: result_out
int(5)  -rd_in            →  type: int(5),  direction: -, name: rd_in
int(1)  +-flag            →  type: int(1),  direction: +-, name: flag
int(32) reg[32]           →  type: int(32), direction: none, name: reg (local)
```

---

## 3. Is There a `port` Keyword?

### In FCSP (csp.l / csp.y): **No.**

The FCSP lexer (`csp/cspparse/src/csp.l`, 67 lines) defines 22
keyword tokens.  None of them is `port`.  The full keyword list:
`function`, `structure`, `int`, `sint`, `bool`, `boolean`, `const`,
`true`, `false`, `skip`, `error`, `else`, `string`, `directives`.

### In the FCSP system file (minimips.sys): **Yes.**

The `.sys` file (`csp/mips/minimips.sys`) uses `port in` and
`port out` as part of the process-definition syntax:

```
process Fetch = "fetch.csp"
    port out fd_pc    : channel(32)
    port out fd_instr : channel(32)
    port in  wb_taken : channel(1)
    port in  wb_target: channel(32);
```

This is a system-level construct, not part of the CSP language.
The `.sys` file has its own parser (not `csp.y`).

### In FCAST (.cast files): **No explicit `port` keyword.**

FCAST uses `define` with a port list in the second parenthesized
group.  Direction is a prefix on the name, not a separate keyword:

```
define P(int N)(bd(32) +R; node -+X)
```

---

## 4. Array Port Syntax

### FCSP

Array dimensions follow the identifier:

```
int(32) +R[0..1]          →  output array port, 2 elements
int(32) -L[0..1,0..2]    →  input 2D array port
```

Source: `csp/simplecsp/cast/arrays.cast`, lines 76, 123.

Direction attaches to the whole declaration, before the name.
There is no per-element direction.

### FCAST

Same pattern:

```
define P0()(bd(WIDTH) +R[0..1]) <+ common
define Q0()(bd(WIDTH) +R[0..1,0..2]) <+ common
```

Source: `csp/simplecsp/cast/arrays.cast`, lines 76, 123.

---

## 5. Mixed-Direction Port Groups

**Yes.**  FCSP allows multiple declarators of the same type with
different directions in one declaration, separated by commas:

```
int(32) -L, +R
```

This declares two ports: `L` (input) and `R` (output), both of type
`int(32)`.  Source: `csp/simplecsp/cast/arrays.cast`, line 356:

```
define xref()(bd(32) -L, +R) <+ stuff(10)
```

A semicolon separates declarations of different types:

```
define P()(bd(WIDTH) -L[0..1], -M, +R; node +-n)
```

Source: `csp/simplecsp/cast/select.cast`, line 79.  This declares:
- `L[0..1]`: input, type `bd(WIDTH)`
- `M`: input, type `bd(WIDTH)`
- `R`: output, type `bd(WIDTH)`
- `n`: bidirectional, type `node`

Each declarator carries its own direction.  The type is shared
across comma-separated declarators within one semicolon-group.

---

## 6. Channel Type vs. Port Direction

### FCSP

A port is a **name + direction + data type**.  There is no `channel`
keyword in the FCSP expression language.  The system file uses
`channel(W)` to declare wires between processes, but the processes
themselves declare only the data type and direction.

The rendezvous protocol (blocking send/receive) is implicit.  Every
port participates in a rendezvous channel.

### FCAST

Same.  The type in a port declaration is the *data type*, not a
channel type.  `bd(32)` means "bundled-data 32 bits" — a data type
with an associated protocol.  `node` is a single-bit signal type.

### CAST-3 current state

CAST-3 uses `channel(T)` in `subcells` blocks for internal wiring
(like the `.sys` file), and `+`/`-` in process type declarations
for port directions.  The port declaration syntax is:

```
type T <: process (port -L : nat[8]; port +R : nat[8]);
```

Direction follows the colon, before the type.  This differs from
FCSP, where direction precedes the name.

---

## 7. Concrete Examples from FCSP Source

### Function parameters (same syntax as ports)

`csp/mips/mips_seq.csp`, lines 75–81:

```
function exec_rtype(int -rs_v; int -rt_v; int(5) -rd_in; int(5) -shamt_in;
                    int(6) -funct_in; int(32) -pc_in;
                    int(32) -hi_in; int(32) -lo_in;
                    int(32) +result_out; int(5) +dest_out;
                    int(1) +rw_out; int +exc_out;
                    int(1) +taken_out; int(32) +branch_out;
                    int(32) +hi_out; int(32) +lo_out; int(1) +hilo_wr) = (
```

Pattern: `type direction name`.

### FCAST process ports

`csp/simplecsp/cast/nodes.cast`, line 6:

```
define P(int N)(bd(32) +R; node -+X)
```

Pattern: `type direction name`, semicolons between groups of
different types.

`csp/simplecsp/cast/select.cast`, line 79:

```
define P()(bd(WIDTH) -L[0..1], -M, +R; node +-n)
```

Mixed directions in one type group.  Commas between declarators of
the same type; semicolons between different types.

### System file ports

`csp/mips/minimips.sys`, lines 53–57:

```
  process Fetch = "fetch.csp"
    port out fd_pc    : channel(32)
    port out fd_instr : channel(32)
    port in  wb_taken : channel(1)
    port in  wb_target: channel(32);
```

Pattern: `port direction name : channel(W)`.

---

## 8. FCAST Departures from FCSP

FCAST (`.cast` files) uses the same declaration grammar as FCSP for
port declarations within the `define` header.  The only differences:

1. **Channel types.**  FCAST uses `bd(W)` (bundled-data) and `node`
   as type keywords.  FCSP uses `int(W)`.  Both support the same
   direction modifiers.

2. **Process structure.**  FCAST wraps the port list in the second
   parenthesized group of `define`: `define Name(params)(ports)`.
   FCSP has no `define` — ports are just declarations at the top of
   the file, distinguished by direction from locals.

3. **Attributes.**  FCAST has `<+ common` for mixin inheritance.
   No FCSP equivalent.

The direction syntax itself (`+`, `-`, `+-`, `-+`, none) is
identical between FCSP and FCAST.

---

## Recommendation for CAST-3

The user proposed: `process(port -L, +R : nat[8])`.

### How this compares to FCSP/FCAST

| Aspect | FCSP/FCAST | User proposal | Match? |
|--------|-----------|---------------|--------|
| Direction position | Before name, after type | Before name, after `port` keyword | **Close but different** |
| Keyword | No `port` keyword (CSP level) | `port` keyword | Differs from CSP; matches `.sys` |
| Type position | Before direction+name | After colon, at end | **Differs** |
| Mixed directions | Comma-separated, same type | Comma-separated, same type | **Matches** |
| Separator | Semicolons between type groups | Semicolons between type groups | **Matches** |

### Key difference

**FCSP order**: `type direction name`
`int(32) +result_out`

**CAST-3 current order**: `name : direction type`
`Result : +nat[32]`

**User proposal order**: `port direction name, direction name : type`
`port -L, +R : nat[8]`

The user proposal puts the `port` keyword first, then direction+name
pairs, then colon+type.  This matches neither FCSP nor FCAST exactly,
but it borrows the direction-before-name convention from FCSP (`-L`,
`+R`) while adopting the colon-then-type convention from CAST-3's
existing syntax.

### Closest FCAST match

If CAST-3 wanted to match FCAST literally, the syntax would be:

```
type T <: process (nat[8] -L; nat[8] +R);
```

Type first, then direction, then name.  Semicolons between groups.
No `port` keyword.

### Assessment

The user proposal `process(port -L, +R : nat[8])` is a hybrid:
- Direction prefix from FCSP/FCAST: **yes** (`-L`, `+R`)
- `port` keyword from `.sys` file: **yes**
- Colon-then-type from CAST-3/M3: **yes** (not from FCSP)
- Comma grouping: **yes** (matches FCSP)

The only element that does not match FCSP/FCAST is putting the type
after the colon instead of before the direction.  If this is
intentional (to match M3's `var x : T` convention), it is a
defensible choice.  FCAST's `type direction name` convention would
require reading `nat[8] -L, +R` — which looks odd in a language
whose variable declarations use `var L : nat[8]`.

**Bottom line**: the user proposal is a sensible synthesis of FCSP
direction conventions and M3/CAST-3 declaration conventions.  The
one FCSP convention it does *not* follow is type-before-direction.
