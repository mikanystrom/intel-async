# kyacc Shift/Reduce Conflict Resolution — April 20, 2026

## Summary

kyacc defaults to **REDUCE over SHIFT** for unresolved shift/reduce
conflicts — opposite of standard yacc. This breaks `**` (exponentiation)
and function calls `f(x)` in LALR mode. The fix is to add a
`-shift-default` flag to kyacc, or restructure the grammar.

## 1. Conflict Resolution Logic

**File:** `caltech-parser/parserlib/kyacc/src/LALR.m3`
**Procedure:** `BuildTransitions()` (lines 726-842)
**Conflict case:** Lines 763-832

When both shift and reduce are available for the same symbol:
1. Compare rule precedence via `Rule.Compare(reduceR[code], bestShift, TRUE)`
2. Result `-1` → shift wins
3. Result `0` → equal precedence: use associativity
4. Result `1` → reduce wins

For equal precedence (result 0), the `rule.length` field decides:
- Epsilon productions (length=0) → shift (dangling-else pattern)
- Non-epsilon productions → **reduce** (this is the default)

## 2. Default Behavior

**kyacc defaults to REDUCE over SHIFT.** This is the opposite
of standard yacc/bison, which default to SHIFT.

The consequence for CHP-3:
- After `lvalue`, seeing `(` should SHIFT for `postfix_expr:call`
  but kyacc REDUCES to `postfix_expr:lvalue` instead
- After `postfix_expr`, seeing `T_EXP` should SHIFT for
  `exp_expr:exp` but kyacc REDUCES to `exp_expr:single` instead

## 3. Command-Line Flags

**File:** `caltech-parser/parserlib/kyacc/src/Main.m3`

Only flag: `-lalr` — enables LALR(1) mode (vs canonical LR(1)).
No flag for shift-default behavior.

## 4. Precedence Support

kyacc supports `%left`, `%right`, `%nonassoc` declarations.
These set operator precedence and associativity.

**File:** `caltech-parser/parserlib/kyacclib/src/Rule.m3` (lines 167-193)
**File:** `caltech-parser/parserlib/kyacclib/src/Prec.i3`

`Rule.Compare` returns:
- `-1` if shift rule has higher precedence
- `0` if equal or no precedence declared
- `1` if reduce rule has higher precedence

For `%left`: equal precedence → reduce (left-associative)
For `%right`: equal precedence → shift (right-associative)

## 5. How to Add `-shift-default`

### Option A: Add flag to kyacc (4 files to change)

1. **Main.m3**: Add `-shift-default` flag parsing
2. **PDA.m3**: Thread flag through `New()` to LALR builder
3. **LALR.m3 line 800**: When `shiftDefault` is true, invert
   the third argument of `Rule.Compare`:
   `Rule.Compare(reduceR[code], bestShift, NOT gShiftDefault)`
   This makes the default behavior prefer shift.
4. **RuleListState.m3 line 327**: Same change for non-LALR mode

### Option B: Use `%right` on problematic tokens

Add to the grammar:
```
%right T_EXP
%right '('
```

The `%right T_EXP` is already in the grammar (line 1). But the
conflict involves `postfix_expr → lvalue · ` vs `exp_expr → postfix_expr · T_EXP exp_expr`.
The precedence of the reduce rule (postfix_expr) may not be
associated with `T_EXP`, so `%right T_EXP` doesn't help.

### Option C: Restructure the grammar

Move `call` from `postfix_expr` into `lvalue`:
```
lvalue:
  ident     T_IDENT
  field     lvalue '.' T_IDENT
  array     lvalue '[' expr ']'
  bitrange  lvalue '{' expr ':' expr '}'
  call      lvalue '(' expr_list ')'    (* NEW *)
```

This makes `(` part of lvalue's left-recursive chain, so there's
no shift/reduce conflict — `(` always extends lvalue. This also
fixes `f(x).y` (function call followed by field access).

For `**`, restructure exp_expr to not depend on postfix_expr:
```
exp_expr:
  single    unary_expr     (* was: postfix_expr *)
  exp       unary_expr T_EXP exp_expr
```

Wait — this doesn't work either because `unary_expr → exp_expr → postfix_expr`
creates a cycle. The real fix is Option A (kyacc flag) or
to handle `**` differently.

## Code References

| Item | File | Lines |
|------|------|-------|
| Conflict resolution (LALR) | LALR.m3 | 763-832 |
| Rule comparison | Rule.m3 | 167-193 |
| LALR flag | Main.m3 | 31-35 |
| Precedence types | Prec.i3 | 5-14 |
| Non-LALR conflicts | RuleListState.m3 | 211-338 |
