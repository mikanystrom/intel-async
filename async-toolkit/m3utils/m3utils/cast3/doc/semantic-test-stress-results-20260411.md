# Semantic Error Stress Test Results

**Date**: 2026-04-11
**Tester**: Agent C
**Commit**: `ce44f1f82`

---

## Summary

15 stress tests written across 10 categories. **14 of 15 pass
the elaborator without error** — the elaborator silently accepts
semantically invalid programs. Only 1 test (division by zero in
a constant expression) is caught, and it is caught as a Scheme
runtime crash rather than a diagnostic error message.

**The elaborator performs almost no semantic checking.** This
confirms the status report's assessment that type checking is
the single largest gap.

---

## Results Table

| # | Test | Category | Status | Notes |
|---|------|----------|--------|-------|
| 1 | stress_bool_to_nat | Type mismatch | **NOT CAUGHT** | bool assigned to nat[8] — accepted silently |
| 2 | stress_neg_to_nat | Range | **NOT CAUGHT** | -1 assigned to nat[8] — accepted silently |
| 3 | stress_div_zero | Arithmetic | **CAUGHT** | Scheme crash: `quotient: division by zero` |
| 4 | stress_bits_width_narrow | Type mismatch | **NOT CAUGHT** | bits[16] to bits[8] — accepted silently |
| 5 | stress_send_input | Port direction | **NOT CAUGHT** | send on input port — accepted silently |
| 6 | stress_recv_output | Port direction | **NOT CAUGHT** | receive on output port — accepted silently |
| 7 | stress_bitrange_overflow | Bit range | **NOT CAUGHT** | x{15:8} on bits[8] — accepted silently |
| 8 | stress_enum_arith | Type mismatch | **NOT CAUGHT** | enum + 1 — accepted silently |
| 9 | stress_ghost_in_real | Ghost data flow | **NOT CAUGHT** | ghost var in real assign — accepted silently |
| 10 | stress_proc_argcount | Procedure call | **NOT CAUGHT** | add2(1,2,3) — accepted silently |
| 11 | stress_reveal_wrong_ports | Reveal | **NOT CAUGHT** | port type mismatch in reveal — accepted silently |
| 12 | stress_nonexist_field | Record field | **NOT CAUGHT** | p.z where z doesn't exist — accepted silently |
| 13 | stress_enum_cross_assign | Enum type | **NOT CAUGHT** | color assigned to size — accepted silently |
| 14 | stress_dup_var | Scope | **NOT CAUGHT** | duplicate var x in same scope — accepted silently |
| 15 | stress_probe_nonexist | Channel | **NOT CAUGHT** | #Z where Z undeclared — accepted silently |

---

## Severity Assessment

### P0 — Safety-critical gaps (wrong RTL could be generated)

| Gap | Impact |
|-----|--------|
| Port direction not checked (#5, #6) | Sending on input / receiving on output produces wrong hardware |
| Ghost-to-real data flow not checked (#9) | Ghost state leaks into synthesized logic |
| Type mismatch at channel boundary (#1, #4) | Wrong data width in generated RTL |
| Reveal port mismatch not checked (#11) | Module implementation contradicts interface contract |

### P1 — Correctness gaps (wrong simulation results)

| Gap | Impact |
|-----|--------|
| Negative to nat not checked (#2) | Silent wrap instead of range error |
| Enum cross-assignment (#13) | Type confusion between unrelated enums |
| Nonexistent record field (#12) | Silent undefined behavior |
| Undeclared channel/variable (#15) | Silent use of uninitialized state |
| Procedure arg count (#10) | Silent wrong computation |

### P2 — Quality gaps (should warn or error)

| Gap | Impact |
|-----|--------|
| Bit-range overflow (#7) | Extracts bits that don't exist |
| Enum in arithmetic (#8) | Loss of type abstraction |
| Duplicate variable (#14) | Confusing shadowing |
| Bits width narrowing (#4) | Implicit truncation without warning |

---

## What IS Checked

Based on this test suite and the existing negative tests:

1. **Parser syntax** — correctly rejects malformed input (5/66 negative tests)
2. **Division by zero** — caught as Scheme runtime crash (not a diagnostic)
3. **Nothing else at the semantic level** — the elaborator resolves types and generics but does not validate:
   - Type compatibility at assignment
   - Port direction constraints
   - Channel type matching
   - Ghost/real data flow separation
   - Procedure signature matching
   - Record field existence
   - Enum type identity
   - Variable scope rules
   - Reveal-interface compatibility

---

## Existing Negative Tests: Elaborator Coverage

Of the 64 existing `.expected-error` tests:
- 5 are caught by the parser (syntax errors)
- 59 are semantic errors that the parser accepts

Of those 59 semantic error tests, the elaborator likely catches
very few. The test framework compares parser output to expected
error messages, not elaborator output — so these tests document
*intended* errors, not *implemented* checks.

---

## Files Added

15 new `.cast3` test files: `stress_bool_to_nat`, `stress_neg_to_nat`,
`stress_div_zero`, `stress_bits_width_narrow`, `stress_send_input`,
`stress_recv_output`, `stress_bitrange_overflow`, `stress_enum_arith`,
`stress_ghost_in_real`, `stress_proc_argcount`,
`stress_reveal_wrong_ports`, `stress_nonexist_field`,
`stress_enum_cross_assign`, `stress_dup_var`, `stress_probe_nonexist`.

1 new `.expected-error` file: `stress_div_zero.expected-error`.

Regression gate: PASS (no regressions in existing tests).

---

## Recommended Next Steps

1. **Implement port-direction checking** (P0). Every send/recv
   should validate the port's declared direction. This is the
   highest-impact single check.

2. **Implement type-compatibility checking at assignment** (P0).
   At minimum: bool vs numeric, enum vs numeric, enum-A vs
   enum-B, width narrowing without explicit truncation.

3. **Implement ghost-real data flow separation** (P0). Ghost
   variables must not flow into real computation.

4. **Implement reveal-interface compatibility** (P0). The
   revealed type's ports must match the interface declaration.

5. **Improve div-zero diagnostic** (P2). Currently a Scheme
   crash with no file/line info. Should be a structured error.

6. **Convert the 14 NOT_CAUGHT tests to `.expected-error`**
   as each check is implemented. The test files are ready;
   they just need the error messages filled in.
