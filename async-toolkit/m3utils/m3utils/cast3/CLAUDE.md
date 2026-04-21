# CLAUDE.md — CAST-3 / CHP-3 / CDB-3 Project

## Development Principles

This is a **strategic, long-term effort**. Every change must be
done right so it can be built on tomorrow. NO SHORTCUTS.

1. **If something hard comes up: STOP.** Ask the user for
   direction. Do not silently downgrade the approach.
2. **Once direction is decided: MAINTAIN DIRECTION.** Do not
   waver. Do not take shortcuts. Do not "give up" and do
   something else.
3. **If you must give up: STOP.** Discuss with the user.
   Decide together. Commit to the decision. Execute.
   DO NOT WAVER.
4. **No "for now" fixes.** If the hash table needs `equal?`-based
   comparison, change the hash table. Do not add string-extraction
   adapter layers. Do it once, do it right.
5. **No workarounds.** If the parser can't handle a construct,
   fix the parser. Do not ship ugly syntax. Every workaround
   becomes permanent debt.
6. **Honest test reporting.** Tests are PASS, FAIL, or
   EXPECTED-FAIL. Do NOT sweep failures as "skip" or
   "expected" to make numbers look good. Every unimplemented
   check is a tracked work item. Report: "54 semantic checks
   not yet implemented" — not "94 skip."
7. **The interpreter is a compiled M3 binary.** It is NOT a
   standalone Scheme script. All of Modula-3 is available
   via `SchemeStubs`. Need wall-clock time? Add
   `SchemeStubs("Time")` and call `Time.Now()`. Need random
   numbers? `SchemeStubs("Random")`. Do NOT reimplement M3
   functionality in pure Scheme. See AGENTS.md for details.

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

## Current Status (validated 2026-04-08)

See `doc/validation-report.md` for detailed tables.

### Working

- **Parser**: 82/86 tests pass, 0 fail, 4 xfail (known parser gaps). All 13 design files parse.
- **Elaboration**: Type checking works for 7/19 error categories (bits/nat, branded, enum, subrange, overflow). Basic extends/replace works for single-file cases.
- **Lean formalization**: 36 example files extracted, all compile. 13 proof files, 11 at T3 (0 sorry). `lake build` succeeds for all three targets (Cast3, Cast3Examples, Cast3Proofs).
- **RTL synthesis**: Buffer, Counter, Stage, GCD, SHA256 emitted as SV with testbenches (11 SV files).
- **Test suite**: 86 .cast3 files (47 positive, 22 error, 4 regression, 5 integration, 8 type-check/extends).
- **Trust chain**: Buffer and Pipeline have COMPLETE T3 chains (spec → Lean → SV → proof, 0 sorry).
- **Tooling**: `run-tests.sh` (full regression), `cast3-check` (per-design verification status).

### Known Parser Gaps (4 XFAIL regression tests)

Documented in `doc/review-parser-agent-c.md`:

1. `[guard -> ...]` (elab_if) in extends and subcells — not implemented
2. `bitsize(T)` / `bytesize(T)` — tokens declared, not in primary_expr
3. CHP elab loops `<i:N:body>` and reduce loops — not in chp_atomic
4. `<i:N: replace ...>` in extends body — not implemented

Note: `import X as Y` was previously a gap but Agent A fixed it.

### Known Elaborator Gaps (12/19 error categories uncaught)

12 semantic error tests parse but are not caught by the elaborator. See `doc/verification-status-2026-04-08.md` for the full list. Key missing: duplicate identifiers, undeclared names, import cycles, replacement port checking, reveal validation.

### Known Proof Gaps

- SlackElasticityReal.lean: 4 sorry (general n-process case)
- NetworkSemantics.lean: 2 sorry (compositional framework)

### Biggest Blocker

**Multi-file import resolution** (open #1). The elaborator processes one file at a time. Every multi-file design (SHA-256, FP, UART) is blocked.

## Scheme Environment

All elaboration code runs in **mscheme** (the Modula-3 Scheme interpreter from `m3-scheme/`), not Guile or Chicken. Key differences: `mscheme` uses `call-with-input-file`, `display`, `newline`, `read`. The `cast3c` driver handles mscheme invocation automatically.

## SystemVerilog Conventions

Generated SV uses IEEE 1800-2017 synthesis subset: `always_ff`, `always_comb`, `logic` (not `reg`/`wire`). Files must parse with `svfe` (the SystemVerilog front-end in this repo).
