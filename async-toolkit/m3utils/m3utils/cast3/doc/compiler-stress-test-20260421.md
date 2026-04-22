# Compiler Stress Test — April 21, 2026

Ran cast3fe (parse) and cast3c-driver --elaborate on all 987
non-negative .cast3 files in `cast3/tests/` and `cast3/designs/`.

## Summary

| Stage | Pass | Fail | Total |
|-------|------|------|-------|
| Parse | 950 | 37 | 987 |
| Elaborate (of parsed) | 586 | 364 | 950 |

## Stage 1: Parse Results

**950/987 pass (96.2%)**

37 files fail to parse.  All are syntax errors from the LALR parser.

### Parse Error Categories

| Count | Error Pattern |
|-------|--------------|
| 6 | syntax error near `end` (cascading from expression parser bug) |
| 6 | syntax error near `?` (cond-expr in expression context) |
| 2 | syntax error near `print` (expression after `:=`) |
| 2 | syntax error near `begin` |
| 2 | syntax error near `assert` |
| 2 | syntax error near `*` (loop in expression context) |
| 2 | syntax error near `!` (send expression) |
| 2 | syntax error at end of input (missing closing syntax) |
| 13 | Other (one each: `type`, `true`, `process`, `procedure`, `nat`, `module`, `const`, `<<=`, `+=`, `&=`, `;`, etc.) |

Most parse failures fall into two categories:
1. **Expression parser bug** (documented in CONTRADICTIONS.md): expressions
   after `:=`, `!`, in guards are limited to primary/postfix.
2. **Deliberate error tests**: files like `missing_semi.cast3`,
   `missing_end.cast3` that test parser error reporting.

## Stage 2: Elaborate Results

**586/950 pass (61.7%)**

364 files fail elaboration.  Categorized by error type:

### Error Type Distribution

| Count | Category |
|-------|----------|
| 179 | Semantic error |
| 156 | Type error |
| 19 | Import error |
| 5 | Scheme crash |
| 2 | Range error |
| 1 | Direction error |
| 1 | Uncategorized |

### Top 10 Type Errors

| Count | Pattern |
|-------|---------|
| 46 | Cannot send `int` on port expecting `nat[lo..hi]` — subrange not contained |
| 42 | Sending `int` on port of type `bits[W]` would truncate |
| 11 | Cannot send `int` on port `Out` expecting `nat[lo..hi]` |
| 6 | Sending `int` on port `Out` of type `bits[W]` would truncate |
| 4 | Cannot send `int` on port `S` expecting `nat[lo..hi]` |
| 3 | Cannot assign `int` to `bool` — incompatible types |
| 3 | Cannot assign `bool` to `bits[W]` — incompatible types |
| 2 | `int` not compatible with port type `bool` |
| 2 | `bool` not compatible with port type `bits[W]` |
| 2 | Width mismatch on receive: `bits[W1]` vs `bits[W2]` |

**Analysis**: The dominant type error (88/156 = 56%) is integer literal
sends on bounded ports.  The elaborator rejects sending `int` (the
unbounded type of integer literals) on `nat[N]` or `bits[W]` ports.
This is technically correct (the subrange is not contained) but
practically too strict — integer literals 0..255 should be sendable
on `nat[8]` without explicit casts.

### Top 10 Semantic Errors

| Count | Pattern |
|-------|---------|
| 66 | Revealed process type missing port declared in interface |
| 36 | Undeclared identifier in expression |
| 17 | Module reveals type not declared in any exported interface |
| 7 | Interface used as value (interface parameter as value) |
| 6 | Undeclared identifier (standalone) |
| 5 | Ghost-only type used in non-ghost variable |
| 3 | Record type has no field |
| 3 | Interface not imported, cannot access |
| 3 | Cannot send on input port |
| 3 | Cannot receive on output port |

**Analysis**: The dominant semantic error (66/179 = 37%) is "missing
port" — the elaborator's port-completeness check rejects processes
whose reveal doesn't match the interface's port set exactly.  Many
test files declare a simple interface but the process body adds extra
ports or omits some.

### Import Errors (19)

| Count | Pattern |
|-------|---------|
| 7 | MipsTypes not found (MiniMIPS pipeline files — multi-file) |
| 2 | CircA/CircB not found (circular import test) |
| 2 | Cycle test, Empty test, Orphan test (deliberate error tests) |
| 6 | Other genuine missing imports |

Most import errors are either deliberate error tests or MiniMIPS
pipeline files that require multi-file import resolution with the
correct search path.

### Scheme Crashes (5)

| Count | Error |
|-------|-------|
| 3 | `expected a string, got: (ident ...)` — multi-file import needs string name |
| 1 | `env-from-import!: name not found in interface` — selective import resolution |
| 1 | `Attempt to cdr of a non-Pair:()` — empty list dereference |

These are elaborator bugs, not test errors.

### Range Errors (2)

- Bit-range extraction exceeds declared width

### Direction Errors (1)

- Port direction mismatch in binding

## Stage 3: Compile (cspc pipeline)

Not attempted in this run.  The full cspc compilation pipeline
requires per-file setup (cellinfo construction, m3makefile generation)
that the shell-script driver doesn't support in batch mode.  The
MIPS e2e tests (7/7 pass) cover this path through the dedicated
`run-all-mips.sh` runner.

## Key Findings

1. **Parse rate is high** (96.2%).  Most parse failures are the
   documented expression parser bug or deliberate error tests.

2. **Elaboration rate is moderate** (61.7%).  The main blockers:
   - **Integer literal type strictness** (88 files): `int` literals
     rejected on bounded ports.  Needs implicit narrowing or literal
     type inference.
   - **Port completeness checking** (66 files): strict port matching
     between interface and reveal.  Many tests are under-specified.
   - **Undeclared identifiers** (42 files): variables declared inside
     `var...begin...end` blocks not visible to the elaborator's
     single-pass scope model.
   - **Multi-file imports** (19 files): search path not configured
     for batch run.

3. **Most failures are elaborator strictness, not bugs.**  The
   elaborator correctly rejects ill-typed programs.  The question
   is whether the type rules match the manual's intent (e.g., §4.4
   says integer types are "mutually assignable").

## Pipeline Readiness

| Category | Files | Parse | Elab | Notes |
|----------|-------|-------|------|-------|
| Single-process, typed | ~500 | ✓ | ✓ | Ready for cspc |
| Single-process, int literals | ~90 | ✓ | ✗ | Needs literal narrowing |
| Multi-file designs | ~50 | ✓ | ✗ | Needs search path |
| MiniMIPS pipeline | 29 | ✓ | ✗ | Needs multi-file + types |
| Expression parser bug | 37 | ✗ | — | Parser fix needed |
