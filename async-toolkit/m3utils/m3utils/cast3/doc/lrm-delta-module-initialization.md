# LRM Delta: Module Body Initialization Semantics

## Current LRM text

The manual describes module bodies with `begin...end` but does
not specify precisely when the body executes relative to
elaboration and process startup.

## Proposed semantics

Module bodies execute TWICE:

1. **At elaboration time:** the module body runs to establish
   the design topology.  Channel creation (`new(channel(...))`),
   process instantiation (`new(Proc.T(...))`), and parameter
   computation happen here.  The result is the elaborated design:
   a network of processes connected by channels with computed
   parameters.

2. **At simulation startup (re-initialization):** after
   elaboration completes and the topology is fixed, module bodies
   run AGAIN from scratch.  This establishes the runtime state:
   variable initial values, lookup tables, computed constants.
   This state is what the processes see when they begin executing.

The two runs execute the same code.  The first run determines
WHAT the design is (topology).  The second run determines the
INITIAL STATE of the design (variable values).

## Why re-initialization

Module body code may compute initial values using loops,
procedure calls, and complex expressions.  If the elaboration-
time state had to be carried into runtime, the implementation
would need to serialize arbitrary Scheme objects (including
GMP bigints with foreign pointers).  Re-initialization avoids
this: the code simply runs again.

Re-initialization is semantically correct because module body
code is deterministic.  Running it twice produces the same
result.  (If it has side effects on external state via FFI,
those side effects happen twice --- this is a known limitation;
see #100.)

## Execution order

At both elaboration and re-initialization time:

1. Imported modules initialize first (dependency order).
2. The module's `begin...end` body executes.
3. Module variables are now initialized.
4. Procedures defined in the module are now callable.
5. Processes defined in the module can now be started.

This matches Modula-3's module initialization order
(SRC-RR-52 Section 2.6.10).

## Compiler implications

The codegen emits the module body as M3 `MODULE ... BEGIN
  <initialization code> END <Name>.`  This is standard M3
module initialization.  The M3 runtime executes it at program
startup in dependency order.  No state serialization needed.

## Interpreter implications

The interpreter:
1. Runs module bodies during elaboration (topology discovery).
2. Resets the runtime environment.
3. Re-runs module bodies in dependency order (re-initialization).
4. Starts process execution.
