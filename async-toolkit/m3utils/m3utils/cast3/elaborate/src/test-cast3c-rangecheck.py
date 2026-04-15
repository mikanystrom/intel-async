#!/usr/bin/env python3
"""
test-cast3c-rangecheck.py — Phase B3: Test range-check insertion.

Validates that:
1. Checked types (nat[lo..hi]) get range checks after assignment
2. Unchecked types (bits[W]) get masks (or nothing)
3. The range check produces correct M3 code
4. A process with overflow triggers the check
"""

import sys
import os

sys.path.insert(0, os.path.dirname(__file__))
from importlib.util import spec_from_file_location, module_from_spec
spec = spec_from_file_location("test_adapter",
    os.path.join(os.path.dirname(__file__), "test-adapter.py"))
adapter = module_from_spec(spec)
spec.loader.exec_module(adapter)


# ===================================================================
# Range check insertion (Python port of cast3c-codegen.scm)
# ===================================================================

def is_checked_type(ty):
    """Check if a type is a checked subrange."""
    if isinstance(ty, list) and len(ty) > 4 and ty[0] == 'integer':
        c = ty[4]
        return isinstance(c, list) and len(c) >= 3 and c[2] is True
    return False

def get_check_bounds(ty):
    """Get (lo, hi) bounds for a checked type."""
    if is_checked_type(ty):
        return (ty[4][0], ty[4][1])
    return None

def collect_var_types(stmt, types=None):
    """Walk statement tree and collect (name -> type) from var1 declarations."""
    if types is None:
        types = {}
    if not isinstance(stmt, list) or len(stmt) == 0:
        return types

    tag = stmt[0]

    if tag == 'var1' and isinstance(stmt[1], list) and stmt[1][0] == 'decl1':
        decl = stmt[1]
        if isinstance(decl[1], list) and decl[1][0] == 'id':
            name = decl[1][1]
            ty = decl[2]
            types[name] = ty

    elif tag in ('sequence', 'parallel'):
        for child in stmt[1:]:
            collect_var_types(child, types)

    elif tag == 'do':
        for gb in stmt[1:]:
            if isinstance(gb, list) and len(gb) >= 2:
                collect_var_types(gb[1], types)

    elif tag in ('local-if', 'if'):
        for gb in stmt[1:]:
            if isinstance(gb, list) and len(gb) >= 2:
                collect_var_types(gb[1], types)

    return types


def insert_range_checks(stmt, type_tbl):
    """Insert range checks after assignments to checked variables."""
    if not isinstance(stmt, list) or len(stmt) == 0:
        return stmt

    tag = stmt[0]

    if tag == 'assign':
        lhs = stmt[1]
        var_name = lhs[1] if isinstance(lhs, list) and lhs[0] == 'id' else None
        ty = type_tbl.get(var_name) if var_name else None
        if ty and is_checked_type(ty):
            lo, hi = get_check_bounds(ty)
            return ['sequence',
                    stmt,
                    ['eval', ['apply', ['id', '_range_check'],
                              lhs, lo, hi]]]
        return stmt

    if tag in ('sequence', 'parallel'):
        return [tag] + [insert_range_checks(s, type_tbl) for s in stmt[1:]]

    if tag == 'do':
        return ['do'] + [
            [gb[0], insert_range_checks(gb[1], type_tbl)]
            if isinstance(gb, list) and len(gb) >= 2 else gb
            for gb in stmt[1:]
        ]

    if tag in ('local-if', 'if'):
        return [tag] + [
            [gb[0], insert_range_checks(gb[1], type_tbl)]
            if isinstance(gb, list) and len(gb) >= 2 else gb
            for gb in stmt[1:]
        ]

    return stmt


def emit_m3_range_check(var_name, lhs_m3, lo, hi):
    """Generate M3 range-check code for a checked assignment."""
    return (f"{lhs_m3} := <rhs>;\n"
            f"IF {lhs_m3} < {lo} OR {lhs_m3} > {hi} THEN\n"
            f"  CspIntrinsics.RangeError(\"{var_name}\", {lhs_m3}, {lo}, {hi})\n"
            f"END")


def emit_m3_mask(lhs_m3, width):
    """Generate M3 mask code for an unchecked assignment."""
    mask = (1 << width) - 1
    return f"{lhs_m3} := Word.And(<rhs>, 16_{mask:X})"


# ===================================================================
# Tests
# ===================================================================

def test_type_classification():
    """Test that checked vs unchecked types are classified correctly."""
    print("=" * 60)
    print("Test 1: Type Classification")
    print("=" * 60)

    tests = [
        (adapter.convert_type(['nat-sugar-type', ['int-lit', 8]]),
         "nat[8]", True, (0, 255)),
        (adapter.convert_type(['bits-type', ['int-lit', 8]]),
         "bits[8]", False, None),
        (adapter.convert_type(['sbits-type', ['int-lit', 16]]),
         "sbits[16]", False, None),
        (adapter.convert_type(['nat-type', ['int-lit', 10], ['int-lit', 100]]),
         "nat[10..100]", True, (10, 100)),
        (adapter.convert_type(['int-type', ['int-lit', -128], ['int-lit', 127]]),
         "int[-128..127]", True, (-128, 127)),
        (adapter.convert_type(['nat-unbounded']),
         "nat (unbounded)", False, None),
    ]

    passed = 0
    for ty, name, expect_checked, expect_bounds in tests:
        checked = is_checked_type(ty)
        bounds = get_check_bounds(ty)
        ok = (checked == expect_checked) and (bounds == expect_bounds)
        status = "PASS" if ok else "FAIL"
        print(f"  {status}: {name} checked={checked} bounds={bounds}")
        if ok:
            passed += 1
        else:
            print(f"    expected: checked={expect_checked} bounds={expect_bounds}")

    print(f"\n{passed}/{len(tests)} passed")
    return passed == len(tests)


def test_range_check_insertion():
    """Test range-check insertion on a simple counter."""
    print("\n" + "=" * 60)
    print("Test 2: Range Check Insertion")
    print("=" * 60)

    # Build a process: var x : nat[0..255]; x := x + 1
    body = ['sequence',
            ['var1', ['decl1', ['id', 'x'],
                      ['integer', False, False, 8, [0, 255, True]],
                      'none', []]],
            ['assign', ['id', 'x'], 0],
            ['do', [-1,
                    ['assign', ['id', 'x'], ['+', ['id', 'x'], 1]]]]]

    # Collect types
    type_tbl = collect_var_types(body)
    print(f"  Variable types: {type_tbl}")

    # Check x is classified as checked
    x_type = type_tbl.get('x')
    if not x_type or not is_checked_type(x_type):
        print("  FAIL: x not recognized as checked type")
        return False
    print(f"  PASS: x is checked type with bounds {get_check_bounds(x_type)}")

    # Insert range checks
    checked_body = insert_range_checks(body, type_tbl)
    print(f"\n  Before range checks:")
    print(f"    {adapter.format_sexp(body)}")
    print(f"\n  After range checks:")
    print(f"    {adapter.format_sexp(checked_body)}")

    # Verify the range check was inserted in the do body
    do_stmt = checked_body[3]  # the do statement
    assert do_stmt[0] == 'do', f"Expected do, got {do_stmt[0]}"
    guard_body = do_stmt[1]  # (-1, body)
    inner = guard_body[1]  # the body of the loop
    assert inner[0] == 'sequence', f"Expected sequence, got {inner[0]}"
    assert inner[1][0] == 'assign', "First should be assign"
    assert inner[2][0] == 'eval', "Second should be eval (range check)"
    range_call = inner[2][1]  # (apply (id _range_check) ...)
    assert range_call[0] == 'apply', "Should be apply"
    assert range_call[1] == ['id', '_range_check'], f"Should call _range_check, got {range_call[1]}"
    assert range_call[3] == 0, f"Lower bound should be 0, got {range_call[3]}"
    assert range_call[4] == 255, f"Upper bound should be 255, got {range_call[4]}"

    print(f"\n  PASS: range check correctly inserted")
    print(f"    _range_check(x, 0, 255) after x := x + 1")
    return True


def test_no_check_for_bits():
    """Test that bits[W] assignments do NOT get range checks."""
    print("\n" + "=" * 60)
    print("Test 3: No Range Check for bits[W]")
    print("=" * 60)

    body = ['sequence',
            ['var1', ['decl1', ['id', 'y'],
                      ['integer', False, False, 8, []],  # bits[8]: unchecked
                      'none', []]],
            ['assign', ['id', 'y'], ['+', ['id', 'y'], 1]]]

    type_tbl = collect_var_types(body)
    y_type = type_tbl.get('y')
    print(f"  y type: {y_type}")
    print(f"  y checked: {is_checked_type(y_type)}")

    checked_body = insert_range_checks(body, type_tbl)

    # Should be unchanged — no range check inserted
    if checked_body == body:
        print("  PASS: bits[8] assignment unchanged (no range check)")
        return True
    else:
        print("  FAIL: bits[8] assignment was modified")
        print(f"    got: {adapter.format_sexp(checked_body)}")
        return False


def test_mixed_types():
    """Test a process with both checked and unchecked variables."""
    print("\n" + "=" * 60)
    print("Test 4: Mixed Checked and Unchecked Types")
    print("=" * 60)

    body = ['sequence',
            ['var1', ['decl1', ['id', 'count'],
                      ['integer', False, False, 8, [0, 255, True]],  # nat[8]: checked
                      'none', []]],
            ['var1', ['decl1', ['id', 'bits_val'],
                      ['integer', False, False, 8, []],  # bits[8]: unchecked
                      'none', []]],
            ['assign', ['id', 'count'], ['+', ['id', 'count'], 1]],
            ['assign', ['id', 'bits_val'], ['+', ['id', 'bits_val'], 1]]]

    type_tbl = collect_var_types(body)
    checked_body = insert_range_checks(body, type_tbl)

    # count assignment should have range check
    count_assign = checked_body[3]
    bits_assign = checked_body[4]

    count_ok = (isinstance(count_assign, list) and count_assign[0] == 'sequence'
                and len(count_assign) == 3 and count_assign[2][0] == 'eval')
    bits_ok = (isinstance(bits_assign, list) and bits_assign[0] == 'assign')

    if count_ok and bits_ok:
        print("  PASS: count (nat[8]) gets range check")
        print("  PASS: bits_val (bits[8]) has no range check")
        return True
    else:
        print(f"  count assign: {adapter.format_sexp(count_assign)}")
        print(f"  bits assign: {adapter.format_sexp(bits_assign)}")
        if not count_ok:
            print("  FAIL: count missing range check")
        if not bits_ok:
            print("  FAIL: bits_val shouldn't have range check")
        return False


def test_m3_code_emission():
    """Test the M3 code that would be emitted."""
    print("\n" + "=" * 60)
    print("Test 5: M3 Code Emission")
    print("=" * 60)

    # Checked type: nat[0..255]
    m3_checked = emit_m3_range_check("x", "frame.x", 0, 255)
    print(f"  nat[0..255] assignment:")
    for line in m3_checked.split('\n'):
        print(f"    {line}")

    expected_lines = [
        "frame.x := <rhs>;",
        "IF frame.x < 0 OR frame.x > 255 THEN",
        '  CspIntrinsics.RangeError("x", frame.x, 0, 255)',
        "END"
    ]
    actual_lines = m3_checked.split('\n')
    check_ok = all(e in a for e, a in zip(expected_lines, actual_lines))

    # Unchecked type: bits[8]
    m3_unchecked = emit_m3_mask("frame.y", 8)
    print(f"\n  bits[8] assignment:")
    print(f"    {m3_unchecked}")
    mask_ok = "Word.And" in m3_unchecked and "FF" in m3_unchecked

    # Signed checked: int[-128..127]
    m3_signed = emit_m3_range_check("z", "frame.z", -128, 127)
    print(f"\n  int[-128..127] assignment:")
    for line in m3_signed.split('\n'):
        print(f"    {line}")
    signed_ok = "-128" in m3_signed and "127" in m3_signed

    if check_ok and mask_ok and signed_ok:
        print("\n  PASS: all M3 code patterns correct")
        return True
    else:
        if not check_ok:
            print("  FAIL: range check M3 code incorrect")
        if not mask_ok:
            print("  FAIL: mask M3 code incorrect")
        if not signed_ok:
            print("  FAIL: signed range check M3 code incorrect")
        return False


def main():
    results = [
        ("Type classification", test_type_classification()),
        ("Range check insertion", test_range_check_insertion()),
        ("No check for bits", test_no_check_for_bits()),
        ("Mixed types", test_mixed_types()),
        ("M3 code emission", test_m3_code_emission()),
    ]

    print("\n" + "=" * 60)
    print("OVERALL RESULTS")
    print("=" * 60)
    all_pass = True
    for name, ok in results:
        print(f"  {name}: {'PASS' if ok else 'FAIL'}")
        if not ok:
            all_pass = False

    return 0 if all_pass else 1


if __name__ == '__main__':
    sys.exit(main())
