# Investigation: Nested While+Selection Codegen Failures (#56)

## Representative Test Cases

### Test 1: while-gcd (while-loop with nested deterministic selection)

```cast3
*[ a # b ->
    [ a > b -> a := a - b
    [] b > a -> b := b - a ]
]
```

**Error:**
```
visit-expr : unknown keyword guard :
  (guard (!= (id a) (id b))
    (if (guard (> (id a) (id b)) (assign (id a) (- (id a) (id b))))
        (guard (> (id b) (id a)) (assign (id b) (- (id b) (id a))))))
```

### Test 2: sel-in-while (selection inside while body with trailing stmt)

```cast3
*[ x > 0 ->
    [ x > 3 -> sum := sum + 10
    [] x <= 3 -> sum := sum + 1 ];
    x := x - 1
]
```

**Error:**
```
visit-expr : unknown keyword guard :
  (guard (> (id x) 0)
    (sequence (if ...) (assign (id x) (- (id x) 1))))
```

### Test 3: while-nested (nested while loops)

```cast3
*[ i > 0 ->
    j := i;
    *[ j > 0 -> sum := sum + 1; j := j - 1 ];
    i := i - 1
]
```

**Error:**
```
visit-expr : unknown keyword guard :
  (guard (> (id i) 0)
    (sequence (assign ...) (do ...) (assign ...)))
```

## Root Cause Identification

### Location: `cast3c-adapter.scm` line 1166-1179

```scheme
((memq (car stmt) '(loop do nondet-do))
 (let ((body (cast3c-convert-stmt (cadr stmt))))
   (cond
     ((eq? body 'skip) 'skip)
     ((and (pair? body) (eq? (car body) 'if))
      (cons 'do (cdr body)))
     (else (list 'do (list #t body))))))
```

### The bug

`(cadr stmt)` is a `(guard COND BODY)` node. The handler passes it
to `cast3c-convert-stmt`, which has NO case for the `'guard` tag.
It falls through to the default handler (line ~1442):

```scheme
(else
 (display "cast3c warning: unknown statement node '")
 (display (car stmt)) (display "'") (newline)
 (list 'eval (cast3c-convert-expr stmt)))
```

This wraps the guard in `(eval (convert-expr ...))`. Then
`convert-expr` can't handle `guard` either → the cspc visitor
crashes: `"visit-expr : unknown keyword guard"`.

### Format mismatch

Parser (`cast3fe`) produces:
```scheme
(do (guard COND BODY))        ;; tagged triple
```

cspc expects:
```scheme
(do (COND BODY))              ;; bare pair, no tag
```

The `(guard COND BODY)` → `(COND BODY)` stripping is done by
`cast3c-convert-guard` (line 1576), but the `do`/`loop` handler
never calls it. It calls `cast3c-convert-stmt` on the guard node
instead.

### Why simple while-loops pass

Tests like `while-basic` (`*[ x > 0 -> x := x - 1 ]`) PASS because
the elaborator's `cast3-to-csp.scm` pre-converts the simple pattern
to cspc format before the adapter sees it. Only when the elaborator
passes through the raw parser format (nested selections, nested
loops) does the adapter's `do` handler get hit with `guard` nodes.

## FCSP Comparison

FCSP does NOT have this issue. Its parser directly produces cspc
format:

```scheme
;; From csp/src/tests/select_q0.scm:
(do ((> (id x) 10_0) (sequence ...)))
```

Bare pairs — no `guard` tag. The FCSP parser (`cspparse`) converts
to cspc format during parsing. CHP-3's parser (`cast3fe`) emits a
more general AST with tagged `guard` nodes.

## Is this related to blocking pass or cast3c-add-else-to-local-ifs?

No. The error occurs BEFORE the blocking pass (which runs after
the adapter). The crash is in `prepostvisit-stmt` (visit.scm) when
cspc's first pass tries to walk the malformed AST that contains
`guard` nodes in expression position.

The deleted `cast3c-add-else-to-local-ifs` was about adding else
arms to local-only selections — a semantic issue, not a format
issue. This bug is purely a format conversion failure.

## Proposed Fix

### Option A: Fix the do/loop handler (recommended)

Replace lines 1166-1179 in `cast3c-adapter.scm`:

```scheme
((memq (car stmt) '(loop do nondet-do))
 (let ((children (cdr stmt)))
   (cond
     ;; Empty: no body → skip
     ((null? children) 'skip)
     ;; Children are guard nodes: convert each to bare pairs
     ((and (pair? (car children))
           (eq? (car (car children)) 'guard))
      (let ((converted (map cast3c-convert-guard children)))
        (cons 'do converted)))
     ;; Single child that's not a guard: infinite loop
     (else
      (let ((body (cast3c-convert-stmt (car children))))
        (cond
          ((eq? body 'skip) 'skip)
          ((and (pair? body) (eq? (car body) 'if))
           (cons 'do (cdr body)))
          (else (list 'do (list #t body)))))))))
```

This detects `guard`-tagged children of `do` and calls
`cast3c-convert-guard` on each (which strips the tag, converts
condition via `convert-expr`, and body via `convert-stmt`).

### Functions involved

1. `cast3c-convert-stmt` (cast3c-adapter.scm:1048) — the `do`/`loop`
   case at line 1166
2. `cast3c-convert-guard` (cast3c-adapter.scm:1576) — already
   correct, just needs to be called

### Impact

This fix would unblock ~60 tests:
- All `while-*` tests with nested selection
- All `do-multi-*` tests (multi-guard do-loops)
- All `sel-in-while`, `while-in-while` nesting tests
- All `while-gcd`, `while-fibonacci`, etc. algorithmic tests

No changes needed to cspc itself — the issue is purely in the
CHP-3 → cspc adapter format conversion.
