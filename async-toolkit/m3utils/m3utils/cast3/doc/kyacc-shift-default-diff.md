# Proposed Diff: kyacc `-shift-default` Flag

April 20, 2026.

## Problem

kyacc in LALR mode defaults to REDUCE for unresolved shift/reduce
conflicts (when no precedence is declared). Standard yacc defaults
to SHIFT. This breaks exponentiation (`**`) and function calls
(`f(x)`) in the CAST-3 grammar.

## Root Cause

`LALR.m3` line 810: when `Rule.Compare` returns 0 (no precedence
to resolve the conflict), kyacc checks `reduceR[code].length`:
- If 0 (epsilon production): SHIFT wins
- If >0 (non-epsilon production): REDUCE wins

Standard yacc always SHIFTs for unresolved conflicts regardless
of production length.

## Proposed Changes (4 files, 8 lines)

---

### Change 1: Main.m3 — parse `-shift-default` flag

```
File: caltech-parser/parserlib/kyacc/src/Main.m3
Lines: 23-25
```

Current:
```modula3
VAR
  Debug := Env.Get("yaccDEBUG") # NIL;
  LALR := Env.Get("yaccLALR") # NIL;
```

Proposed:
```modula3
VAR
  Debug := Env.Get("yaccDEBUG") # NIL;
  LALR := Env.Get("yaccLALR") # NIL;
  ShiftDefault := FALSE;
```

Reason: Declare the flag variable.

---

```
File: caltech-parser/parserlib/kyacc/src/Main.m3
Line: 33
```

Current:
```modula3
    IF pp.keywordPresent("-lalr") THEN LALR := TRUE; END;
```

Proposed:
```modula3
    IF pp.keywordPresent("-lalr") THEN LALR := TRUE; END;
    IF pp.keywordPresent("-shift-default") THEN ShiftDefault := TRUE; END;
```

Reason: Parse the new flag from command line.

---

```
File: caltech-parser/parserlib/kyacc/src/Main.m3
Line: 98
```

Current:
```modula3
    pda := PDA.New(rules, tok, yp.getCodes(), LALR);
```

Proposed:
```modula3
    pda := PDA.New(rules, tok, yp.getCodes(), LALR, ShiftDefault);
```

Reason: Thread the flag to PDA.

---

### Change 2: PDA.m3 — thread flag to LALR builder

```
File: caltech-parser/parserlib/kyacc/src/PDA.m3
Lines: 200-203
```

Current:
```modula3
PROCEDURE New(rules: RuleList.T;
              tok: TokSpec.T;
              codeTbl: TextIntTbl.T;
              lalr: BOOLEAN := FALSE): T =
```

Proposed:
```modula3
PROCEDURE New(rules: RuleList.T;
              tok: TokSpec.T;
              codeTbl: TextIntTbl.T;
              lalr: BOOLEAN := FALSE;
              shiftDefault: BOOLEAN := FALSE): T =
```

Reason: Accept the new parameter.

---

```
File: caltech-parser/parserlib/kyacc/src/PDA.m3
Lines: 205-209
```

Current:
```modula3
  VAR
    self := NEW(T, rules := rules, tok := tok, lalr := lalr);
  BEGIN
    BuildCodes(self, codeTbl);
    IF self.lalr THEN
      BuildStatesListLALR(self);
```

Proposed:
```modula3
  VAR
    self := NEW(T, rules := rules, tok := tok, lalr := lalr);
  BEGIN
    BuildCodes(self, codeTbl);
    IF self.lalr THEN
      BuildStatesListLALR(self, shiftDefault);
```

Reason: Pass flag to LALR builder.

---

```
File: caltech-parser/parserlib/kyacc/src/PDA.m3
Line: 111
```

Current:
```modula3
PROCEDURE BuildStatesListLALR(self: T) =
```

Proposed:
```modula3
PROCEDURE BuildStatesListLALR(self: T; shiftDefault: BOOLEAN := FALSE) =
```

Reason: Accept the parameter.

---

```
File: caltech-parser/parserlib/kyacc/src/PDA.m3
Lines: 115-116
```

Current:
```modula3
    self.statesList := LALR.Build(self.rules, self.codes, self.symNames,
                                  warnings, self.numStates);
```

Proposed:
```modula3
    self.statesList := LALR.Build(self.rules, self.codes, self.symNames,
                                  warnings, self.numStates, shiftDefault);
```

Reason: Pass flag to LALR.Build.

---

### Change 3: LALR.m3 — use flag in conflict resolution

```
File: caltech-parser/parserlib/kyacc/src/LALR.m3
Lines: 846-850
```

Current:
```modula3
PROCEDURE Build(rules: RuleList.T;
                codes: REF ARRAY OF INTEGER;
                symNames: REF ARRAY OF TEXT;
                warnings: TextTextTbl.T;
                VAR numStates: INTEGER): PDATransListList.T =
```

Proposed:
```modula3
PROCEDURE Build(rules: RuleList.T;
                codes: REF ARRAY OF INTEGER;
                symNames: REF ARRAY OF TEXT;
                warnings: TextTextTbl.T;
                VAR numStates: INTEGER;
                shiftDefault: BOOLEAN := FALSE): PDATransListList.T =
```

Reason: Accept the parameter.

---

```
File: caltech-parser/parserlib/kyacc/src/LALR.m3
Lines: 808-820
```

Current:
```modula3
                (* Epsilon reduce -> shift wins (dangling else).
                   Non-epsilon reduce -> reduce wins (decl vs stmt). *)
                IF reduceR[code].length = 0 THEN
                  trans.code := code;
                  trans.kind := PDATrans.ActKind.Shift;
                  trans.target := shiftTgt[code];
                  tlist := PDATransList.Cons(trans, tlist);
                ELSE
                  trans.code := code;
                  trans.kind := PDATrans.ActKind.Reduce;
                  trans.target := reduceR[code].number;
                  tlist := PDATransList.Cons(trans, tlist);
                END;
```

Proposed:
```modula3
                (* shiftDefault=TRUE: standard yacc — always shift.
                   shiftDefault=FALSE: kyacc default — epsilon shift, non-epsilon reduce. *)
                IF shiftDefault OR reduceR[code].length = 0 THEN
                  trans.code := code;
                  trans.kind := PDATrans.ActKind.Shift;
                  trans.target := shiftTgt[code];
                  tlist := PDATransList.Cons(trans, tlist);
                ELSE
                  trans.code := code;
                  trans.kind := PDATrans.ActKind.Reduce;
                  trans.target := reduceR[code].number;
                  tlist := PDATransList.Cons(trans, tlist);
                END;
```

Reason: When `-shift-default` is set, SHIFT always wins for
unresolved conflicts (regardless of production length). This
matches standard yacc/bison behavior. The single-line change
is `IF shiftDefault OR reduceR[code].length = 0 THEN` instead
of `IF reduceR[code].length = 0 THEN`.

---

### Change 4: LALR.i3 — update interface signature

```
File: caltech-parser/parserlib/kyacc/src/LALR.i3
```

Update the `Build` procedure signature to include the new
`shiftDefault` parameter.

---

### Change 5: PDA.i3 — update interface signature

```
File: caltech-parser/parserlib/kyacc/src/PDA.i3
```

Update the `New` procedure signature to include the new
`shiftDefault` parameter.

---

## Usage

In the CAST-3 parser's m3makefile, the supervisor would use
the `ParserLALR` quake macro (or a new `ParserLALRShift` macro)
that passes both `-lalr` and `-shift-default` to kyacc.

Alternatively, create a new quake macro in `parser.tmpl`:

```quake
readonly proc ParserLALRShift(tok, spec) is
    _PARSER_EXTRA_YACC_ARGS = ["-lalr", "-shift-default"]
    _pConsUn(tok, spec, VISIBLE)
    _PARSER_EXTRA_YACC_ARGS = []
end
```

Then in cast3's m3makefile:
```quake
ParserLALRShift("cast3","cast3")
```

## Testing

After applying the diff:
1. Rebuild kyacc: `cd cm3/caltech-parser/parserlib/kyacc/src && cm3`
2. Ship: `cm3 -ship`
3. Rebuild cast3 parser: `cd cast3/parse/src && cm3 -override`
4. Verify `2**N` parses
5. Verify `f(x)` parses
6. Verify REFERENCE_STRUCTURE.cast3 parses
7. Run cspc regression — must still be 13/13 PASS
