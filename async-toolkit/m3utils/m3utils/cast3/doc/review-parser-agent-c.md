# Parser Review — Agent C

Reviewer: Agent C
Date: 2026-04-08
Files reviewed: `cast3.y`, `cast3.t`, `cast3.l`, `cast3ParseExt.e`, `cast3c`, `Main.m3`

## Executive Summary

Agent A's parser is solid.  It passes all 35 positive tests with
semantically correct S-expression output and rejects 3 of 15
negative tests at parse time.  The remaining 12 negative tests
produce syntactically valid ASTs with semantic errors correctly
deferred to the elaborator.

I found 10 discrepancies with the grammar spec, 2 missing
features, and 3 minor issues.  Most are omissions rather than
bugs.  The parser handles the common cases well; the gaps are in
corners of the grammar that the existing test suite does not yet
exercise.

## 1. Grammar Coverage (cast3.y vs cast3-grammar.md)

### 1.1 Missing: `import ... AS` and `FROM ... IMPORT`

**Grammar spec** (§6):
```
import_stmt =
    IMPORT ident [ AS ident ] ';'
  | FROM ident IMPORT ident [ AS ident ] ';' .
```

**Parser** (cast3.y:34): The `decl` rule has a single import form:
```
import   T_IMPORT import_ident_list ';'
```

The parser handles comma-separated imports (e.g.,
`import HalfFP, SingleFP;`) by expanding `import_ident_list` to
multiple `(import ...)` nodes.  This is useful syntactic sugar.
However, the `AS` renaming form (`import X as Y;`) and the
selective import form (`from X import Y;`) are both missing.
Neither `T_AS` nor `T_FROM` appears in any production in cast3.y,
despite both being declared as tokens in cast3.t (lines 7, 10)
and as lexer rules in cast3.l (lines 11, 32).

**Impact**: Medium.  No test file uses `import ... as` or
`from ... import`, so the omission is not caught.  But the grammar
spec and the examples booklet both show these forms.

**Recommendation**: Add `import_as` and `from_import` alternatives
to the `decl` rule.

### 1.2 Missing: `elab_if` in extends and subcells

**Grammar spec** (§5, §12):
```
module_extends = ...
    { replace_stmt | elab_loop | elab_if }
  ...

elab_if =
    '[' expr '-' '>' { subcells_stmt | ... } ']' .
```

**Parser** (cast3.y:22–27): The `extends_body` rule accepts only
`replace` items:
```
extends_item:
  replace   T_REPLACE T_IDENT ':' type_expr ';'
```

`elab_loop` and `elab_if` inside `extends` bodies are not
handled.  Similarly, in `subcells_stmt` (line 92), `elab_loop` is
present but `elab_if` is absent.

**Impact**: Low-medium.  The extends-with-elab-loop pattern from
the examples booklet (§11, the ring replacement) cannot parse.
The elab_if in subcells (conditional instantiation) also fails.

### 1.3 Missing: `reveal T <: ...` (partial reveal)

**Grammar spec** (§8):
```
reveal_stmt =
    REVEAL ident '=' type_expr ';'
  | REVEAL ident '<' ':' type_expr ';'       (* partial *)
  | REVEAL ident '=' PROCESS process_body END ';' .
```

**Parser** (cast3.y:38–39): Only two reveal forms exist:
```
reveal_proc   T_REVEAL T_IDENT '=' T_PROCESS process_block_list T_END ';'
reveal_type   T_REVEAL T_IDENT '=' type_expr ';'
```

The partial reveal form `reveal T <: type_expr` is missing.

**Impact**: Low.  Partial reveals are used in secondary interfaces
(e.g., AdderSpec revealing ghost state).  The
`partial_reveal.cast3` test does not use this form.

### 1.4 Missing: `env` block in process body

**Grammar spec** (§11):
```
process_block = chp_block | subcells_block | prs_block | env_block .
env_block = ENV '{' { named_env } '}' .
named_env = ident '{' { process_block } '}' .
```

**Parser** (cast3.y:63–66): The `process_block` rule has `chp`,
`subcells`, and `prs`, but no `env`.  `T_ENV` is declared in
cast3.t (line 9) and cast3.l (line 27) but never referenced in
cast3.y.

**Impact**: Low.  No test file uses `env` blocks yet.

### 1.5 Missing: `bitsize` and `bytesize` in expressions

**Grammar spec** (§14):
```
primary_expr = ...
  | BITSIZE '(' type_expr ')'
  | BYTESIZE '(' type_expr ')' ...
```

**Parser** (cast3.y:283–304): Neither `bitsize` nor `bytesize`
appears in `primary_expr`.  Tokens `T_BITSIZE` and `T_BYTESIZE`
are declared in cast3.t (line 7) but never used in cast3.y.

**Impact**: Medium.  The `bitsize(header)` pattern from the
examples booklet cannot parse.

### 1.6 Missing: unary `+` in expressions

**Grammar spec** (§14):
```
unary_expr =
    '+' unary_expr
  | '-' unary_expr
  | '~' unary_expr
  | exp_expr .
```

**Parser** (cast3.y:270–273):
```
unary_expr:
  single   exp_expr
  neg      '-' unary_expr
  not      '~' unary_expr
```

Unary `+` (`pos`) is missing.

**Impact**: Very low.  Unary `+` is rarely used.

### 1.7 Missing: CHP elab loops and elab par loops

**Grammar spec** (§13):
```
chp_elab_loop = '<' ident ':' range ':' chp_body '>' .
chp_elab_par_loop = '<' ',' ident ':' range ':' chp_body '>' .
```

**Parser**: The `chp_atomic` rule (cast3.y:203–215) does not
include CHP-level elab loops or elab par loops.  The
subcells-level `elab_loop` exists (line 92) but the CHP-level
forms are missing.

**Impact**: Medium.  CHP elab loops (`<i : N : mem[i] := 0 >`)
and CHP elab par loops (`<,i : N : Out[i]!data >`) cannot parse.
The CRC32 example from the examples booklet uses `<i : 8 : ...>`.

### 1.8 Discrepancy: `reduce_loop` expressions missing

**Grammar spec** (§14):
```
reduce_loop =
    '<' '+' ident ':' range ':' expr '>'
  | '<' '*' ident ':' range ':' expr '>'
  | '<' '&' ident ':' range ':' expr '>'
  | '<' '|' ident ':' range ':' expr '>'
  | '<' '^' ident ':' range ':' expr '>' .
```

**Parser**: No reduce loop production exists in `primary_expr`
(cast3.y:283–304).  Reduce loops like `<+ i : N : a[i] >` cannot
parse.

**Impact**: Medium.  Reduce loops are used in PRS (where they're
handled as opaque text) but also appear in CHP expressions per
the grammar spec.

### 1.9 Minor: `chan_decl` matches too broadly

**Parser** (cast3.y:89):
```
chan_decl   T_VAR T_IDENT ':' type_expr ';'
```

This matches any `var x : type_expr ;` in subcells, not just
channel declarations.  The grammar spec (§12) specifically
distinguishes `VAR ident ':' CHANNEL '(' type_expr ')'` from
instance declarations.  The parser cannot tell a channel
declaration from a non-instance type declaration.

**Impact**: Very low.  The elaborator must disambiguate anyway.
But it means `var x : nat[8];` inside subcells parses as a
`chan_decl`, which may confuse downstream tools expecting a
`channel-type` wrapper.

### 1.10 Minor: `array_inst` index is `T_IDENT` not `expr`

**Parser** (cast3.y:91):
```
array_inst   T_VAR T_IDENT '[' T_IDENT ']' ':' ...
```

The array index is restricted to a bare identifier.  The grammar
spec (§12) uses `expr`:
```
VAR ident '[' expr ']' ':' type_expr ...
```

An expression like `var p[i+1] : ...` would fail to parse.

**Impact**: Very low.  In practice, the index is always the
elab-loop variable.

## 2. Token Table (cast3.t)

The token file declares 56 keyword tokens plus 7 operator tokens
and 4 value tokens (IDENT, INTEGER, HEX_LIT, STRING_LIT).

**Grammar spec** (§18) lists 56 reserved words.  Cross-checking:

- All 56 reserved words from the grammar are present in cast3.t.
- `T_BITSIZE` and `T_BYTESIZE` are declared but unused in the
  grammar (see §1.5 above).
- `T_AS`, `T_FROM`, `T_ENV` are declared but unused (see §1.1,
  §1.4 above).

No missing tokens.

## 3. Lexer (cast3.l)

### 3.1 Comment Nesting

Line 84:
```
skip  ([ \t\n]|("(*"([^*]|"*"[^)])*"*)")|("//"[^\n]*"\n"))*
```

This regex does **not** support nested `(* ... *)` comments.  The
pattern `([^*]|"*"[^)])` matches anything except `*)`, but it
cannot track nesting depth.  A comment like
`(* outer (* inner *) still *)` will close at the first `*)`,
leaving `still *)` as unparsed source.

**Impact**: Medium.  The grammar spec (§20) and the manual both
state that block comments nest.  The lexer silently mishandles
nested comments.

**Recommendation**: Implement comment nesting in the lexer
extension code (cast3LexExt.e) rather than in the regex, since
regular expressions cannot count nesting depth.

### 3.2 DOT_IDENT Token

The grammar spec (§20) states: "`.ident` is lexed as a single
`DOT_IDENT` token to avoid ambiguity with `..`".  No
`DOT_IDENT` token appears in cast3.t or cast3.l.  Instead, the
parser uses `T_IDENT '.' T_IDENT` as separate tokens for
qualified access (cast3.y:146, 289, 291).

This works because the lexer produces `'.'` as a single-character
token, and `..` is lexed as `T_DOTDOT` (cast3.l:73).  The
ambiguity the grammar spec warns about (e.g., `0..N`) is
resolved by the `T_DOTDOT` token taking priority.

**Impact**: None.  The implementation differs from the spec's
recommendation but achieves the same result.

### 3.3 All Operators Present

Checking multi-character operators: `<<`, `>>`, `<=`, `>=`,
`->`, `..`, `:=`, `**`, `::` — all present (cast3.l:68–76).
Single-character operators covered by the `%char` declaration
(cast3.t:1).  Complete.

## 4. Semantic Actions (cast3ParseExt.e)

### 4.1 S-Expression Traces

I traced five productions against the sexp-schema:

**Production 1: `type_def` (line 150)**
Input: `type T = nat[8];`
Expected: `(type-def "T" (nat-sugar-type (int-lit 8)))`
Action: Emits `(type-def Q($1) $2)` where `$2` is the type_expr
result.  Includes special handling for `branded-type` prefix to
emit `(type-branded ...)` instead.  **Correct.**

**Production 2: `reveal_proc` (line 157)**
Input: `reveal T = process chp { skip } end;`
Expected: `(reveal "T" (process (chp (skip))))`
Action: Emits `(reveal Q($1) (process\n $2))`.  **Correct.**

**Production 3: `ghost_assign` (line 349)**
Input: `ghost total := total + x`
Expected: `(ghost-assign (ident "total") (add (ident "total") (ident "x")))`
Action: Emits `(ghost-assign $1 $2)` where `$1` is lvalue and
`$2` is expr.  **Correct.**

**Production 4: `mod_extends` (line 135)**
Input: `module FastPipeline extends Pipeline; replace s0 : FastStage.T; end FastPipeline.`
Expected: `(module-extends "FastPipeline" "Pipeline" (replace "s0" (qualified-type "FastStage" "T")))`
Action: Emits `(module-extends Q($1) Q($2)\n $3)`.  **Correct.**

**Production 5: `ident_list` expansion (lines 276–277)**
Input: `var a, b : nat[8]`
Expected: Two `(var-decl "a" ...)` and `(var-decl "b" ...)`
Action: `ident_list` joins names with `\001` separator;
`ExpandVarDecls` splits on `\001` and generates separate
`(var-decl ...)` nodes.  **Correct.**

### 4.2 Hex Literal Conversion

`HexToDec` (line 81) converts hex strings to decimal integers
for `(hex-lit value)`.  Uses `INTEGER` arithmetic, which in CM3
is `CARDINAL`-sized (64-bit on ARM64).  Values larger than
`LAST(INTEGER)` will overflow silently.

**Impact**: Low.  Most hex literals in hardware designs fit in
64~bits.  Values like `0xDEADBEEF` (test: bit_ops.cast3) work
fine.

### 4.3 `var_decl_init` Does Not Expand Multiple Names

`var_decl_init` (line 346) emits a single `(var-decl-init ...)`:
```
$$.val := "(var-decl-init " & $1 & " " & $2 & " " & $3 & ")"
```

But `$1` is the result of `ident_list`, which may contain
multiple names joined by `\001`.  If someone writes
`var a, b : nat[8] = 0`, only one `var-decl-init` node is
emitted with a mangled name containing `\001`.

**Impact**: Low.  The grammar permits `var ident_list : T = expr`
but assigning the same initializer to multiple variables is
unusual.  The elaborator should catch the malformed name.

## 5. Driver Script (cast3c)

### 5.1 Structure

The driver is a well-structured shell script with four stages:
parse, elaborate, extract-to-Lean, and emit-CDB.  It auto-detects
tool locations, handles flags cleanly, and cleans up temp files.

### 5.2 Error Handling

- Missing input file: reported with usage hint.  **Good.**
- Missing cast3fe: reported with build instructions.  **Good.**
- Missing mscheme: reported.  **Good.**
- Unknown flags: reported and rejected.  **Good.**
- Parse failure: `set -e` ensures the script exits on
  cast3fe failure.  **Good.**

### 5.3 Issues

**Issue 1**: The `--emit-sv` flag is accepted but prints a
placeholder message: `-- SystemVerilog emission not yet
implemented`.  This is acceptable for a draft but should either
be documented or rejected with an error.

**Issue 2**: The `--lex` flag in `Main.m3` (line 20) calls
`cast3Tok.Test(lexer)`, which presumably dumps tokens.  But
`cast3c` does not expose this flag — it passes arguments directly
to cast3fe only when `DO_ELABORATE = 0`.  This is fine; lexer
debugging is a developer concern, not a user concern.

**Issue 3**: The temp file uses `$$` (PID) for uniqueness but
the path is `/tmp/cast3c_${BASENAME}_$$.sexp`.  If two runs of
the same file happen simultaneously, the PID distinguishes them.
**Adequate.**

## 6. Test Results

### Positive tests (35 files)
All 35 `.cast3` files parse successfully with semantically correct
S-expression output (verified by exact diff in a previous commit).

### Negative tests (15 files)
3 rejected at parse time (correct):
- `bad_direction.cast3` — line 3: syntax error
- `missing_end.cast3` — line 6: syntax error
- `missing_semi.cast3` — line 4: syntax error

12 parse successfully, producing syntactically valid ASTs with
semantic errors deferred to the elaborator (correct behavior for
a pure parser).

Error messages are terse but useful: line number and "syntax
error."  No column numbers, no expected-token hints.

## 7. Summary of Findings

| # | Severity | Finding |
|---|----------|---------|
| 1 | Medium | `import...AS` and `FROM...IMPORT` not implemented |
| 2 | Low-Med | `elab_if` missing in extends and subcells |
| 3 | Low | Partial reveal (`reveal T <: ...`) missing |
| 4 | Low | `env` block missing from process body |
| 5 | Medium | `bitsize`/`bytesize` expressions missing |
| 6 | Very Low | Unary `+` missing |
| 7 | Medium | CHP elab loops and par loops missing |
| 8 | Medium | Reduce loop expressions missing |
| 9 | Very Low | `chan_decl` matches too broadly |
| 10 | Very Low | `array_inst` index restricted to ident |
| 11 | Medium | Nested `(* *)` comments not supported by lexer |
| 12 | Low | `var_decl_init` does not expand multi-name lists |
| 13 | Info | `--emit-sv` is a stub |

Total: 5 medium, 3 low, 4 very low, 1 informational.

The parser is production-quality for the subset it covers.  The
medium-severity items (import/as, bitsize, CHP elab loops, reduce
loops, nested comments) should be addressed before the parser is
used on the full examples booklet, which exercises all of these
forms.
