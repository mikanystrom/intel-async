# Task 1 — cspfe function-param / struct-field declarator fix

**Status:** code written, uncommitted, not yet tested end-to-end.
**Branch:** `csp-decomposition`.

## Bug

cspfe emits function formal parameters and struct fields as
`(var1 (decl1 ...))`, but cspc's `convert-declarator`
(`src/convert.scm:384`) expects bare `(decl (id N) T D INIT)`.
Any CSP program with a function definition crashes through the
cspfe+cspc pipeline:

```
ERROR: Caught Scheme.E : "convert-declarator : dont know declarator : "
  (var1 (decl1 (id x) (integer #f #f () ()) in))
```

Full bug writeup: `cspparse/CSPFE_BUG.md`.

## Fix (already written, dirty in working tree)

- `cspparse/src/csp.y` — added a parallel `bare_declarator` tree
  (`opt_bare_decl_list`, `bare_declaration_list`, `bare_declaration`,
  `bare_declarator_list`, `bare_declarator`) used by `function_decl`
  and `structure_decl`. Statement-context var decls still use the
  old tree (they legitimately need `(var1 (decl1 ...))`).
- `cspparse/src/cspParseExt.e` — implementation of the new tree,
  emitting canonical `(decl (id N) T D INIT)` with `()` for
  missing initializer. Deleted the old `RewriteFieldDecls` text
  post-processor (~89 lines) — `structure_decl` no longer needs it.

## Test vehicle

`mips/mips_seq.csp` (new, 17 KB) — sequential MIPS spec with
`sign_ext16`, `exec_rtype`, etc. This is the file that exposed
the bug.

## TODO to finish

1. Rebuild cspfe:
   ```
   cd cspparse/src
   env PATH="/Users/mika/cm3/install/bin:${PATH}" cm3 -override
   ```
   (Remember the parserlib rebuild order if kyacc/kext sources
   changed — they didn't here, only the `.y`/`.e` files, so just
   cspfe should be enough.)
2. Run on a minimal reproducer first:
   ```csp
   function f(int -x) : int = ( f = x + 1 );
   f(3)
   ```
   Confirm cspfe output has bare `(decl ...)` for params, no
   `(var1 (decl1 ...))` wrapper.
3. Run on `mips/mips_seq.csp`, pipe through cspc, confirm it
   compiles.
4. Check that existing tests still pass — statement-context var
   decls should be untouched. Particularly the dining philosophers
   `.scm` outputs in `src/tests/sys/` (though those are committed
   historical outputs, not a regression harness).
5. Commit. Style: short lowercase summary matching recent
   decomposition-plan commits.

## Files

- `cspparse/src/csp.y` (modified, +27 -4)
- `cspparse/src/cspParseExt.e` (modified, +34 -91)
- `cspparse/CSPFE_BUG.md` (new, untracked — commit alongside fix
  or delete; it's a diagnostic that becomes obsolete once fixed)
- `mips/mips_seq.csp` (new, untracked — test input, commit)
