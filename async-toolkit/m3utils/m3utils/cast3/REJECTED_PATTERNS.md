# Rejected Patterns

Patterns in this file have been deliberately removed from the
codebase. They MUST NOT be reintroduced. Every entry has a
commit hash where the removal happened and the reason.

Agents: read this file before writing code. If your change
reintroduces any of these patterns, your change is wrong.
Fix the source of the problem instead.

## Boolean-to-integer conversion (removed 8e2a00258)

Booleans are booleans. cspc has a native boolean type.
Do NOT convert `#t`/`#f` to `1`/`0` anywhere in the pipeline.
`b2i` and `i2b` are functions compiled by codegen-m3.scm as
`call-intrinsic` handlers. They are NOT lowering-pass rewrites.

```
REJECT: (boolean? expr) (if expr 1 0)
REJECT: (if (boolean? a) (set! a (if a 1 0)))
REJECT: ((eq? v 'true) 1) ((eq? v 'false) 0)
REJECT: b2i handled as identity in lowering pass
REJECT: i2b rewritten as (!= expr 0) in lowering pass
```

## Guard tag (removed 2e4c32294, #76)

The parser emits bare pairs `(COND BODY)` for guard clauses,
not `(guard COND BODY)`. Do NOT emit or consume `guard` tags.

```
REJECT: (list 'guard expr body)
REJECT: (eq? (car g) 'guard)
```

## Driver-side task/function inlining (removed d8549a6b5, #59)

cspc's `inline.scm` handles task inlining via `*the-func-tbl*`.
cspc's expression passes handle call lifting. Do NOT duplicate
this in the driver.

```
REJECT: cast3c-inline-func-calls
REJECT: cast3c-lift-func-calls
REJECT: *cast3c-proc-table* (for inlining — proc-tbl is for skeletons)
```

## MSCHEME_INTERPRETED=1 in build harness (removed e8904a562)

cspclib is rebuilt by verify-packages.sh. The interpreted-mode
workaround is never needed.

```
REJECT: MSCHEME_INTERPRETED=1 in cast3.tmpl or m3makefiles
```

## Smalltalk hex literals `16rFF` (never valid)

CHP-3 hex literals use `0xFF` (C-style). The `16r` prefix is
Smalltalk/Squeak syntax that was hallucinated by an agent and
propagated into 26 occurrences across tests and docs.

```
REJECT: 16rFF, 16rAAAA, 16r<anything>
CORRECT: 0xFF, 0xAAAA, 0x<anything>
```

## Adapter (deleted e8904a562, #61)

The adapter (`cast3c-adapter.scm`) is deleted. All CHP-3
lowering goes through `cast3c-lower.scm`. Do NOT recreate
adapter translation layers.

```
REJECT: cast3c-convert-stmt
REJECT: cast3c-convert-expr
REJECT: cast3c-convert-type
REJECT: cast3c-adapter.scm
```
