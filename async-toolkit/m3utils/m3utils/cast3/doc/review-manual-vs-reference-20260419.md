# Critical Review: Manual vs REFERENCE Files

Date: April 19, 2026
Reviewer: Agent C
Authority: REFERENCE_STRUCTURE.cast3 and REFERENCE_GENERICS.cast3 are golden.
If the manual disagrees, the manual is wrong.

## Method

Every syntactic convention in the two REFERENCE files was verified against
the language reference manual (`cast3-manual.tex`). Discrepancies are
categorized as:

- **MISMATCH**: manual says one thing, REFERENCE does another — fix manual
- **OMISSION**: REFERENCE uses a feature the manual doesn't document
- **OK**: manual correctly describes the REFERENCE convention

---

## Findings

### 1. Interface Instantiation Syntax

**REFERENCE_GENERICS line 176:**
```
interface FastPipe = Pipeline(8, SkidBuffer(8, 2));
```
Single-line, semicolon-terminated, no `end Name.` block.

**Manual §8.3 (line 1406):**
```
interface WordFIFO = FIFO(WordData, 4) end WordFIFO.
```
Uses `end Name.` block syntax.

**Verdict: MISMATCH.** The REFERENCE uses a short form with just `;` (no
`end Name.`). The manual shows only the long form with `end Name.`. The
grammar (§15.4, line 3172) only shows the long form. The short form in
REFERENCE must be documented.

The parser grammar `cast3.y` has both:
- `intf_inst`: `T_INTERFACE T_IDENT '=' qualified_name T_END T_IDENT '.'`
- `intf_inst_short`: `T_INTERFACE T_IDENT '=' qualified_name ';'`

**Action:** Manual must document the short form and note it as the
preferred style for simple instantiations.

---

### 2. Reveal with Inline Port List

**REFERENCE_STRUCTURE line 407:**
```
reveal T = process (
  +LoadAddr  : port MipsTypes.addr;
  -LoadData  : port MipsTypes.word;
  ...
) =
chp { ... }
end;
```
The `reveal` repeats the port list inline.

**Manual §10.2 (line 1798):**
```
reveal T = process
  chp { ... }
  subcells { ... }
end;
```
No port list on `reveal`. The manual says ports come from the `type`
declaration in the interface.

**Verdict: MISMATCH.** The REFERENCE uses `reveal T = process (...) =
chp {...} end;` with an equals sign before the body AND a full port list.
The manual shows `reveal T = process chp {...} end;` without ports or
equals sign.

**Action:** Manual must document that `reveal` may optionally repeat
the port list with `= process (ports) = chp {...} end;`.

---

### 3. Generic Parameter Separator: Semicolons in Formals

**REFERENCE_GENERICS line 26:**
```
interface SkidBuffer(W : nat; Depth : nat);
```
Semicolons between parameters.

**Manual §8.2 (line 1165, grammar at 3165):**
```
<param_list> ::= <param> { ',' <param> }
```
Grammar shows **commas** between parameters.

**Verdict: MISMATCH.** REFERENCE uses semicolons (`;`) between generic
parameters. The manual grammar shows commas (`,`). The manual prose
examples at line 1374 use semicolons:
```
interface FIFO(Elem : interface; Depth : nat);
```
So the prose is correct but the grammar is wrong.

**Action:** Fix the grammar in §15.4 to use `;` as parameter separator.

---

### 4. Module Without `begin...end`

**REFERENCE_STRUCTURE line 22:**
```
module ArithOps;
  procedure sign_ext(...) : nat = ...
end ArithOps.
```
No `begin ... end` section — the module goes directly from declarations
to `end Name.`.

**REFERENCE_GENERICS line 31:**
```
module SkidBuffer;
  type T = process ...
end SkidBuffer.
```
Same pattern — no `begin...end`.

**Manual §7.1 (line 1192):**
```
module Name exports InterfaceName(W);
  ...
begin
end Name.
```
Manual REQUIRES `begin...end`. The prose at line 1203 says "If empty,
write `begin end`."

**Verdict: MISMATCH.** REFERENCE files omit `begin...end` when there is
no initialization code. The manual requires it.

**Action:** Manual should document that `begin...end` is optional. When
omitted, the module has no initialization code (equivalent to `begin end`).

---

### 5. Subcells Instance Syntax: `new` with Named Bindings

**REFERENCE_GENERICS line 162:**
```
var src : new Source(W).T(R => c1);
var mid : new Buf.T(L => c1, R => c2);
```
Uses `new` keyword, named bindings with `=>`.

**Manual §13.2 (line 2948):**
```
var inst : Module(generic_args).T(port_bindings);
```
No `new` keyword in the manual example. But the prose at line 2957 says
"Instance declarations require the \keyword{new} keyword."

**Verdict: PARTIAL MISMATCH.** The manual prose mentions `new` but the
code example omits it. The REFERENCE files always use `new`.

**Action:** Fix the code example in §13.2 to include `new`.

---

### 6. Inline Variable Declarations in Guards

**REFERENCE_STRUCTURE lines 463-464:**
```
var ri := unpack(instr, MipsTypes.rtype_fields);
    ar : MipsExecute.alu_result;
begin
  ar := MipsExecute.exec_rtype(ri, reg[ri.rs], reg[ri.rt]);
  ...
end
```
Multiple `var` declarations with initializer (`:=`) and bare declarations,
followed by `begin...end` block — all inside a guard arm.

**Manual §10.4 (line 2672ff):**
Doesn't explicitly show var declarations inside guard arms. The block
construct (`var ... begin ... end`) is documented in §10.4, but there's
no example of using it inside a selection arm.

**Verdict: OMISSION.** The REFERENCE uses `var ... begin ... end` blocks
inside guard arms. The manual documents blocks but doesn't show this
pattern explicitly.

**Action:** Add an example of block-in-guard to the CHP statements chapter.

---

### 7. `set of opfield { ... }` with Inline Value List

**REFERENCE_STRUCTURE line 139:**
```
const rtype_ops = set of opfield { OP_SPECIAL };
```

**Manual §4.9.1 (line 868):**
```
const branch_ops = set of opfield { OP_BEQ, OP_BNE, OP_BLEZ, OP_BGTZ };
```

**Verdict: OK.** Manual matches REFERENCE exactly.

---

### 8. `op in set_name` Guard Syntax

**REFERENCE_STRUCTURE line 462:**
```
[] op in MipsTypes.rtype_ops ->
```

**Manual §4.9.1 (line 875):**
```
[ op in branch_ops -> handle_branch(...)
```

**Verdict: OK.** Manual matches REFERENCE.

---

### 9. `unpack(expr, Type)` with Explicit Type

**REFERENCE_STRUCTURE line 452:**
```
op := unpack(instr, MipsTypes.rtype_fields).op;
```
Two-argument unpack with qualified type name, plus immediate field access.

**Manual §4.8 (lines 831-844):** Doesn't show `unpack()` syntax explicitly.
The `pack`/`unpack` functions are mentioned in §4.6 about fixed-width types
but no usage example is given.

**Verdict: OMISSION.** The manual mentions `pack`/`unpack` but doesn't
provide usage syntax or examples. The REFERENCE uses it extensively
with a two-argument form `unpack(expr, Type)`.

**Action:** Add a subsection documenting `unpack(expr, Type)` and
`pack(expr)` with examples.

---

### 10. Nondeterministic Selection with Colon

**REFERENCE_STRUCTURE line 446:**
```
[ #Interrupt -> Interrupt?; exc_code := EXC_INT
:  else -> skip
];
```
Uses `:` as the separator for nondeterministic selection.

**Manual §1.3 item 12 (line 221-223):**
"Nondeterministic selection uses colon separator; deterministic uses `[]`."

**Verdict: OK.** Manual correctly documents this.

---

### 11. Record Field Access with Dot

**REFERENCE_STRUCTURE line 312:**
```
r.reg_write := true;
r.exc_code := EXC_NONE;
r.dest := instr.rd;
```

**Manual §1.3 item 5 (line 164-167):**
"Dot . is used for both qualified names (Intf.T) and record field access
(r.field). Context resolves ambiguity."

**Verdict: OK.** Manual matches.

---

### 12. Qualified Names in Expressions

**REFERENCE_STRUCTURE line 316:**
```
r.value := (rs_val + rt_val) & MipsArith.MASK
```
Uses `MipsArith.MASK` (qualified constant access) in an expression.

**REFERENCE_STRUCTURE line 350:**
```
cp0[MipsTypes.CP0_EPC] := (pc - 4) & MipsArith.MASK;
```
Qualified constant used as array index.

**Manual §9.4 (line 1562):** "Dot . is used for both interface
qualification and record field access."

**Verdict: OK.** Manual documents this, though more examples would help.

---

### 13. `b2i()` Conversion

**REFERENCE_STRUCTURE line 324:**
```
r.value := b2i(MipsArith.signed_lt(rs_val, rt_val) = 1)
```

**Manual:** `b2i()` is mentioned as the explicit bool-to-int conversion
(line 735): "Use b2i()/i2b() explicitly."

**Verdict: OK.** Manual matches.

---

### 14. Procedure Return via Name Assignment

**REFERENCE_STRUCTURE line 331:**
```
exec_rtype := r
```

**Manual §10.3.5 (line 1650):** "The return value is assigned to the
procedure's own name (Pascal/M3 convention)."

**Verdict: OK.** Manual matches.

---

### 15. `reveal T <: Buffer(W).T` in Interface

**REFERENCE_GENERICS line 28:**
```
interface SkidBuffer(W : nat; Depth : nat);
  import Buffer;
  reveal T <: Buffer(W).T;
end SkidBuffer.
```
Partial reveal with qualified type after generic instantiation.

**Manual §7.3.2 (line 1241-1244):**
```
reveal T <: supertype;
reveal T <: X.T (R => ReadPort);
```

**Verdict: OK.** Manual documents this pattern.

---

### 16. `type T = process (...) = chp {...} end;` (Inline Reveal)

**REFERENCE_GENERICS line 34:**
```
type T = process (-L : port bits[W]; +R : port bits[W]) =
chp {
  ...
}
end;
```
Uses `type T = process (ports) = chp {...} end;` — a combined type
declaration and process body, without a separate `reveal`.

**Manual:** Does NOT show this combined form. The manual separates
`type T <: ...` (in interface) from `reveal T = process ... end;`
(in module). The REFERENCE file puts both on one `type T = process
(ports) = chp {...} end;` line inside a module.

**Verdict: MISMATCH.** The REFERENCE uses a combined `type T = process`
form that is not documented in the manual. This appears to be the short
form for when a module defines and implements a process type in one step
(without a separate interface opaque declaration).

**Action:** Document the combined `type T = process (ports) = chp {...}`
form for module-private process types.

---

### 17. Counted Loop in CHP

**REFERENCE_GENERICS line 43:**
```
<i : 1..Depth-1 : stage[i] := stage[i-1] >;
```
Runtime counted loop inside CHP.

**Manual §2.2 (line 378):** "Runtime counted loops `<i:N:body>` — here
N is evaluated once at loop entry."

**Verdict: PARTIAL MISMATCH.** The REFERENCE uses `<i : lo..hi : body>`
range syntax. The manual shows `<i:N:body>` (count from 0 to N-1).
The `lo..hi` form is not documented.

**Action:** Document `<i : lo..hi : body>` as the range form of counted
loops.

---

### 18. Post-increment/Post-decrement

**REFERENCE_GENERICS line 76:**
```
cnt++
```
and line 79:
```
cnt--
```

**Manual:** Not documented. No mention of `++` or `--` operators.

**Verdict: OMISSION.** The REFERENCE uses `++` and `--` as post-increment
and post-decrement. The manual does not document these operators. They are
not in the reserved words or operators table.

**Action:** Document `++` and `--` as statement-level
post-increment/post-decrement.

---

### 19. `Elem.T` in Port Types (Interface Parameter as Type Provider)

**REFERENCE_GENERICS line 201:**
```
interface TypedBuffer(Elem : interface);
  type T <: process (-L : port Elem.T; +R : port Elem.T);
end TypedBuffer.
```

**Manual §8.2 (line 1399):** "Interface parameters carry types and
operations: when a generic is parameterized on an interface, the
generic body can use that interface's exported types, constants,
and procedures."

**Verdict: OK.** Manual documents this.

---

### 20. Module Without `exports`

**REFERENCE_STRUCTURE line 22:**
```
module ArithOps;
```

**REFERENCE_STRUCTURE line 403:**
```
module MipsSeq;
  import MipsTypes;
  import MipsExecute, MipsArith;
```

**Manual §7.4 (line 1283):** "A module always exports its like-named
interface."

**Verdict: OK.** Manual correctly states modules always self-export;
`exports` is only needed for additional interfaces.

---

### 21. `interface MipsArith = ArithOps(MipsTypes.wordsize);`

**REFERENCE_STRUCTURE line 299:**
```
interface MipsArith = ArithOps(MipsTypes.wordsize);
```
Instantiation with a qualified constant as actual parameter.

**Manual §8.3 (line 1406):** Shows instantiation syntax but with the
long form. The short form (`;` terminated) is Finding #1 above.

**Verdict: MISMATCH (covered by Finding #1).**

---

## Summary Table

| # | Convention | Verdict | Severity |
|---|-----------|---------|----------|
| 1 | Short-form interface instantiation (`;` not `end Name.`) | MISMATCH | High |
| 2 | `reveal T = process (ports) = chp {...}` with port list | MISMATCH | High |
| 3 | Semicolons between generic parameters | MISMATCH | Medium |
| 4 | Module without `begin...end` | MISMATCH | High |
| 5 | `new` keyword in subcell instances | Partial | Low |
| 6 | `var...begin...end` blocks inside guard arms | OMISSION | Low |
| 7 | `set of T { values }` constant syntax | OK | — |
| 8 | `in` operator for set membership | OK | — |
| 9 | `unpack(expr, Type)` syntax | OMISSION | Medium |
| 10 | Nondeterministic `:` separator | OK | — |
| 11 | Dot for field access | OK | — |
| 12 | Qualified constants in expressions | OK | — |
| 13 | `b2i()` conversion | OK | — |
| 14 | Return via name assignment | OK | — |
| 15 | Partial reveal with qualified type | OK | — |
| 16 | Combined `type T = process (ports) = chp {...}` | MISMATCH | High |
| 17 | Counted loop `<i : lo..hi : body>` | Partial | Medium |
| 18 | `++` / `--` operators | OMISSION | Medium |
| 19 | Interface parameter as type provider | OK | — |
| 20 | Module without explicit `exports` | OK | — |
| 21 | Instantiation with qualified constant | OK (see #1) | — |

## Totals

- **OK:** 12 conventions match
- **MISMATCH:** 5 conventions conflict (manual must be updated)
- **OMISSION:** 3 features undocumented
- **Partial:** 2 conventions partially documented

## Priority Actions

1. **HIGH:** Document short-form instantiation (`interface X = Y(args);`)
2. **HIGH:** Document `reveal T = process (ports) = chp {...} end;`
3. **HIGH:** Document that `begin...end` is optional in modules
4. **HIGH:** Document combined `type T = process (ports) = chp {...}`
5. **MEDIUM:** Fix grammar to use `;` for generic parameter separator
6. **MEDIUM:** Document `unpack(expr, Type)` and `pack(expr)` syntax
7. **MEDIUM:** Document `<i : lo..hi : body>` counted loop range form
8. **MEDIUM:** Document `++` / `--` post-increment/decrement
