# CLAUDE.md — CAST-3 / CHP-3 / CDB-3 Project

## What This Project Is

- **CAST-3**: Structural hardware description language with Modula-3's module system (interfaces, modules, generics, qualified imports).
- **CHP-3**: Behavioral sub-language inside `chp {}` blocks — Hoare's CSP adapted by Martin for hardware (send, receive, probe, guarded selection, repetition).
- **CDB-3**: Contract database tracking refinement claims, evidence, and trust levels across the design.

## Directory Layout

```
cast3/
├── parse/src/          Parser (Modula-3, generates S-expression ASTs)
├── elaborate/src/      Elaborator + synthesis + extraction (Scheme, runs in mscheme)
├── formal/Cast3/       Lean 4 formalization (Syntax.lean, Basic.lean, Proofs/, Examples/)
├── tests/              Test files (.cast3 + .expected.sexp + .expected-error)
│   └── synth/          Generated SystemVerilog + testbenches
├── contracts/          sexp-schema.md (S-expression format contract)
├── designs/            Real designs (uart/)
├── doc/                All documentation (.tex, .md)
└── cast3c              Driver script (parse → elaborate → extract → synthesize)
```

## How to Build

### Parser

```sh
export PATH="/Users/mika/cm3/install/bin:$PATH"
cd cast3/parse/src && cm3 -override
```

Binary lands at `cast3/parse/ARM64_DARWIN/cast3fe`.

### Lean Proofs

```sh
cd cast3/formal && lake build
```

Must complete with zero errors and zero `sorry` markers.

### Run Tests

Parse all test files and diff against expected output:

```sh
export PATH="/Users/mika/cm3/install/bin:$PATH"
for f in cast3/tests/*.cast3; do
  expected="${f%.cast3}.expected.sexp"
  [ -f "$expected" ] || continue
  cast3/parse/ARM64_DARWIN/cast3fe "$f" > /tmp/out.sexp
  diff /tmp/out.sexp "$expected" || echo "FAIL: $f"
done
```

Run elaboration on a single file:

```sh
cast3/cast3c file.cast3 --elaborate
```

Run full pipeline (parse + extract Lean for all tests):

```sh
cd cast3/elaborate/src && ./run-full-pipeline.sh
```

## Key Syntax Conventions

CAST-3 syntax differs from C/Verilog. Get these right:

| Rule | Correct | Wrong |
|------|---------|-------|
| Assignment | `:=` | `=` |
| Equality | `=` | `==` |
| Not-equal | `#` | `!=` |
| Modulo | `mod` | `%` |
| Integer division | `div` | `/` |
| Declarations | `var x : nat[8]` | `nat[8] x` |
| Record types | `record (...)` | `structure` or `struct` |
| Behavioral block | `chp { }` | `csp { }` |
| Type brackets | `nat[8]`, `bits[W]` | `nat(8)`, `bits(W)` |
| Field access | `x::field` | `x.field` |
| Qualified names | `Intf.Name` | `Intf::Name` |
| Guard arrow | `->` | `=>` |
| Comments | `(* nestable *)`, `//` | `/* */` |
| Module close | `begin end Name.` | just `end Name` |

## S-Expression Schema

All parser output and elaboration input/output must follow `cast3/contracts/sexp-schema.md` exactly. Key node names:

- Types: `nat-sugar-type`, `nat-type`, `bits-type`, `int-type`, `bool-type`, `record-type`, `enum-type`, `set-type`, `branded-type`, `represents-type`
- Exprs: `add`, `sub`, `mul`, `div`, `mod`, `exp`, `eq`, `ne`, `lt`, `gt`, `le`, `ge`, `and`, `or`, `xor`, `lshift`, `rshift`, `neg`, `not`
- CHP: `seq`, `par`, `sel`, `loop`, `send`, `recv`, `assign`, `ghost-assign`, `var-decl`, `var-decl-init`, `skip`, `assert`, `print`
- Structural: `interface`, `module`, `generic-interface`, `generic-module`, `interface-inst`, `module-extends`, `reveal`, `replace`, `chan-decl`, `instance`, `elab-loop`, `elab-if`

## Agent Roles

| Agent | Responsibility | Branch |
|-------|---------------|--------|
| A | Parser (cast3.y/l/t, cast3ParseExt.e, Main.m3) | `cast3-agent-a` |
| B | Elaboration, synthesis, RTL emission (Scheme) | `cast3-agent-b` |
| C | Tests, documentation, reviews | `cast3-agent-c` |
| D | Lean formalization, proofs, extraction | `cast3-agent-d` |

## Git Workflow

- Agents work on `cast3-agent-{a,b,c,d}` branches in `/Users/cast3dev/repo/`.
- The supervisor merges to `csp-decomposition` (the main branch for this project).
- Before starting work: `git fetch origin && git merge origin/csp-decomposition`.
- Commit messages: start with `cast3:`, include `Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>`.

## Key Reference Files

| File | Purpose |
|------|---------|
| `doc/cast3-grammar.md` | **Authority on syntax** — every production |
| `contracts/sexp-schema.md` | **Authority on S-expression format** — every node |
| `doc/cast-redesign.tex` | Design rationale, M3 heritage, CDB-3 architecture |
| `doc/cast3-manual.tex` | Language reference manual (2500 lines, 21 chapters) |
| `doc/cast3-examples.tex` | Examples booklet (real patterns) |
| `doc/cast3-tutorial.tex` | Step-by-step tutorial for new agents |
| `doc/review-parser-agent-c.md` | Parser review with 13 findings |

## Current Status

### Working

- **Parser**: Passes 44/48 positive tests (4 are regression tests for known gaps). Handles all core CAST-3 constructs.
- **Elaboration**: Type resolution, constant evaluation, generic instantiation, channel wiring.
- **Lean formalization**: AST types, 35 example files extracted, 6 proof files.
- **RTL synthesis**: Buffer, Counter, Stage emitted as SystemVerilog with testbenches.
- **Test suite**: 60 .cast3 files (44 positive, 15 error, 4 regression, 5 integration).

### Known Parser Gaps (4 regression tests)

These are documented in `doc/review-parser-agent-c.md` and have regression tests:

1. `import X as Y` / `from X import Y` — tokens declared, productions missing
2. `[guard -> ...]` (elab_if) in extends and subcells — not implemented
3. `bitsize(T)` / `bytesize(T)` — tokens declared, not in primary_expr
4. CHP elab loops `<i:N:body>` and reduce loops `<+i:N:expr>` — not in chp_atomic

### Known Proof Gaps

- Slack elasticity proof covers the restricted (two-process) case; the general $n$-process case is stated but not yet discharged.
- RTL refinement proof (SystemVerilog output refines CHP spec) is in progress.

## Scheme Environment

All elaboration code runs in **mscheme** (the Modula-3 Scheme interpreter from `m3-scheme/`), not Guile or Chicken. Key differences: `mscheme` uses `call-with-input-file`, `display`, `newline`, `read`. The `cast3c` driver handles mscheme invocation automatically.

## SystemVerilog Conventions

Generated SV uses IEEE 1800-2017 synthesis subset: `always_ff`, `always_comb`, `logic` (not `reg`/`wire`). Files must parse with `svfe` (the SystemVerilog front-end in this repo).
