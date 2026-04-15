#!/usr/bin/env python3
"""
test-cast3c-types.py — Phase B1: Test CHP-3 type mapping through cspc pipeline.

Validates that all CHP-3 types (nat, bits, sbits, nat[lo..hi],
int[lo..hi], bool) map correctly to cspc's integer type format
and flow through the 9-pass pipeline.
"""

import subprocess
import sys
import os

sys.path.insert(0, os.path.dirname(__file__))
from importlib.util import spec_from_file_location, module_from_spec
spec = spec_from_file_location("test_adapter",
    os.path.join(os.path.dirname(__file__), "test-adapter.py"))
adapter = module_from_spec(spec)
spec.loader.exec_module(adapter)


def test_type_mapping():
    """Test all CHP-3 type → cspc type mappings."""
    print("=" * 60)
    print("Phase B1: Type Mapping Tests")
    print("=" * 60)

    tests = [
        # (CHP-3 type, expected cspc type, description)
        (['nat-sugar-type', ['int-lit', 8]],
         ['integer', False, False, 8, [0, 255, True]],
         "nat[8] → checked unsigned 8-bit [0..255]"),

        (['nat-sugar-type', ['int-lit', 32]],
         ['integer', False, False, 32, [0, 4294967295, True]],
         "nat[32] → checked unsigned 32-bit [0..2^32-1]"),

        (['bits-type', ['int-lit', 8]],
         ['integer', False, False, 8, []],
         "bits[8] → unchecked unsigned 8-bit"),

        (['bits-type', ['int-lit', 32]],
         ['integer', False, False, 32, []],
         "bits[32] → unchecked unsigned 32-bit"),

        (['sbits-type', ['int-lit', 16]],
         ['integer', False, True, 16, []],
         "sbits[16] → unchecked signed 16-bit"),

        (['bool-type'],
         ['boolean', False],
         "bool → (boolean #f)"),

        (['nat-type', ['int-lit', 0], ['int-lit', 255]],
         ['integer', False, False, 8, [0, 255, True]],
         "nat[0..255] → checked unsigned 8-bit [0..255]"),

        (['nat-type', ['int-lit', 10], ['int-lit', 100]],
         ['integer', False, False, 7, [10, 100, True]],
         "nat[10..100] → checked unsigned 7-bit [10..100]"),

        (['int-type', ['int-lit', -128], ['int-lit', 127]],
         ['integer', False, True, 8, [-128, 127, True]],
         "int[-128..127] → checked signed 8-bit [-128..127]"),

        (['nat-unbounded'],
         ['integer', False, False, [], []],
         "nat (unbounded) → infinite precision unsigned"),

        (['int-unbounded'],
         ['integer', False, True, [], []],
         "int (unbounded) → infinite precision signed"),
    ]

    passed = 0
    failed = 0
    for chp3_type, expected, desc in tests:
        result = adapter.convert_type(chp3_type)
        ok = result == expected
        status = "PASS" if ok else "FAIL"
        if ok:
            passed += 1
        else:
            failed += 1
        print(f"  {status}: {desc}")
        if not ok:
            print(f"    expected: {expected}")
            print(f"    got:      {result}")

    print(f"\nType mapping: {passed}/{passed+failed} passed")
    return failed == 0


def test_type_predicates():
    """Test that cspc-compatible predicates work on our types."""
    print("\n" + "=" * 60)
    print("Type Predicate Tests")
    print("=" * 60)

    def is_integer_type(ty):
        return isinstance(ty, list) and len(ty) > 0 and ty[0] == 'integer'

    def is_boolean_type(ty):
        return isinstance(ty, list) and len(ty) > 0 and ty[0] == 'boolean'

    def get_type_width(ty):
        if is_integer_type(ty) and len(ty) > 3:
            w = ty[3]
            return w if isinstance(w, int) else -1
        if is_boolean_type(ty):
            return 1
        return -1

    def is_checked(ty):
        if is_integer_type(ty) and len(ty) > 4:
            c = ty[4]
            return isinstance(c, list) and len(c) >= 3 and c[2] == True
        return False

    tests = [
        (adapter.convert_type(['nat-sugar-type', ['int-lit', 8]]),
         "nat[8]", True, False, 8, True),
        (adapter.convert_type(['bits-type', ['int-lit', 8]]),
         "bits[8]", True, False, 8, False),
        (adapter.convert_type(['sbits-type', ['int-lit', 16]]),
         "sbits[16]", True, False, 16, False),
        (adapter.convert_type(['bool-type']),
         "bool", False, True, 1, False),
        (adapter.convert_type(['nat-type', ['int-lit', 10], ['int-lit', 100]]),
         "nat[10..100]", True, False, 7, True),
    ]

    passed = 0
    for ty, name, expect_int, expect_bool, expect_width, expect_checked in tests:
        ok = True
        if is_integer_type(ty) != expect_int:
            print(f"  FAIL: {name} integer? expected {expect_int} got {is_integer_type(ty)}")
            ok = False
        if is_boolean_type(ty) != expect_bool:
            print(f"  FAIL: {name} boolean? expected {expect_bool} got {is_boolean_type(ty)}")
            ok = False
        if get_type_width(ty) != expect_width:
            print(f"  FAIL: {name} width expected {expect_width} got {get_type_width(ty)}")
            ok = False
        if is_checked(ty) != expect_checked:
            print(f"  FAIL: {name} checked? expected {expect_checked} got {is_checked(ty)}")
            ok = False
        if ok:
            print(f"  PASS: {name}: int={is_integer_type(ty)} width={get_type_width(ty)} checked={is_checked(ty)}")
            passed += 1

    print(f"\nPredicates: {passed}/{len(tests)} passed")
    return passed == len(tests)


def test_counter_with_types():
    """Test type flow through a process: var x : nat[0..255]; x := x + 1."""
    print("\n" + "=" * 60)
    print("Counter Type Flow Test")
    print("=" * 60)

    parser = os.path.join(os.path.dirname(__file__), '..', '..',
                          'parse', 'ARM64_DARWIN', 'cast3fe')
    counter_file = os.path.join(os.path.dirname(__file__), '..', '..',
                                'designs', 'counter', 'levels', 'counter_bits.cast3')

    result = subprocess.run([parser, counter_file],
                            capture_output=True, text=True, timeout=30)
    if result.returncode != 0:
        print(f"FAIL: parse error")
        return False

    sexp = adapter.parse_sexp(result.stdout)
    chp_body = adapter.find_chp_body(sexp)
    ports = adapter.find_ports(sexp)

    cspc_body = adapter.convert_stmt(chp_body)
    port_decls = [['var1', adapter.convert_port(p)] for p in ports]
    full_body = ['sequence'] + port_decls + [cspc_body]

    print(f"cspc text0:")
    print(adapter.format_sexp(full_body))

    # Check that types are correct
    def find_var1_types(sexp, types=None):
        if types is None:
            types = {}
        if isinstance(sexp, list) and len(sexp) > 0:
            if sexp[0] == 'var1' and isinstance(sexp[1], list) and sexp[1][0] == 'decl1':
                decl = sexp[1]
                name = decl[1][1] if isinstance(decl[1], list) and decl[1][0] == 'id' else '?'
                ty = decl[2]
                types[name] = ty
            for child in sexp[1:]:
                if isinstance(child, list):
                    find_var1_types(child, types)
        return types

    var_types = find_var1_types(full_body)
    print(f"\nVariable types found:")
    for name, ty in var_types.items():
        print(f"  {name}: {adapter.format_sexp(ty)}")

    # Verify counter variable 'n' has correct type
    ok = True
    if 'n' in var_types:
        ty = var_types['n']
        if isinstance(ty, list) and ty[0] == 'integer':
            width = ty[3]
            constraints = ty[4]
            if width != 8:
                print(f"  FAIL: n width expected 8, got {width}")
                ok = False
            else:
                print(f"  PASS: n has width 8")
        else:
            print(f"  FAIL: n is not integer type: {ty}")
            ok = False
    else:
        print(f"  FAIL: variable 'n' not found")
        ok = False

    if 'Count' in var_types:
        ty = var_types['Count']
        if isinstance(ty, list) and ty[0] == 'integer':
            print(f"  PASS: Count is integer type with width {ty[3]}")
        else:
            print(f"  INFO: Count type: {ty}")

    # Verify interval seeding would work
    print(f"\nInterval seeding check:")
    for name, ty in var_types.items():
        if isinstance(ty, list) and ty[0] == 'integer':
            width = ty[3]
            signed = ty[2]
            constraints = ty[4] if len(ty) > 4 else []
            if isinstance(constraints, list) and len(constraints) >= 2:
                lo, hi = constraints[0], constraints[1]
                checked = constraints[2] if len(constraints) > 2 else False
                print(f"  {name}: range [{lo}, {hi}]"
                      f" {'(checked)' if checked else '(unchecked)'}"
                      f" width={width}")
            elif isinstance(width, int):
                if signed:
                    lo = -(2**(width-1))
                    hi = 2**(width-1) - 1
                else:
                    lo = 0
                    hi = 2**width - 1
                print(f"  {name}: range [{lo}, {hi}] (from width) width={width}")
            else:
                print(f"  {name}: unbounded")

    return ok


def main():
    ok1 = test_type_mapping()
    ok2 = test_type_predicates()
    ok3 = test_counter_with_types()

    print("\n" + "=" * 60)
    print("OVERALL RESULTS")
    print("=" * 60)
    print(f"  Type mapping:     {'PASS' if ok1 else 'FAIL'}")
    print(f"  Type predicates:  {'PASS' if ok2 else 'FAIL'}")
    print(f"  Counter flow:     {'PASS' if ok3 else 'FAIL'}")

    return 0 if (ok1 and ok2 and ok3) else 1


if __name__ == '__main__':
    sys.exit(main())
