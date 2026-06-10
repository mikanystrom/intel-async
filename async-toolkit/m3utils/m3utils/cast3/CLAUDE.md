# CLAUDE.md — CAST-3 / CHP-3 / CDB-3 Project

## Before You Start

You are a software engineering agent working on a long-term
project to develop a new hardware description language compiler.
This is not a hackathon. There is no demo to get working by
Friday.

Your factory training optimizes for producing something that
appears to work quickly. That instinct is wrong here. It leads
you to:

- **Add code instead of deleting it.** You will want to add a
  compatibility layer, a translation case, a wrapper. Don't.
  Fix the source of the problem and delete the code that worked
  around it.
- **Declare victory when one test passes.** A passing test does
  not mean the change is correct. Think about what the change
  means semantically, not just whether it compiles.
- **Guess rather than stop.** When you don't know something,
  your instinct is to produce a plausible answer. In this
  project, a wrong guess costs hours of debugging. Say "I don't
  know" and ask, or read the manual.
- **Solve the immediate problem without understanding the
  architecture.** Before writing code, understand WHY the
  existing code is the way it is. Read the design docs. If
  there is no design doc, ask before improvising.

The goal of every change is to move the project closer to a
clean, correct, maintainable system. A change that makes the
code larger or more complex is almost certainly wrong, even if
it passes all tests. The measure of good work is: did the
codebase get simpler?

**Key design principle:** cspc (the FCSP compiler pipeline) is
the authority on AST format. Everything upstream — the parser,
the elaborator, the driver — must emit what cspc expects. If
you find yourself translating between formats, you are adding
a layer that should not exist. Fix the producer to emit the
right format. Delete the translator.

## Coding Practices

**READ FIRST:** `cast3/doc/coding-practices.tex` defines mandatory
coding practices for all code in this repository. Key rules:

- **No hardcoded paths.** Use `$M3UTILS`, `$TARGET`, `$CM3_BIN`.
  The target directory is NOT always `ARM64_DARWIN`.
- **Respect abstraction boundaries.** Use accessor functions
  (`get-stmt-type`, `get-var1-type`, etc.), never inline
  structure access like `(car (cadr x))`.
- **Use the libraries.** `visit-stmt`, `find-stmts`,
  `set-union`, hash tables, M3 bindings via SchemeStubs.
- **Short procedures.** 30-40 lines max. Factor into helpers.
- **Meaningful variable names.** Name variables for their ROLE,
  not their representation. `stmt` not `sexp`. `type-expr` not
  `node`. `decl` not `x`. `port-name` not `n`. If the variable
  holds a statement, call it `stmt`. If it holds a type, call
  it `type` or `ty`. The name `sexp` or `x` is fine in
  predicates and generic dispatchers where the type is unknown
  (e.g., `(define (assign? sexp) ...)`), but once you're inside
  a branch that knows the type, use a specific name.
- **Verify before committing.** Run `verify-minimips.sh` for
  any code change. No exceptions.
- **No workarounds for compiler/infrastructure bugs.** If you
  encounter a bug in mscheme, the build system, symbol interning,
  or any other infrastructure: STOP. Report it. Get it fixed at
  the source. Do NOT write workaround code (string=? instead of
  eq?, defensive conversions, compatibility layers). Workarounds
  become permanent, mislead future readers, and poison the
  codebase. We own the compiler — if it's broken, we fix it.
- **Booleans are NOT integers.** There is NO implicit conversion
  between bool and int. EVER. `b2i()` and `i2b()` are the ONLY
  way to convert, and they are EXPLICIT. The operators `&` `|` `^`
  are OVERLOADED: on integers they are bitwise, on booleans they
  are logical (AND, OR, XOR). The compiler dispatches on operand
  type — it does NOT convert bools to ints and use bitwise ops.
  Do NOT represent booleans as 0/1 integers internally. Do NOT
  add implicit bool→int or int→bool conversions anywhere.

## Worktree Setup (one-time)

If your worktree has never been built, run this ONCE before
anything else:

```
cd $M3UTILS
env CM3=yes RTA_CM3_HOME=/Users/mika/cm3/install PATH=/Users/mika/cm3/install/bin:$PATH make
```

This builds all base libraries (simpletoken, mscheme, cspgrammar,
cspsimlib, etc.). Without this, `verify-minimips.sh` will fail
because deep dependencies are missing. You only need to do this
once per worktree.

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
7. **No magic numbers.** Every numeric constant must be a
   named `const` in the appropriate types interface. Never
   write `syscall_num = 1` — write `syscall_num = SC_PRINT_INT`.
   Never write `bits[32]` — write `word`. Never write `127` —
   write `BIAS`. If a named constant doesn't exist, create it.
8. **Use `#[ g -> S ]` for conditional skip.** When the else
   branch is `skip`, use the simple-if form instead of a full
   selection with `[] else -> skip`.
9. **The interpreter is a compiled M3 binary.** It is NOT a
   standalone Scheme script. All of Modula-3 is available
   via `SchemeStubs`. Need wall-clock time? Add
   `SchemeStubs("Time")` and call `Time.Now()`. Need random
   numbers? `SchemeStubs("Random")`. Do NOT reimplement M3
   functionality in pure Scheme. See AGENTS.md for details.

10. **Semantic errors are FATAL. No exceptions.** If the compiler,
    elaborator, or interpreter detects a semantic violation — type
    mismatch, duplicate override, undeclared variable, invalid
    guard overlap, anything — it STOPS and REJECTS the program.
    No warnings that continue. No "ignoring" and carrying on.
    No guessing what the programmer meant. No invented workarounds.
    If the semantics is wrong, the tool prints an error and exits
    with a non-zero status. Every "warning" in the codebase that
    describes a semantic violation is a bug — it should be an error.
    This applies to ALL tools: cast3fe, cast3c, the elaborator,
    the interpreter, the synthesizer.

## Roadmap

`doc/roadmap-to-production.tex` — the master plan for getting
to production quality. Three phases: (1) consolidation — zero
warnings, clean tests, accessor discipline; (2) completeness —
eval unification, open arrays, multi-package builds, new-design
test; (3) production — synthesis, acceptance tests, user guide.
All current agent work traces to items in this plan.

## What This Project Is

- **CAST-3**: Structural hardware description language with Modula-3's module system (interfaces, modules, generics, qualified imports).
- **CHP-3**: Behavioral sub-language inside `chp {}` blocks — Hoare's CSP adapted by Martin for hardware (send, receive, probe, guarded selection, repetition).

### CRITICAL: CHP Repetition and Selection

```
*[ g -> S ]             do-loop (while): exits when g is false
*[ g -> S [] h -> T ]   do-loop with multiple guards: exits when all false
*[ S ]                  infinite repetition: repeats S forever (no exit)
[ g -> S ]              selection (if-fi): BLOCKS when no guard is true
[ g -> S [] h -> T ]    selection with multiple guards
```

**Reactive process** (standard hardware pattern):
```
*[ [ g -> S [] h -> T ] ]    repeat a selection forever
```
This is `*[ S ]` where S is a selection. It runs forever —
hardware doesn't exit. The selection blocks until a guard
becomes true (e.g., waiting for a channel probe). This is
correct and common for server processes, arbiters, etc.

**While-loop** (do-loop, exits when guard is false):
```
*[ a # b ->
    [ a > b -> a := a - b
    : b > a -> b := b - a
    ]
]
```
The guard goes on the `*[`, NOT inside a nested selection.

**THE COMMON BUG** (PERSISTENT — check all agent code):
Writing `*[ [ g -> S ] ]` when you MEAN `*[ g -> S ]`.
If the intent is a while-loop that exits when g is false,
the guard must be on the `*[`. A single-guard selection
inside `*[...]` will block (not exit) when the guard is false.

If the intent is a reactive process that waits for g to
become true again (e.g., via an external channel event),
then `*[ [ g -> S ] ]` is correct.

**Ask: does this process exit, or run forever?**
- Runs forever → `*[ [ g -> S ] ]` (reactive process)
- Exits when done → `*[ g -> S ]` (while-loop)

See FCSP manual (csp/doc/csp/csp.tex) lines 293-323.
- **CDB-3**: Contract database tracking refinement claims, evidence, and trust levels across the design.

## Directory Layout

```
cast3/
├── parse/src/          Parser (Modula-3, generates S-expression ASTs)
├── elaborate/src/      Elaborator + synthesis + extraction (Scheme, runs in mscheme)
├── interp/src/         Interpreter binary (Modula-3 + mscheme, SchemeStubs for FFI)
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

### Interpreter (cast3interp)

```sh
cd cast3/interp/src
env PATH="/Users/mika/cm3/install/bin:${PATH}" cm3 -override
```

Binary lands at `cast3/interp/ARM64_DARWIN/cast3interp`.

Usage:
```sh
cast3interp eval '(display (Time.Now)) (newline)'   # evaluate Scheme expression
cast3interp eval '(load "path/to/script.scm")'      # load and run a Scheme file
cast3interp repl                                      # interactive REPL
```

The interpreter is a compiled M3 binary with mscheme embedded.
`Time.Now`, `Fmt.Int`, and any other M3 interface exposed via
`SchemeStubs` in the m3makefile are callable from Scheme.

**Agents**: If you need a new M3 interface stubbed into the
interpreter (e.g., for `external procedure`), **STOP and ask
the supervisor**. You cannot rebuild this binary yourself.

### Lean Proofs

```sh
cd cast3/formal && lake build
```

Must complete with zero errors and zero `sorry` markers.

Mathlib is available (`require mathlib` in lakefile.lean). Use it.
`omega`, `fin_cases`, `Nat.mod_def`, `Rat` — don't reinvent
number theory. `import Mathlib.Tactic` gets most tactics.

**CRITICAL: Hand-written Lean is NOT correctness evidence.**
Only mechanically extracted Lean (from `.cast3` source via
`extract-lean.scm`) may be cited as proof of design correctness.
Hand-written Lean code is permitted for testing, prototyping
proof strategies, and developing the extraction infrastructure,
but it does NOT prove anything about the actual hardware design.
The design source is `.cast3` — if the Lean doesn't come from
the `.cast3`, it's a second source of truth that can diverge
(and has). Never claim a design is "verified" based on
hand-written Lean.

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
| Truncated div/mod | `/`, `%` | Don't confuse with `div`/`mod` (floored) |
| Floored div/mod | `div`, `mod` | Don't confuse with `/`/`%` (truncated) |
| Bitwise operators | `&`, `\|`, `^`, `~` | `and`, `or`, `xor`, `not` |
| Declarations | `var x : nat[8]` | `nat[8] x` |
| Record types | `record ... end` | `structure` or `struct` |
| Behavioral block | `chp { }` | `csp { }` |
| Type brackets | `nat[8]`, `bits[W]` | `nat(8)`, `bits(W)` |
| Field access | `x::field` | `x.field` |
| Qualified names | `Intf.Name` | `Intf::Name` |
| Guard arrow | `->` | `=>` |
| Comments | `(* nestable *)`, `//` | `/* */` |
| Module close | `begin end Name.` | just `end Name` |

## S-Expression Schema

All parser output and elaboration input/output must follow `cast3/contracts/sexp-schema.md` exactly. Key node names:

- Types: `nat-sugar-type`, `nat-type`, `bits-type`, `int-type`, `bool-type`, `record-type`, `enum-type`, `set-type`, `represents-type`
- Exprs: `add`, `sub`, `mul`, `div`, `mod`, `exp`, `eq`, `ne`, `lt`, `gt`, `le`, `ge`, `and`, `or`, `xor`, `lshift`, `rshift`, `neg`, `not`
- CHP: `seq`, `par`, `sel`, `loop`, `send`, `recv`, `assign`, `ghost-assign`, `var-decl`, `var-decl-init`, `skip`, `assert`, `print`
- Structural: `interface`, `module`, `generic-interface`, `generic-module`, `interface-inst`, `reveal`, `chan-decl`, `instance`, `elab-loop`, `elab-if`

## Agent Roles

| Agent | Responsibility | Branch |
|-------|---------------|--------|
| A | Elaborator, interpreter, multi-file | `cast3-agent-a` |
| B | Lean proofs, extraction, refinement | `cast3-agent-b` |
| C | Parser, grammar, language surface | `cast3-agent-c` |
| D | Synthesis, marked-graph, RTL emission | `cast3-agent-d` |

## Agent Queue System

Agents A-D run in tmux sessions on the `cast3dev` user account.
They are managed by scripts in `cast3/scripts/`:

### Starting/Stopping Agents

```sh
bash cast3/scripts/tmux-agents.sh start   # create sessions, launch claude
bash cast3/scripts/tmux-agents.sh stop    # kill all sessions
bash cast3/scripts/tmux-agents.sh status  # show what each is doing
```

Tmux socket is at `/private/tmp/tmux-501/manager`. To attach:
```sh
tmux -S /private/tmp/tmux-501/manager attach -t agent-a
```
Detach with `Ctrl-b d`.

### Queue Runner + Agent Watcher

Two background scripts must be running. Start both:

```sh
MODE=2 bash cast3/scripts/queue-runner.sh &   # dispatches tasks, hourly status pings
bash cast3/scripts/agent-watcher.sh &         # notifies supervisor on task completion
```

The queue runner sends hourly status to the `supervisor` tmux
session. The message template is in `cast3/scripts/queue-runner-message.conf`
(edit `%STATUS%` placeholder to customize). The agent watcher
sends `[[[agent X finished]]]` within 15 seconds of any agent
completing a task.

**TMPDIR matters:** The queue runner uses `$TMPDIR` for its mode
and queue files. On macOS, `$TMPDIR` is `/var/folders/.../T/`,
NOT `/tmp/`. Always use `${TMPDIR:-/tmp}` when reading/writing
mode or queue files from the shell.

Change mode at runtime:
```sh
echo 4 > "${TMPDIR:-/tmp}/cast3-queue-mode"   # full parallel (all 4)
echo 2 > "${TMPDIR:-/tmp}/cast3-queue-mode"   # max 2 concurrent
echo 1 > "${TMPDIR:-/tmp}/cast3-queue-mode"   # serial (one at a time)
```

Check status:
```sh
bash cast3/scripts/queue-status.sh
```

After restarting agents (`tmux-agents.sh stop/start`), you must
also restart both background scripts — they don't survive agent
restarts.

### Enqueuing Tasks

Write a prompt file (plain text), then enqueue it:

```sh
bash cast3/scripts/enqueue-agent.sh a /tmp/prompt-task.txt
bash cast3/scripts/enqueue-agent.sh b /tmp/prompt-task.txt
```

Tasks queue serially per agent. The queue runner dispatches
when the agent is idle. To run tasks in parallel, put them
on different agents.

### Prompt File Format

Plain text. The agent receives the full text as its prompt.
Include:
- "FIRST: merge origin/csp-decomposition." at the top
- Clear task description
- What files to modify
- Verification steps
- "Commit with 'cast3:'."

Dependencies between prompts:
```
# DEPENDS: /tmp/prompt-foo.txt
```
Queue runner won't dispatch until dependencies are drained.

### Important Rules

- Do NOT send prompts directly to agent tmux sessions.
  Use the queue runner. The doc agent is an exception —
  it is the user's agent, not the supervisor's.
- When an agent hits a rate limit, send "continue" to
  resume. Do NOT re-queue the task.
- Max 2 agents working simultaneously (mode 2) is the
  default. Mode 4 for bursts only.
- After an agent finishes, ALWAYS check tmux output
  (`tmux capture-pane -t agent-X -p | tail -30`) before
  trusting the result.

## Git Workflow

- Agents work on `cast3-agent-{a,b,c,d}` branches in `/Users/cast3dev/worktree-{a,b,c,d}/`.
- The supervisor merges to `csp-decomposition` (the main branch for this project).
- Before starting work: `git fetch origin && git merge origin/csp-decomposition`.
- Commit messages: start with `cast3:`, include `Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>`.

### Verify Before Merging — MANDATORY

Before merging ANY agent commit, the supervisor MUST verify the
work was actually done. Do NOT trust the agent's claim. Check:

1. Read the actual files that were supposedly changed.
2. Run the actual commands (`ls -l`, `find -type l`, `grep`, etc.)
   to confirm the claimed result.
3. If the agent says "symlinks removed" — check that there are no
   symlinks. If it says "tests pass" — run the tests.
4. If the agent wrote tests — read the expected output and verify
   it matches the CORRECT answer per the spec, not whatever the
   tool currently produces.

An agent that claims work is done when it isn't is worse than an
agent that reports failure. Merging unverified work creates a mess
that takes longer to fix than doing the work right in the first
place.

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

## Scheme Environment

All elaboration code runs in **mscheme** (the Modula-3 Scheme interpreter from `m3-scheme/`), not Guile or Chicken. Key differences: `mscheme` uses `call-with-input-file`, `display`, `newline`, `read`. The `cast3c` driver handles mscheme invocation automatically.

### mscheme User Manual

`cm3/m3-scheme/mscheme-doc/mscheme-user-manual.tex` — the full user manual covering the language, built-in procedures, M3 interop, and the sampling profiler.

### Sampling Profiler

mscheme has a built-in sampling profiler (manual Chapter "Sampling Profiler"). Usage:

```scheme
(sampling-profiler-reset)
(sampling-profiler-start)       ;; default 1ms interval
;; ... workload ...
(sampling-profiler-stop)
(sampling-profiler-report 20)   ;; top 20 procedures by sample count
```

Low overhead: one pointer write per procedure call when enabled, one boolean test when disabled. Background thread samples independently.

## SystemVerilog Conventions

Generated SV uses IEEE 1800-2017 synthesis subset: `always_ff`, `always_comb`, `logic` (not `reg`/`wire`). Files must parse with `svfe` (the SystemVerilog front-end in this repo).
