# Task: Replace Interpreter Alist Environment with Hash Tables

April 26, 2026

## Problem

The CHP-3 interpreter (`cast3/elaborate/src/interp.scm`) represents
variable environments as association lists (alists). MipsSeq has
~100 bindings. Every `env-lookup` is O(n) — a linear scan through
the alist via `assoc`. A hash-table cache attempts to hide this,
but `env-set` (used by every `var-decl`) invalidates the entire
cache, so inside loops the cache is useless.

Result: 47% of interpretation time is spent in `assoc` and its
helpers (`car`, `=`, `pair?`). MipsSeq interprets ~70 instructions
per second. Programs with >100 loop iterations time out.

## Goal

Replace the alist environment with hash tables. All variable
lookups become O(1). The per-lookup cache (`*env-cache*`) becomes
unnecessary and can be removed.

## Current Design (what to replace)

The environment is a list of `(name . value)` pairs:

```scheme
;; env-set: prepend new binding, invalidate cache
(define (env-set env name val)
  (env-cache-invalidate!)
  (cons (cons name val) env))

;; env-update!: mutate existing pair in place
(define (env-update! env name val)
  (let ((pair (assoc name env)))       ; O(n)
    (set-cdr! pair val)))

;; env-lookup: cache check, then assoc fallback
(define (env-lookup env name)
  (if (eq? env *env-cache-env*)
      ... cache hit (O(1)) ...
      (env-lookup-slow env name)))     ; O(n)

;; env-scope-marker / env-pop-to-marker: use (length env), O(n)
```

Scope management uses `(length env)` as a marker, and pops by
dropping alist cells — also O(n).

Ref-cells (for VAR parameters) wrap a pointer to the caller's
alist pair. `env-lookup` and `env-update!` dereference transparently.

## New Design

### Data Structure

A stack of hash tables, one per scope:

```scheme
(define (env-empty)
  (list (make-string-hash-table 64)))

(define (env-push-scope env)
  (cons (make-string-hash-table 16) env))

(define (env-pop-scope env)
  (cdr env))
```

The environment is a list of hash tables `(innermost ... outermost)`.

### env-set (new binding in current scope)

```scheme
(define (env-set env name val)
  ((car env) 'update-entry! name val)
  env)
```

No list consing. No cache invalidation. O(1).

Note: `env-set` currently returns a new environment (consing onto
the alist). The new version mutates the top hash table and returns
the same `env` object. Call sites that do `(let ((e2 (env-set e1 ...)))`
will still work — `e2` is `e1`. But this means `env-set` is now
destructive. Review all call sites to confirm none depend on the
old environment being preserved after `env-set`.

### env-lookup

```scheme
(define (env-lookup env name)
  (let loop ((scopes env))
    (if (null? scopes)
        (error (string-append "Undefined variable: " name))
        (let ((val ((car scopes) 'retrieve name)))
          (if (eq? val '*hash-table-search-failed*)
              (loop (cdr scopes))
              (if (ref-cell? val) (ref-cell-read val) val))))))
```

Walks the scope stack. Typically hits on the first or second scope.
Worst case is number-of-scopes, not number-of-bindings.

### env-update! (mutate existing binding)

```scheme
(define (env-update! env name val)
  (let loop ((scopes env))
    (if (null? scopes)
        (error (string-append "Undefined variable for update: " name))
        (let ((cur ((car scopes) 'retrieve name)))
          (if (eq? cur '*hash-table-search-failed*)
              (loop (cdr scopes))
              (if (ref-cell? cur)
                  (ref-cell-write! cur val)
                  ((car scopes) 'update-entry! name val)))))))
```

### Scope management

```scheme
(define (env-scope-marker env)
  env)     ; just return the current scope stack

(define (env-pop-to-marker env marker)
  marker)  ; restore to saved scope stack
```

O(1). The intermediate hash tables become garbage.

### var-decl in loops

With the alist, `var-decl` inside a loop body consed a new pair
every iteration and invalidated the cache. With hash tables,
`env-set` overwrites the existing entry in the top scope's hash
table. No allocation, no invalidation. The loop problem vanishes.

### Ref-cells

No change to ref-cell semantics. A ref-cell is still
`(ref-cell caller-pair)`, but `caller-pair` is now a name
looked up in the caller's scope rather than a pointer to an
alist cons cell. Ref-cell write-through needs adjustment:
instead of `(set-cdr! pair val)`, it must do
`(env-update! caller-env name val)`. This means ref-cells
need to capture the caller's env and variable name, not an
alist pair:

```scheme
(define (make-ref-cell caller-env caller-name)
  (list 'ref-cell caller-env caller-name))

(define (ref-cell-read rc)
  (env-lookup (cadr rc) (caddr rc)))

(define (ref-cell-write! rc val)
  (env-update! (cadr rc) (caddr rc) val))
```

### Delete the cache

Remove `*env-cache*`, `*env-cache-env*`, `env-cache-invalidate!`,
`env-lookup-slow`. All of this machinery is no longer needed.

## Call Sites to Review

Grep for these in `interp.scm`:

- `env-set` — ~40 call sites. Confirm none depend on the old
  env being a distinct object after env-set.
- `env-scope-marker` / `env-pop-to-marker` — ~15 call sites.
  Change to save/restore the scope stack reference.
- `env-update!` — ~10 call sites. Signature unchanged.
- `env-lookup` — ~15 call sites. Signature unchanged.
- `make-ref-cell` — ~6 call sites. Change to pass `(env, name)`
  instead of an alist pair.
- `*proc-table*` — separate alist, not part of the environment.
  Consider converting to hash table too (same pattern, ~20 procs).

## Verification

1. All existing interpreter tests pass (119/119 via
   `run-interp-tests.sh`)
2. MipsSeq trivial.hex → 42
3. MipsSeq bench5 → correct output, measurably faster
4. No changes to any .cast3 design files

## Risk

- `env-set` becoming destructive could break code that saves an
  environment before a selection branch and restores it after.
  The scope-marker mechanism handles this (push/pop scope), but
  audit carefully.
- `*proc-table*` is a separate alist — don't accidentally mix it
  up with the environment refactor.

## Not In Scope

- Elaboration caching (separate task, saves 1s startup)
- Short-circuit det-sel (separate optimization)
- Precompiled function bodies (separate, large effort)
- Any changes to .cast3 source files
