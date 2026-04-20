# Contradictions: top-level tests vs parser

Date: April 20, 2026.

## Expression parser bug (same as ch11-process, interactions)

The parser rejects full expressions after `:=`, `!`, in guards,
in assert/print arguments, and in function call arguments.
Only primary/postfix expressions (identifiers, literals) are
accepted.

This blocks the majority of tests that use computed values.

See `ch11-process/CONTRADICTIONS.md` for the full description.

### Impact on D-L files

32 of 55 non-negative tests fail due to this single bug.
14 pass. 14 are expected-fail (negative/extends tests).
