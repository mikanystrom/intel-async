# Type Inference and Scope Tracking Tests

Date: April 20, 2026. Agent: B.

## Positive Tests (7) — should elaborate without errors

| # | Test | Parse | Elab | Status |
|---|------|-------|------|--------|
| 1 | infer_from_var | OK | OK | **PASS** |
| 2 | infer_from_bool | OK | OK | **PASS** |
| 3 | infer_from_field | OK | OK | **PASS** |
| 4 | infer_from_array | OK | OK | **PASS** |
| 5 | infer_from_func | OK | OK | **PASS** |
| 6 | infer_arith_int | OK | OK | **PASS** |
| 7 | infer_init_order | OK | OK | **PASS** |

All 7 positive tests parse and elaborate without errors.

## Negative Tests (9) — should produce errors

| # | Test | Parse | Elab catches? | Status |
|---|------|-------|---------------|--------|
| 8 | err_infer_no_type_no_init | FAIL | — | **PASS** (parse error correct) |
| 9 | err_undeclared_var | OK | NO | **BLOCKED** |
| 10 | err_init_order_violation | OK | NO | **BLOCKED** |
| 11 | err_dup_var_in_block | OK | NO | **BLOCKED** |
| 12 | err_type_mismatch_assign | OK | NO | **BLOCKED** |
| 13 | err_send_wrong_type | OK | NO | **BLOCKED** |
| 14 | err_recv_wrong_type | OK | NO | **BLOCKED** |
| 15 | err_read_output_port | OK | NO | **BLOCKED** |
| 16 | err_write_input_port | OK | NO | **BLOCKED** |

8 of 9 negative tests are BLOCKED — the elaborator does not
yet implement the required semantic checks. The tests exist
with .expected-error files documenting what error SHOULD be
produced. When the elaborator is enhanced, these tests will
automatically start passing.

## What each blocked test needs

| Test | Elaborator check needed |
|------|------------------------|
| err_undeclared_var | Scope lookup: report undefined names |
| err_init_order_violation | Use-before-init analysis |
| err_dup_var_in_block | Duplicate name detection in CHP scope |
| err_type_mismatch_assign | Bool/int assignment compatibility (per §4.3) |
| err_send_wrong_type | Send type vs port type checking |
| err_recv_wrong_type | Recv type vs port type checking |
| err_read_output_port | Port direction enforcement in recv |
| err_write_input_port | Port direction enforcement in send |
