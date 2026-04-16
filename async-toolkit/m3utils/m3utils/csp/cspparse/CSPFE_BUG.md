# cspfe bug: function parameter format mismatch with cspc

## Summary

`cspfe --scm` wraps function formal parameters in `(var1 ...)`, but
cspc's `convert-declarator` (in `convert.scm`) expects bare `(decl ...)`
or `(decl1 ...)` entries.  This causes a crash when compiling any CSP
program that defines functions.

## Reproducer

Any `.csp` file with a function definition triggers this.  Minimal example:

```csp
function f(int -x) : int = ( f = x + 1 );
f(3)
```

```sh
cspfe --scm minimal.csp > minimal.scm
cspc -scm -e '(load "setup.scm") (loaddata! "minimal.scm") (compile!)'
```

The actual failure was found with `mips/mips_seq.csp` which defines
several functions (sign_ext16, exec_rtype, etc.).

## Error message

```
ERROR: Caught Scheme.E : "convert-declarator : dont know declarator : "
  (var1 (decl1 (id x) (integer #f #f () ()) in))
```

## Root cause

In `functions.scm` line 22-23:

```scheme
(map convert-declarator
     (apply append (caddr func)))
```

This flattens the parameter group list and calls `convert-declarator`
on each entry.

**cspfe** produces parameter groups containing `(var1 (decl1 ...))`:

```scheme
(function sign_ext16
  (((var1 (decl1 (id x) (integer #f #f () ()) in))))
  (integer #f #f () ())
  (sequence ...))
```

After `(apply append ...)`, the entries are `(var1 (decl1 ...))`.

**cspc expects** parameter groups containing bare `(decl ...)`:

```scheme
(function sign_ext16
  (((decl (id x) (integer #f #f () ()) in ())))
  (integer #f #f () ())
  (sequence ...))
```

After `(apply append ...)`, the entries are `(decl ...)`, which
`convert-declarator` handles (line 388 of `convert.scm`).

## Two differences

1. **Wrapper**: cspfe emits `(var1 (decl1 ...))` instead of bare
   `(decl ...)`.  The `var1` wrapper is appropriate for variable
   declarations in statement context, but function parameters are
   not statements -- they should be bare declarators.

2. **Tag**: cspfe uses `decl1` instead of `decl`.  `convert-declarator`
   already handles both (lines 388 and 401 of `convert.scm`), so this
   is not the problem -- the `var1` wrapper is.

## Fix

In `cspfe`, when emitting function formal parameter declarations,
emit `(decl ...)` (or `(decl1 ...`) directly, without the `(var1 ...)`
wrapper.  The format should be:

```
(decl (id NAME) TYPE MODE INITIAL)
```

or equivalently:

```
(decl1 (id NAME) TYPE MODE)
```

where MODE is `in`, `out`, `inout`, or `none`, matching what the
existing `convert-declarator` and `convert-dir` functions expect.

## Affected files

- `cspparse/src/` -- cspfe source (the parser that needs fixing)
- `src/convert.scm:384` -- `convert-declarator` (works correctly,
  just doesn't handle the `var1` wrapper)
- `src/functions.scm:22` -- where the crash occurs

## Workaround

None practical.  Any CSP program with functions cannot be compiled
through the cspfe + cspc pipeline until this is fixed.
