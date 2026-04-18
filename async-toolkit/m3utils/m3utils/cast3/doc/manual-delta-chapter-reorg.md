# Manual Delta: Chapter Reorganization

Date: April 18, 2026.

The "CHP Statements" chapter currently presents all statements
as CHP-only.  In fact, most statements are shared between CAST
(elaboration) and CHP (execution).  The manual should be
restructured into four sections reflecting the four sublanguages.

---

## The Four Sublanguages

### 1. Statements (shared — works everywhere)

These constructs are legal in CAST elaboration code, CHP process
bodies, procedures, tasks, module `begin...end` initialization,
and subcells (where applicable).  There is one language for
computation; the context determines when it runs.

- Assignment: `:=`, compound (`+=`, `-=`, etc.), `++`, `--`
- Sequential composition: `;`
- Parallel composition: `,`
- Deterministic selection: `[ g1 -> S1 [] g2 -> S2 ]`
- Nondeterministic selection: `[ g1 -> S1 : g2 -> S2 ]`
- Repetition: `*[ ... ]`
- Simple if: `#[ g -> S ]`
- Wait: `[G]`
- Counted loops: `<i:N:S>` (sequential), `<,i:N:S>` (parallel)
- Skip
- Abort
- Assert (one-arg and two-arg)
- Print
- Blocks: `var...begin...end` with any mix of var, type,
  const, procedure declarations before `begin`
- Variable declarations (including at point of use in loops)
- Type declarations
- Const declarations
- Procedure and task declarations (nested, with closures)
- Procedure and task calls
- Ghost variable declarations and ghost assignments
- Reduce expressions: `<+`, `<*`, `<&`, `<|`, `<^`

All expressions are also shared.

### 2. Channel Operations (CHP-only)

These require ports, which exist only at execution time inside
process bodies (CHP) or task bodies.  They are not available
at elaboration time.

- Send: `C ! expr`
- Receive: `C ? lvalue`
- Receive-discard: `C ?` (no target, for nil channels or discarding)
- Receive-expression: `C?` (postfix, returns value)
- Probe: `#C` (true if communication would not block)
- Peek: `C#?` (non-destructive read)

These are the ONLY constructs that distinguish CHP from CAST.
Everything else is the same language.

### 3. Subcells (structural wiring)

A subcells block is a structural description of how processes
and channels are connected.  It runs at elaboration time but
is not general-purpose CAST code — it is a wiring language
with its own restricted set of constructs.

- Channel creation: `var c := new(channel)` with optional
  `slack N`
- Process instantiation: `var inst := new Module.T(ports)`
- Port bindings: positional and named (`L => c1, R => c2`)
- Elaboration-time loops: `<i:N: ... >` for parameterized
  wiring
- Elaboration-time conditionals: `[ guard -> ... ]`
- Channel aliasing

General statements (assignment, procedure calls, etc.) are
NOT legal inside subcells.  It is a wiring-only language.

### 4. Surrounding CAST (module system)

These are top-level constructs that define the structure of a
program.  They are not statements — they are declarations and
directives that organize code into interfaces and modules.

- Interface declarations
- Module declarations
- `exports` clause
- `reveal` statements (definitive and partial)
- `import` statements (qualified, selective, with renaming)
- Generic parameter lists
- Generic instantiation (`interface Foo = Bar(8);`)
- Opaque type declarations (`type T <: process(...)`)
- `represents` / encoding declarations
- `external` procedure / task
- Process type declarations (with port signatures)
- `begin...end` module initialization body

---

## Impact on Manual Structure

### Current structure:
- Chapter 11: Process Bodies (subcells mixed in)
- Chapter 12: CHP Statements (everything lumped together)
- Chapter 13: Expressions

### Proposed structure:
- Chapter N: Statements (shared language)
  - All statement forms, control flow, declarations, blocks
  - Note: these work in CAST, CHP, procedures, tasks, and
    module initialization
- Chapter N+1: Expressions (shared — already a separate chapter)
- Chapter N+2: Channel Operations (CHP-only)
  - Send, receive, probe, peek, receive-expression
  - Note: only legal inside process bodies and task bodies
- Chapter N+3: Subcells (structural wiring)
  - Channel creation, process instantiation, port bindings
  - Elaboration-time loops and conditionals for wiring
  - Note: a wiring-only sublanguage, not general computation
- Chapters on interfaces, modules, generics, imports remain
  as they are (surrounding CAST)

### What moves where:
- Assignment, selection, repetition, loops, skip, abort,
  assert, print, blocks, ghost → Statements (shared)
- Send, receive, probe, peek → Channel Operations (CHP-only)
- Subcells, channel decl, instance decl, port bindings →
  Subcells (structural wiring)
- Everything else stays in its current chapter

### Key editorial point:
The shared Statements chapter must NOT say "CHP" everywhere.
These are statements.  They work at elaboration time and at
execution time.  The only thing that makes CHP special is
channel operations.

### Elaboration-time abort/assert:
Abort or assert failure during elaboration (in module
`begin...end` bodies, `const` evaluation, or procedure
evaluation at elaboration time) causes elaboration to fail.
Execution does not occur.  This should be noted in the
Elaboration chapter (Chapter 2) and in the abort/assert
descriptions.

### Current chapter that needs restructuring:
Chapter 12 "CHP Statements" (line 1782) currently contains
all statement forms.  Its opening line says "CHP-3 statements
appear inside chp{} blocks" which is wrong — most of these
statements also work in elaboration contexts.

The chapter should be renamed to "Statements" and the opening
should say these constructs are shared between CAST and CHP.
Channel operations (send, receive, probe, peek — currently in
sections 12.3, 13.8, 13.9, 13.10, 13.11) should be pulled
into a new "Channel Operations" chapter.

Subcells content (currently §11.4) should become its own
chapter.
