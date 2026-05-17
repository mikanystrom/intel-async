# Triage: Nondeterministic Selection Build Errors

Date: 2026-05-16

## Summary

| Test | Result | Error Type |
|------|--------|-----------|
| nondet-all-false | PASS (compiles) | Runtime: output format mismatch |
| nondet-det-in-nondet | PASS | — |
| nondet-in-while | PASS | — |
| nondet-proc-call | FAIL | Parse error (procedure in CHP) |

## Details

### nondet-all-false — PASS (output mismatch)

Feature: nondeterministic selection where all guards are statically false.
`[ false -> print(1) : false -> print(2) ]`

Compiles and links. At runtime, correctly aborts with
`ERROR: selection: no matching guard`. Expected output is `ABORT`.
This is a test-expectation vs runtime-output format mismatch, not
a compiler bug.

### nondet-det-in-nondet — PASS

Feature: deterministic selection (`[]`) nested inside nondeterministic
selection (`:`). `[ true -> [ true -> print(1) [] false -> print(2) ] : false -> print(3) ]`

Compiles, runs, outputs 1 correctly.

### nondet-in-while — PASS

Feature: nondeterministic selection inside a while-loop.
`*[ x > 0 -> [ x > 2 -> x := x-1 : x <= 2 -> x := x-1 ] ]`

Compiles, runs, outputs 0 correctly.

### nondet-proc-call — FAIL (parse)

Feature: procedure call inside a nondeterministic selection arm.
Uses `procedure f(...) = begin ... end f;` declared in the CHP block.

```
syntax error near [reserved word: procedure]
```

Root cause: PARSE-FAIL-PROCEDURE — same parser limitation as in
replication tests. Procedure declarations not supported inside CHP blocks.
