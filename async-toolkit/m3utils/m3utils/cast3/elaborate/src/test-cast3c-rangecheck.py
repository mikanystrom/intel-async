#!/usr/bin/env python3
"""
test-cast3c-rangecheck.py — Phase B3: Test range-check insertion.

Validates that:
1. Assignment to nat[0..255] gets a range check
2. Assignment to bits[8] does NOT get a range check
3. The range check uses the correct bounds

Implements the Scheme logic in Python (same approach as the other
cast3c test files) and checks the output against expected M3 code.

April 15, 2026 — Agent D
"""

import sys


# ===================================================================
# Python implementation of range-check logic (mirrors the Scheme code)
# ===================================================================

def checked_type(ty):
    """Returns True for nat[lo..hi] and int[lo..hi]."""
    return isinstance(ty, list) and len(ty) > 0 and ty[0] in ('nat-type', 'int-type')


def unchecked_type(ty):
    """Returns True for bits[W], sbits[W], nat[N] (sugar)."""
    return isinstance(ty, list) and len(ty) > 0 and ty[0] in ('bits-type', 'sbits-type', 'nat-sugar-type')


def unwrap_int_lit(expr):
    """Unwrap (int-lit N) to N."""
    if isinstance(expr, int):
        return expr
    if isinstance(expr, list) and len(expr) == 2 and expr[0] == 'int-lit':
        return expr[1]
    if (isinstance(expr, list) and len(expr) == 2 and expr[0] == 'neg'
            and isinstance(expr[1], list) and expr[1][0] == 'int-lit'):
        return -expr[1][1]
    return None


def type_range(ty):
    """Returns (lo, hi) for checked types, or None."""
    if not checked_type(ty):
        return None
    lo = unwrap_int_lit(ty[1])
    hi = unwrap_int_lit(ty[2])
    if lo is not None and hi is not None:
        return (lo, hi)
    return None


# Variable type registry (per procedure)
_proc_var_types = {}


def reset_proc_var_types():
    global _proc_var_types
    _proc_var_types = {}


def register_proc_var_type(var_name, type_sexp):
    _proc_var_types[var_name] = type_sexp


def lookup_proc_var_type(var_name):
    return _proc_var_types.get(var_name)


def emit_range_check(var_name, lo, hi, indent):
    """Emit M3 range-check IF statement."""
    pad = " " * (indent * 2)
    return (
        f'{pad}IF {var_name} < {lo} OR {var_name} > {hi} THEN\n'
        f'{pad}  Process.Die("Range error: {var_name} = " & Fmt.Int({var_name})'
        f' & " not in {lo}..{hi}");\n'
        f'{pad}END;'
    )


def maybe_range_check(lhs_sexp, indent):
    """Returns range-check M3 text or None."""
    if isinstance(lhs_sexp, list) and lhs_sexp[0] == 'ident':
        var_name = lhs_sexp[1]
        ty = lookup_proc_var_type(var_name)
        if ty and checked_type(ty):
            r = type_range(ty)
            if r:
                return emit_range_check(var_name, r[0], r[1], indent)
    return None


def m3_compile_expr(expr):
    """Compile CHP-3 expression to M3 (simplified)."""
    if isinstance(expr, int):
        return str(expr)
    if not isinstance(expr, list):
        return str(expr)
    tag = expr[0]
    if tag == 'ident':
        return expr[1]
    if tag == 'int-lit':
        return str(expr[1])
    if tag == 'add':
        return f"Word.Plus({m3_compile_expr(expr[1])}, {m3_compile_expr(expr[2])})"
    if tag == 'sub':
        return f"Word.Minus({m3_compile_expr(expr[1])}, {m3_compile_expr(expr[2])})"
    return f"(*?:{tag}*)"


def compile_stmt_with_rangecheck(stmt, indent=1):
    """Compile statement to M3 with range checks."""
    pad = " " * (indent * 2)

    if not isinstance(stmt, list):
        return f"{pad}(* skip *)"

    tag = stmt[0]

    if tag == 'assign':
        lhs, rhs = stmt[1], stmt[2]
        assign_text = f"{pad}{m3_compile_expr(lhs)} := {m3_compile_expr(rhs)};"
        rc = maybe_range_check(lhs, indent)
        if rc:
            return assign_text + "\n" + rc
        return assign_text

    if tag == 'seq':
        return "\n".join(compile_stmt_with_rangecheck(s, indent) for s in stmt[1:])

    if tag == 'var-decl':
        register_proc_var_type(stmt[1], stmt[2])
        return f"{pad}VAR {stmt[1]}: INTEGER;"

    return f"{pad}(* unhandled: {tag} *)"


# ===================================================================
# Tests
# ===================================================================

def test_nat_range_checked():
    """Assignment to nat[0..255] gets a range check."""
    reset_proc_var_types()
    register_proc_var_type("x", ['nat-type', ['int-lit', 0], ['int-lit', 255]])

    stmt = ['assign', ['ident', 'x'],
                       ['add', ['ident', 'x'], ['int-lit', 1]]]
    code = compile_stmt_with_rangecheck(stmt, 1)

    assert 'x := Word.Plus(x, 1);' in code, f"Missing assignment: {code}"
    assert 'IF x < 0 OR x > 255 THEN' in code, f"Missing range check: {code}"
    assert 'Process.Die(' in code, f"Missing Process.Die: {code}"
    assert 'not in 0..255' in code, f"Missing bounds in error message: {code}"
    assert 'END;' in code, f"Missing END: {code}"
    print("PASS: test_nat_range_checked")
    print(f"  Generated:\n{code}")


def test_bits_not_checked():
    """Assignment to bits[8] does NOT get a range check."""
    reset_proc_var_types()
    register_proc_var_type("y", ['bits-type', ['int-lit', 8]])

    stmt = ['assign', ['ident', 'y'],
                       ['add', ['ident', 'y'], ['int-lit', 1]]]
    code = compile_stmt_with_rangecheck(stmt, 1)

    assert 'y := Word.Plus(y, 1);' in code, f"Missing assignment: {code}"
    assert 'IF' not in code, f"Unexpected range check for bits[8]: {code}"
    assert 'Process.Die' not in code, f"Unexpected Process.Die for bits[8]: {code}"
    print("PASS: test_bits_not_checked")
    print(f"  Generated:\n{code}")


def test_correct_bounds():
    """Range check uses the correct bounds from the type."""
    reset_proc_var_types()
    register_proc_var_type("idx", ['nat-type', ['int-lit', 1], ['int-lit', 100]])

    stmt = ['assign', ['ident', 'idx'],
                       ['add', ['ident', 'idx'], ['int-lit', 1]]]
    code = compile_stmt_with_rangecheck(stmt, 1)

    assert 'IF idx < 1 OR idx > 100 THEN' in code, f"Wrong bounds: {code}"
    assert 'not in 1..100' in code, f"Wrong bounds in error message: {code}"
    print("PASS: test_correct_bounds")
    print(f"  Generated:\n{code}")


def test_int_type_checked():
    """Assignment to int[-128..127] gets a range check."""
    reset_proc_var_types()
    register_proc_var_type("s", ['int-type', ['neg', ['int-lit', 128]], ['int-lit', 127]])

    stmt = ['assign', ['ident', 's'],
                       ['sub', ['ident', 's'], ['int-lit', 1]]]
    code = compile_stmt_with_rangecheck(stmt, 1)

    assert 'IF s < -128 OR s > 127 THEN' in code, f"Missing signed range check: {code}"
    assert 'not in -128..127' in code, f"Wrong bounds in error message: {code}"
    print("PASS: test_int_type_checked")
    print(f"  Generated:\n{code}")


def test_sbits_not_checked():
    """Assignment to sbits[8] does NOT get a range check."""
    reset_proc_var_types()
    register_proc_var_type("z", ['sbits-type', ['int-lit', 8]])

    stmt = ['assign', ['ident', 'z'],
                       ['sub', ['ident', 'z'], ['int-lit', 1]]]
    code = compile_stmt_with_rangecheck(stmt, 1)

    assert 'IF' not in code, f"Unexpected range check for sbits[8]: {code}"
    print("PASS: test_sbits_not_checked")
    print(f"  Generated:\n{code}")


def test_nat_sugar_not_checked():
    """Assignment to nat[8] (sugar) does NOT get a range check."""
    reset_proc_var_types()
    register_proc_var_type("w", ['nat-sugar-type', ['int-lit', 8]])

    stmt = ['assign', ['ident', 'w'],
                       ['add', ['ident', 'w'], ['int-lit', 1]]]
    code = compile_stmt_with_rangecheck(stmt, 1)

    assert 'IF' not in code, f"Unexpected range check for nat[8]: {code}"
    print("PASS: test_nat_sugar_not_checked")
    print(f"  Generated:\n{code}")


def test_type_predicates():
    """Verify type classification predicates."""
    # Checked types
    assert checked_type(['nat-type', ['int-lit', 0], ['int-lit', 255]])
    assert checked_type(['int-type', ['int-lit', -128], ['int-lit', 127]])

    # Unchecked types
    assert unchecked_type(['bits-type', ['int-lit', 8]])
    assert unchecked_type(['sbits-type', ['int-lit', 16]])
    assert unchecked_type(['nat-sugar-type', ['int-lit', 8]])

    # Cross-check: checked types are not unchecked
    assert not unchecked_type(['nat-type', ['int-lit', 0], ['int-lit', 255]])
    assert not checked_type(['bits-type', ['int-lit', 8]])

    print("PASS: test_type_predicates")


def test_type_range_extraction():
    """Verify range extraction from type expressions."""
    r = type_range(['nat-type', ['int-lit', 0], ['int-lit', 255]])
    assert r == (0, 255), f"Expected (0, 255), got {r}"

    r = type_range(['int-type', ['neg', ['int-lit', 128]], ['int-lit', 127]])
    assert r == (-128, 127), f"Expected (-128, 127), got {r}"

    r = type_range(['bits-type', ['int-lit', 8]])
    assert r is None, f"Expected None for bits-type, got {r}"

    print("PASS: test_type_range_extraction")


def test_formal_types_registered():
    """Formals should also be registered for range checking."""
    reset_proc_var_types()

    # Simulate what cast3c-compile-procedure does for formals
    formals = [
        ['formal', 'a', '-', ['nat-type', ['int-lit', 0], ['int-lit', 255]]],
        ['formal', 'b', '+', ['bits-type', ['int-lit', 8]]],
    ]
    for f in formals:
        if f[0] == 'formal' and len(f) >= 4:
            register_proc_var_type(f[1], f[3])

    # Assignment to 'a' (checked) should get range check
    code_a = compile_stmt_with_rangecheck(
        ['assign', ['ident', 'a'], ['add', ['ident', 'a'], ['int-lit', 1]]], 1)
    assert 'IF a < 0 OR a > 255 THEN' in code_a, f"Missing check for formal a: {code_a}"

    # Assignment to 'b' (unchecked) should NOT get range check
    code_b = compile_stmt_with_rangecheck(
        ['assign', ['ident', 'b'], ['add', ['ident', 'b'], ['int-lit', 1]]], 1)
    assert 'IF' not in code_b, f"Unexpected check for formal b: {code_b}"

    print("PASS: test_formal_types_registered")


# ===================================================================
# Main
# ===================================================================

if __name__ == '__main__':
    print("=== cast3c Phase B3: Range-Check Insertion Tests ===")
    print()

    tests = [
        test_type_predicates,
        test_type_range_extraction,
        test_nat_range_checked,
        test_bits_not_checked,
        test_correct_bounds,
        test_int_type_checked,
        test_sbits_not_checked,
        test_nat_sugar_not_checked,
        test_formal_types_registered,
    ]

    passed = 0
    failed = 0
    for t in tests:
        try:
            t()
            passed += 1
        except AssertionError as e:
            print(f"FAIL: {t.__name__}: {e}")
            failed += 1
        except Exception as e:
            print(f"ERROR: {t.__name__}: {e}")
            failed += 1
        print()

    print(f"=== Results: {passed} passed, {failed} failed ===")
    sys.exit(1 if failed > 0 else 0)
