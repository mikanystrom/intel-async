# AGENTS.md — Multi-Agent Conventions

Last updated: April 21, 2026.

## The Language Spec Is Law

The language reference manual (`cast3/doc/cast3-manual.tex`)
is the authoritative specification.  **Do not question the spec.**

- If the parser disagrees with the manual, fix the parser.
- If the elaborator disagrees with the manual, fix the elaborator.
- If a test disagrees with the manual, fix the test.
- If the manual contradicts itself, **STOP and report** the
  contradiction to the supervisor.  Do not guess which side
  is correct.
- Do not invent language features.  Do not "improve" the spec.
  Implement what the manual says.

## STRATEGIC LONG-TERM EFFORT — NO SHORTCUTS

This is a long-term project. Every change must be done right
so it can be built on tomorrow.

1. **If something hard comes up: STOP.** Report to the
   supervisor. Do not silently downgrade the approach.
2. **Once direction is decided: MAINTAIN DIRECTION.** Do not
   waver. Do not take shortcuts. Do not "give up" and do
   something else.
3. **If you must give up: STOP.** Report what's blocking you.
   Do not switch to a lesser approach without approval.
4. **No "for now" fixes.** If the hash table needs `equal?`-based
   comparison, change the hash table. Do not add string-extraction
   adapter layers. Do it once, do it right.

## NO WORKAROUNDS

**DO NOT ATTEMPT WORKAROUNDS.**  If a test fails to compile
or parse, **report the failure and stop**.  Do NOT:

- Change correct syntax to wrong syntax to satisfy a broken parser
- Replace enum values with integers to avoid adapter gaps
- Rewrite a test to avoid a language feature the toolchain
  doesn't handle yet
- "Fix" a test by making it test something different

If the toolchain rejects correct code, that is a **toolchain bug**.
Report it.  Do not hide it by changing the code.

## Agent Domains

| Agent | Domain | Branch |
|-------|--------|--------|
| A | Elaborator, interpreter, multi-file | `cast3-agent-a` |
| B | Lean proofs, extraction, refinement | `cast3-agent-b` |
| C | Parser, grammar, language surface | `cast3-agent-c` |
| D | Synthesis, marked-graph, RTL emission | `cast3-agent-d` |

## Build Environment

```sh
export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
```

The cm3 compiler is at `/Users/mika/cm3/install/bin/cm3`.
Always set PATH before building anything.

## Git Workflow

- Each agent works on `cast3-agent-{a,b,c,d}`.
- The supervisor merges to `csp-decomposition`.
- Before starting: `git fetch origin && git merge origin/csp-decomposition`.
- Commit messages start with `cast3:`.
- Include `Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>`.

## CHP Style

**All agents must follow the CHP-3 Style Guide** (`cast3/doc/chp-style-guide.tex`).

Summary of the 10 rules:

1. **No magic numbers.** Constants in the types interface, referenced by name.
2. **Named types everywhere.** If `word = bits[32]`, never write `bits[32]`.
3. **Factor into procedures.** Main loop fits on half a page (~20 lines).
4. **Parameterize.** Use generics (`FPAdd(E, M)`), not specialized versions.
5. **Separate interface from implementation.** Types in interface, code in module.
6. **One process per file.** Pipeline stages in separate files.
7. **First-class inter-stage types.** Record types for pipeline channels.
8. **Ghost state for invariants.** `seq`, `set`, `map`, `option` for proofs.
9. **Strap ports for configuration.** Denormal on/off, rounding mode.
10. **Comments say why.** The CHP says how; comments say why and what the invariant is.

## mscheme and Modula-3

### The interpreter is a compiled M3 binary

The CHP-3 interpreter is NOT a standalone Scheme script. It is
a **compiled Modula-3 binary** with mscheme embedded. This means:

- **All of Modula-3 is available from Scheme.** Any M3 interface
  can be made callable from Scheme via `SchemeStubs`.
- **Do not work around missing M3 functionality in pure Scheme.**
  If you need wall-clock time, add `SchemeStubs("Time")` to the
  m3makefile and call `Time.Now()` from Scheme. Do NOT fake it
  with step counts.
- **The binary is rebuilt per-design** to include the right M3
  modules for FFI (`external procedure` declarations).

### The cast3interp binary

Location: `cast3/interp/ARM64_DARWIN/cast3interp`
Source: `cast3/interp/src/Main.m3` + `cast3/interp/src/m3makefile`

Usage:
```
cast3interp eval '(display (Time.Now)) (newline)'
cast3interp eval '(load "elaborate/src/interp.scm") ...'
cast3interp repl
```

Build:
```sh
cd cast3/interp/src
env PATH="/Users/mika/cm3/install/bin:${PATH}" cm3 -override
```

**STOP RULE**: If your task requires changes to the interpreter
binary (adding `SchemeStubs`, modifying `Main.m3`, changing the
m3makefile), **STOP and report to the supervisor**. You do not
have write access to the interpreter binary. The supervisor will
make the change and rebuild.

### How to expose M3 to Scheme

1. The M3 interface must exist (e.g., `Time.i3` in `libm3`).
2. Add `SchemeStubs("Time")` to `cast3/interp/src/m3makefile`.
3. `sstubgen` generates `TimeSchemeStubs.i3`/`.m3` automatically.
4. Rebuild: `cd cast3/interp/src && env PATH=... cm3 -override`
5. In Scheme, call `(Time.Now)` — the stub is registered at startup.

Currently stubbed M3 interfaces:
- `Time` — wall-clock time (`(Time.Now)` returns epoch seconds)
- `Fmt` — number/text formatting

To add more (e.g., for `external procedure` in a design), add
`SchemeStubs("ModuleName")` before `ExportSchemeStubs` in the
m3makefile and rebuild. **This requires the supervisor.**

### Key M3 interfaces available

| Interface | Purpose | Package |
|-----------|---------|---------|
| `Time` | Wall-clock time | libm3 |
| `Fmt` | Number/text formatting | libm3 |
| `Text` | String operations | m3core |
| `Rd`, `Wr` | I/O streams | libm3 |
| `FileRd`, `FileWr` | File I/O | libm3 |
| `Process` | OS process control | libm3 |
| `Random` | Random number generation | libm3 |
| `Mpz` | Arbitrary-precision integers | m3core |

### mscheme User Manual

`cm3/m3-scheme/mscheme-doc/mscheme-user-manual.tex` — full user
manual.  Read it before writing mscheme code.  Covers: language,
built-in procedures, M3 interop, compiled modules, and the
sampling profiler.

### mscheme Idioms

- Use `(newline)` not `\n` in display strings (mscheme doesn't interpret `\n`).
- Use `(string #\newline)` for NL constants.
- `assoc` uses `equal?` (works with strings).
- Hash tables: `(require-modules "hashtable")`, then `(make-string-hash-table N)`.
- `sort` takes a comparison: `(sort lst <)`.
- `filter` is available: `(filter pred lst)`.
- **To call M3**: `(ModuleName.ProcName arg1 arg2)` — if SchemeStubs
  were generated for that module.

## File Conventions

- `.cast3` files: CAST-3/CHP-3 source
- `.expected.sexp`: expected parser output (positive test)
- `.expected-error`: expected error message (negative test)
- `.expected-output`: expected interpreter output
- US spelling in all prose and comments.
- Full dates in all documents (April 14, 2026, not April 2026).

## NO WORKAROUNDS — FIX AT THE SOURCE

We are building foundational tooling. Workarounds are NOT
acceptable. Every workaround becomes permanent debt.

If something breaks:
1. **Find the root cause.** Trace it. Don't guess.
2. **Fix it where it's broken.** Parser bug? Fix the parser.
   Adapter emitting wrong S-expression? Fix the adapter. cspc
   pass producing wrong output? Fix that pass.
3. **Never patch around a bug.** Don't add special cases in
   downstream code to compensate for upstream mistakes. Don't
   split a parameterized function into hardcoded variants because
   the inliner misbehaves. Don't add `var var` syntax because
   the grammar has a conflict.
4. **If you can't fix it, STOP and report.** Write exactly what
   breaks, where, and why. Do not ship the workaround.

A workaround that "works" today becomes 500 files of technical
debt tomorrow. We fix bugs. We don't hide them.

## THE MODE ISOLATION PRINCIPLE

If you modify any file shared between cspc and cast3c (anything in
`csp/src/` that cast3c also loads), you must follow Mode Isolation:

1. **Do not regress cspc.** After any change to a shared file, run
   `cd csp/tests && bash run-test.sh` and verify HelloWorld
   compiles to the same output as before.

2. **Do not silently extend FCSP.** If your change adds new
   semantics (a new intrinsic, a new statement form, a new
   operator), gate it behind `*language-mode*`:

   ```scheme
   (if (eq? *language-mode* 'chp3)
       (chp3-specific-behavior)
       (existing-fcsp-behavior))
   ```

3. **Default to FCSP behavior.** `*language-mode*` defaults to
   `'fcsp`. cast3c sets it to `'chp3` in its setup.scm. cspc
   leaves it alone.

4. **Verify both modes.** Test the FCSP path AND the CHP-3 path.

5. **Document the mode dependency.** In a comment in the modified
   file, note which behavior is gated by which mode.

If your task description doesn't tell you to modify a shared cspc
file but you find yourself wanting to, STOP and reconsider. The
preferred fix is in cast3c-specific code (under `cast3/cast3c/src/`),
not in shared cspc code.

This principle has been violated multiple times.  Take it seriously.

### Regression gate

Before committing any change to `csp/src/*.scm`, run:

```sh
bash cast3/scripts/check-cspc-no-regression.sh
```

This rebuilds cspc and checksums the M3 output of every test in:

- `csp/tests/` and `csp/src/tests/` — same-name `.procs`+`.scm` pairs
- `csp/tests/corpus/<name>/` — self-contained per-test bundles

The baseline lives at `csp/tests/regression-baseline.txt`.  A `DIFF`
result means cspc's M3 output for some test has changed — silently
extending FCSP or breaking a passing test.  Either roll the change
back, or, if the change is intentional, gate it behind
`*language-mode*` and update the baseline with `--save-baseline`
**only after** confirming the new output is the desired behavior
across all baselined tests.

To add new tests to the baseline:

1. Drop a same-name `.procs`+`.scm` pair under `csp/src/tests/`, OR
2. Drop a self-contained bundle directory under `csp/tests/corpus/`
3. Re-run with `--save-baseline`.

## Before reporting a language gap: CHECK THE MANUAL

If a `.cast3` file fails to parse or compile, do NOT immediately
declare it a "language gap" or "missing feature." Most reported
gaps are bad tests, not language problems.

**Required steps before claiming a gap:**

1. **Read the manual** (`cast3/doc/cast3-manual.tex`) for the
   feature in question. The manual is the spec.
2. **Check the grammar** (`cast3/parse/src/cast3.y`) for the actual
   accepted syntax.
3. **Check FCSP** (`csp/doc/csp/csp.tex`). CHP-3 inherits FCSP
   syntax for shared features. The only intentional deltas are
   `=` for equality (FCSP uses it for assignment) and `#` for
   not-equal.
4. **Compare the failing test against working tests** in the
   same directory. If your test uses different syntax than other
   tests that work, your test is wrong.
5. **If the manual and grammar disagree**, the manual is more
   likely wrong (it has drifted in the past). Report the
   discrepancy explicitly.

**Common false-positive gaps:**

- `and`, `or`, `xor`, `not` as operators — these are NOT
  CHP-3 operators. CHP-3 uses symbolic operators per FCSP:
  `&`, `|`, `^`, `~`.  (Note: `div`/`mod` ARE valid CHP-3
  operators for floored division, distinct from `/`/`%` which
  are truncated.)
- `=` for assignment — this is FCSP syntax. CHP-3 uses `:=`
  for assignment, `=` for equality.

A "language gap" report that turns out to be a bad test wastes
agent time and confuses future work. Verify before reporting.

## Issue Tracker

See `cast3/ISSUES.md` for the full list. Before starting work, check
that the issue is OPEN and not assigned to another agent.

## Key Reference Files

| File | Purpose |
|------|---------|
| `doc/cast3-grammar.md` | Authority on syntax |
| `contracts/sexp-schema.md` | Authority on S-expression format |
| `doc/cast3-manual.tex` | Language reference manual |
| `doc/chp-style-guide.tex` | CHP coding conventions |
| `ISSUES.md` | Issue tracker |

## Pre-commit: design-lint gate

Before committing ANY `.cast3` file, run the design lint:

```sh
mscheme -e '(load "cast3/elaborate/src/design-lint.scm") \
  (lint-and-print (call-with-input-file "path/to/file.sexp" read))'
```

(where `file.sexp` is the `cast3fe` parser output of your `.cast3` file.)

Fix ALL violations before committing. The lint enforces:

| # | Check | Severity |
|---|-------|----------|
| 1 | No magic numbers in process bodies | warn |
| 2 | No manual bit extraction on represented types | warn |
| 3 | No numeric comparison on enums | warn |
| 4 | Parameter direction usage (dead `-`, write-only `+-`) | warn |
| 5 | No unused abstractions | warn |
| 6 | No local type redefinitions (import instead) | warn |
| 7 | No raw `bits[N]` where named type exists | warn |
| 8 | Procedure parameter count (> 5 params) | warn |
| 9 | No zero-width types (`bits[0]`, `sbits[0]`) | warn |
| 10 | Static signed overflow on literal assigns | warn |
| 11 | Static nat subrange checks on literal assigns | warn |
| 12 | `bits[1]` should be `bool` for boolean flags | warn |
| 13 | Enum values must use enum types, not bare `nat`/`bits` | warn |
| 14 | No executable code in interfaces (move to module) | error |
| 15 | Temporaries at point of use, not process scope | warn |

A commit that introduces lint violations will be rejected in review.

## Debugging Tools

### Scheme paren checker

When a `.scm` file fails to load with a cryptic error like
"unexpected end of input" or when merging leaves stray
`<<<<<<<` markers, use:

```sh
bash cast3/scripts/check-scm-parens.sh path/to/file.scm
```

Or check every `.scm` file:

```sh
bash cast3/scripts/check-scm-parens.sh --all
```

Output:
- `BALANCED file.scm` — paren count is zero
- `UNBALANCED +N file.scm` — N extra open parens; reports the
  line where depth was last increased
- `UNBALANCED -N file.scm` — N extra close parens; reports the
  line where depth first went negative

Use this whenever you edit Scheme by hand, before loading into
`cspc` or `cast3c`. It's much faster than waiting for mscheme to
fail mid-load with a misleading error.
