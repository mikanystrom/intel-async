# Scheme Paren Scan — All Recently-Touched .scm Files

Date: April 16, 2026.
Agent: A.
Tool: `cast3/scripts/check-scm-parens.sh`

## Scan scope

All `.scm` files added or modified since April 14, 2026 (start of
the cast3c effort), identified by:

```
git log --since="2026-04-14" --name-only --pretty=format: --diff-filter=AM \
    | grep '\.scm$' | sort -u
```

## Results

| Metric | Count |
|--------|------:|
| Files touched since April 14 | 100 |
| Files still present (not deleted) | 92 |
| **BALANCED** | **91** |
| **UNBALANCED** | **1** |

## UNBALANCED file

```
UNBALANCED -3 cast3/elaborate/src/elaborate.scm
  (extra 3 closing parens; first extra on line 218)
```

### Context

Lines 214–218 of `elaborate.scm`:

```scheme
        (call-with-input-file tmp-path (lambda (p) (read p)))
        (begin
          (elab-error (string-append
            "Semantic error: parse failed for imported file '" path "'.")))
          #f))))
```

Line 217 ends with `"'.")))` — three closing parens after the
string literal.  The structure expects:
- `)` to close `string-append`
- `)` to close `elab-error`

That's 2 closing parens; the third is an extra.  Lines 217–218
together have 6 closing parens total (`)))` + `))))`) but the
surrounding context only opens 3 pairs (the `begin`, `elab-error`,
and `string-append`).  The net excess is 3 closing parens.

### Introducing commit

```
6dcaa2214  cast3: fix 3 multi-file elaboration bugs — generics, strap display, parse-error reporting
```

The commit replaced a `(display ...)` call with `(elab-error ...)`
but added an extra `)` after the string, creating the imbalance.

### Impact

mscheme silently ignores the extra parens with:

```
WARNING: **** Extra ) ignored, cast3/elaborate/src/elaborate.scm, line 218
```

This warning appears during every elaboration run (visible in the
differential test battery and in manual elaborator invocations).
The elaborator still functions because mscheme's `Extra ) ignored`
behavior is permissive, but the warning is noise and the file is
technically malformed Scheme.

## Deleted files (8)

The following touched files no longer exist (deleted by cleanup
tasks) and were not scanned:

- `cast3/elaborate/src/cast3c-adapter.scm` (moved to cast3c/src/)
- `cast3/elaborate/src/cast3c-procedures.scm` (moved)
- `cast3/elaborate/src/cast3c-rangecheck.scm` (moved)
- `cast3/elaborate/src/cast3c-records.scm` (moved)
- `cast3/elaborate/src/cast3c-tasks.scm` (moved)
- `cast3/elaborate/src/cast3c-topology.scm` (moved)
- `cast3/elaborate/src/cast3c.scm` (moved)
- `cast3/elaborate/src/test-topology.scm` (moved)

## BALANCED files (91)

All 91 remaining files passed the paren check.  Categories:

| Directory | Files |
|-----------|------:|
| `cast3/cast3c/src/` | 7 |
| `cast3/cast3c/tests/` | 6 |
| `cast3/elaborate/src/` | 8 (incl. the 1 UNBALANCED) |
| `csp/cspclib/src/` (symlinks) | 39 |
| `csp/src/` | 14 |
| `csp/src/tests/` | 5 |
| `csp/tests/corpus/` | 13 |

## Recommendation

Fix the single UNBALANCED file (`elaborate.scm` line 217) by
removing one excess `)`.  This will also silence the
`WARNING: **** Extra ) ignored` noise from every elaboration run.
