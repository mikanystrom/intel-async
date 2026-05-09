# Module Body Execution — Implementation Plan

## Current state

The parser grammar (cast3.y line 25) defines:

```
module: T_MODULE T_IDENT opt_exports ';' decl_list T_BEGIN T_END T_IDENT '.'
```

There is nothing between `T_BEGIN` and `T_END`. The module body
is empty by grammar definition. The LRM says module bodies
contain executable code. This is a missing feature.

Procedure definitions (line 290) already support bodies:

```
proc_def: T_PROCEDURE T_IDENT '(' formal_list ')' opt_return_type '='
          T_BEGIN func_body T_END T_IDENT ';'
```

`func_body` is the production that accepts executable statements.

## Changes required

### 1. Parser (cast3.y + cast3ParseExt.e)

Change the module production from:

```
module: T_MODULE T_IDENT opt_exports ';' decl_list T_BEGIN T_END T_IDENT '.'
```

To:

```
module: T_MODULE T_IDENT opt_exports ';' decl_list T_BEGIN func_body T_END T_IDENT '.'
```

Allow `func_body` (which already handles statements, selections,
loops, assignments, procedure calls) between BEGIN and END.

In cast3ParseExt.e, emit the body statements in the module
S-expression. Currently the module emits:

```
(module "Name" (exports "Name") DECLS...)
```

Change to:

```
(module "Name" (exports "Name") DECLS... (module-body STMTS...))
```

Where `(module-body ...)` contains the executable statements
from the `begin...end` block. If the body is empty
(BEGIN END with no statements), omit the module-body node.

### 2. Elaborator (elaborate.scm)

After processing declarations (const-def, type-def, func-def,
reveal, etc.), check for a `(module-body ...)` node. If present,
execute it via `interp-stmt` (the interpreter).

The execution environment includes:
- All const-defs and their evaluated values
- All type-defs
- All procedure definitions (callable)
- All imported interfaces

The execution happens AFTER all declarations are processed but
BEFORE the elaboration result is returned.

Per the re-initialization decision (lrm-delta-module-initialization.md),
the module body runs again at simulation startup. The elaborator's
run establishes the topology; the re-run establishes runtime state.

### 3. Interpreter (interp.scm)

No changes needed — `interp-stmt` already handles all CHP-3
statements. The elaborator just calls it with the right
environment.

Channel communication (send/recv/probe) must produce a fatal
error if attempted during elaboration — no processes are
running yet.

### 4. Compiler (codegen-m3.scm)

The codegen must emit the module body as M3 module initialization
code:

```modula3
MODULE Foo;
(* ... declarations ... *)
BEGIN
  (* module body statements, compiled to M3 *)
END Foo.
```

This is standard M3 module initialization. The M3 runtime
executes it at program startup in dependency order.

### 5. Expected sexp format

Update contracts/sexp-schema.md with the module-body node.

### 6. Tests

- Module with variable initialization:
  ```
  module Foo;
    var x : bits[8];
  begin
    x := 42
  end Foo.
  ```

- Module with loop initialization:
  ```
  module Bar;
    var table : array[0..3] of bits[8];
  begin
    var i : nat[0..3];
    begin
      i := 0;
      *[ i < 4 -> table[i] := i * i; i := i + 1 ]
    end
  end Bar.
  ```

- Module calling a procedure defined in the same module:
  ```
  module Baz;
    procedure init(-val : bits[8]) : bits[8] =
    begin init := val + 1 end init;
    var x : bits[8];
  begin
    x := init(41)
  end Baz.
  ```

- Negative: module body attempting channel send (must error).

## Execution order

1. Parse module → S-expression with module-body node
2. Elaborate: process declarations, then execute module-body
   via interp-stmt
3. Compile: emit module-body as M3 BEGIN..END initialization

## Dependencies

- Phase 2 (eval-expr unification) — DONE
- Shared accessors — DONE
- Interpreter bug fixes — DONE (36/36 pass)
- do-loop elaborator fix — DONE

No blocking dependencies. This can proceed now.
