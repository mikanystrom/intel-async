# Semantic Error Audit

Date: April 20, 2026.
Agent: B.

61 test files with `.expected-error` that parse successfully
were run through the elaborator. The elaborator should catch
the semantic error in each.

## Summary

| Result | Count |
|--------|-------|
| **CAUGHT** | 10 |
| **MISSED** | 51 |
| **Total** | 61 |

**Catch rate: 16%** (10/61).

## Caught (10)

| Test | Error |
|------|-------|
| bidir_port | Port '+-' direction rejected for process ports |
| cast_err_dup_type | Duplicate identifier in interface |
| cast_err_empty_var | Empty subrange nat[5..3] |
| cast_err_from_import_private | FROM import of non-exported name |
| dup_ident | Duplicate identifier in interface |
| err_map_in_real | Ghost type (map) in non-ghost variable |
| err_seq_in_real | Ghost type (seq) in non-ghost variable |
| strap_out_of_range | Strap value outside declared range |
| stress_div_zero | Division by zero in const evaluation |
| wrong_generic_count | Wrong number of generic parameters |

## Missed by Category (51)

### Type checking — send/recv/assign (12)

| Test | Expected error |
|------|---------------|
| cast_err_type_mismatch_chan | Channel carries bits[16] but port expects bits[8] |
| cast_err_subrange_not_subtype | nat[0..255] not compat with port nat[0..99] |
| enum_mismatch | Send color on port expecting fruit |
| enum_cross_compare | Compare values of different enum types |
| enum_guard_mismatch | Compare state with mode in guard |
| port_type_mismatch | Channel nat[8] vs port bits[8] |
| recv_wrong_type | Receive into wrong type |
| stress_reveal_wrong_ports | Send bits[16] on bits[8] port |
| subtype_fail | Send nat[0..999] on nat[0..255] port |
| type_mismatch | Channel bits[8] vs instance bits[16] |
| stress_neg_to_nat | Negative value assigned to nat |
| const_overflow | Range error in constant |

### Direction checking — port read/write (6)

| Test | Expected error |
|------|---------------|
| read_output_port | Read from output port |
| write_input_port | Write to input port |
| stress_recv_output | Receive on output port |
| stress_send_input | Send on input port |
| cast_err_two_outputs_one_chan | Two senders on one channel |
| two_senders | Two senders on one channel |

### Port/wiring in subcells (3)

| Test | Expected error |
|------|---------------|
| port_direction_connect | Two output ports on same channel |
| bad_reveal | Revealed process missing port from interface |
| stress_reveal_wrong_ports | (also port mismatch) |

### Import/export (8)

| Test | Expected error |
|------|---------------|
| cast_err_circular_import | Circular import dependency |
| cast_err_import_nonexistent | Import of nonexistent interface |
| circular_a | Circular import |
| import_cycle | Circular import between CycleA/CycleB |
| cast_err_no_exports | Reveal of non-exported type |
| cast_err_reveal_wrong_intf | Reveal not in exported interface |
| missing_exports | Module reveals type not in export |
| reveal_not_exported | Reveal of non-exported type |

### Generic parameter validation (5)

| Test | Expected error |
|------|---------------|
| cast_err_dup_param_name | Duplicate parameter name |
| cast_err_intf_for_value | Interface where value expected |
| cast_err_value_for_intf | Value where interface expected |
| cast_err_wrong_param_count | Wrong parameter count |
| bad_generic_kind | Wrong generic param kind |

### Name/scope resolution (7)

| Test | Expected error |
|------|---------------|
| undeclared | Undeclared identifier |
| stress_dup_var | Duplicate variable in scope |
| access_private_type | Access to private type |
| cast_err_module_not_type | Module used as type |
| name_mismatch | Name mismatch |
| use_non_imported | Use of non-imported name |
| intf_param_as_value | Interface param used as value |

### Record/enum validation (4)

| Test | Expected error |
|------|---------------|
| bad_record_field | Non-existent record field |
| cast_err_record_bad_field | Record has no field 'z' |
| stress_nonexist_field | Non-existent field access |
| bad_enum_encoding | Non-injective encoding |

### Miscellaneous (6)

| Test | Expected error |
|------|---------------|
| non_pure_const | Channel op in const function |
| array_oob_const | Array out-of-bounds in const |
| err_bitrange_oob | Bit-range exceeds type width |
| stress_probe_nonexist | Probe of undeclared channel |
| bad_external | External function not registered |
| strap_bad_output | (parse error expected) |

## Elaborator Check Coverage

| Category | Caught | Missed | Coverage |
|----------|--------|--------|----------|
| Duplicate identifiers | 2 | 1 | 67% |
| Range validation | 2 | 2 | 50% |
| Ghost type enforcement | 2 | 0 | 100% |
| Direction checking | 1 | 6 | 14% |
| Generic parameter | 1 | 5 | 17% |
| Type compatibility | 0 | 12 | **0%** |
| Import/export | 1 | 8 | 11% |
| Name resolution | 0 | 7 | **0%** |
| Record/enum | 0 | 4 | **0%** |
| Port/wiring | 0 | 3 | **0%** |
| Miscellaneous | 1 | 3 | 25% |

## Priority for Implementation

1. **Type compatibility** (0% → 12 tests): send/recv type
   checking, subtype validation, enum distinction
2. **Direction checking** (14% → 6 tests): port direction
   enforcement in CHP bodies
3. **Import/export** (11% → 8 tests): circular import
   detection, export completeness
4. **Name resolution** (0% → 7 tests): undeclared vars,
   scope enforcement, visibility rules
5. **Generic parameter** (17% → 5 tests): kind checking,
   count validation
6. **Record/enum** (0% → 4 tests): field existence, encoding
   injectivity
7. **Port/wiring** (0% → 3 tests): missing ports in reveal,
   multi-sender detection in subcells
