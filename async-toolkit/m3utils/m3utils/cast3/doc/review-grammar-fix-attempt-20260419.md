# Grammar Fix Attempt: Manual Compliance

Date: April 19, 2026.
Agent: B.

## Task

Fix grammar to match manual on four settled issues:
1. Remove module_extends (manual says "No extends/replace")
2. Add bare `channel` keyword (manual says channels are untyped)
3. Parameterized exports (manual shows `exports Name(args)`)
4. Remove module parameter productions (manual says "Modules have no parameter list")

## Outcome: BLOCKED

**The parser cannot be rebuilt from source.** This blocks all
grammar changes.

## Root Cause

The grammar (.y) was simplified (qualified_name reduced from
5 alternatives to 2) by a previous commit, but the semantic
actions (.e) were NOT updated to match. The pre-existing binary
works because it was compiled from the old (compatible) pair.

### Specific mismatch

.y has:
```
qualified_name:
  plain      T_IDENT
  qualified  T_IDENT '.' T_IDENT
```

.e has:
```
qualified_name:
  plain        (OK — matches)
  qualified    (has cnt logic for old recursive form)
  instantiated (STALE — no .y production)
  array_access (STALE — no .y production)
  bitrange_access (STALE — no .y production)
```

The `kext` tool (keyword extractor from parserlib) fails on the
stale `instantiated` production: "parameter out of range: $1".

### What I attempted

1. **Removed stale .e productions** → kext passes
2. **Removed module_extends, module params from .y** → OK
3. **Added channel_bare to .y/.e** → OK
4. **Renamed .e production names to match .y** (instance →
   instance_simple, qname_action → lval_action) → kext passes
5. **Build succeeded** (0 M3 errors)

But then: the simplified qualified_name (only plain + qualified)
cannot handle `Foo.bar(x)` in expression or statement context.
The LL parser commits to `lvalue` which consumes `Foo.bar`,
then cannot match the `(x)` that follows. The old grammar
handled this via `qualified_name:instantiated` which consumed
`Foo.bar(x)` as a single qualified_name.

6. **Restored full recursive qualified_name** → but the LL parser's
   left-recursion handling only extends one level. `Foo` extends
   to `Foo.bar` but `Foo.bar` does NOT extend to `Foo.bar(x)`.
   Result: 51 test regressions.

### Why the old binary works

The old binary was compiled from a version where:
- qualified_name had all 5 alternatives (plain, qualified,
  instantiated, array_access, bitrange_access)
- These were handled by the recursiveparse tool's left-recursion
  mechanism which extends through all levels
- The .y and .e were synchronized

The current .y was simplified WITHOUT rebuilding the parser
(the old binary was kept). This means the grammar files on disk
do NOT match the running parser binary.

## Prerequisite: Fix the .y/.e Mismatch

Before any of the four manual-compliance changes can be made,
the .y and .e must be resynchronized so that `cm3 -override`
in `cast3/parse/src/` produces a working parser that passes
all existing tests.

This requires:
1. Restore the full recursive qualified_name in .y (5 alternatives)
2. Keep the .e actions for all 5 alternatives (they already exist)
3. Verify that the recursiveparse tool's left-recursion handling
   works for multi-level extension (plain → qualified → instantiated)
4. Run all tests to confirm zero regressions vs the old binary

This is Agent C's domain (parser, grammar, language surface).

## What Would Have Changed

If the rebuild had worked, the four changes would have been:

### 1. module_extends (REMOVE)
Remove from .y line 27. All 18 test files using extends already
have `.expected-error` files.

### 2. channel_bare (ADD)
Add `channel_bare: T_CHANNEL` to type_expr in .y, and
`channel_bare { $$.val := "(channel-type)" }` to .e. Purely
additive, no conflicts.

### 3. Parameterized exports (ADD)
Add `export_item: plain | parameterized` production with
`parameterized: qualified_name '(' actual_list ')'`. The .e
would emit `(instantiated "Name" (actuals ...))`.

### 4. Module parameters (REMOVE)
Remove `implicit_generic_mod`, `implicit_generic_mod_nb`,
`implicit_generic_mod_exp`, `implicit_generic_mod_exp_nb`
from .y lines 21-24.
