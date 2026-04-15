#!/usr/bin/env python3
"""
test-cast3c-procedures.py — Phase C1+C2: Test procedure compilation.

Validates the CHP-3 procedure → M3 PROCEDURE compilation pipeline
by implementing the Scheme logic in Python (same approach as
test-adapter.py) and checking the output against expected M3 code.

April 15, 2026 — Agent D
"""

import sys
import os

# ===================================================================
# Python implementation of cast3c-procedures.scm logic
# ===================================================================

def m3_type_name(ty):
    """Map a CHP-3 type S-expression to an M3 type name."""
    if not isinstance(ty, list) or len(ty) == 0:
        return "INTEGER"
    tag = ty[0]
    if tag in ('nat-sugar-type', 'bits-type', 'sbits-type',
               'nat-type', 'int-type', 'nat-unbounded', 'int-unbounded',
               'named-type', 'qualified-type'):
        return "INTEGER"
    if tag == 'bool-type':
        return "BOOLEAN"
    return "INTEGER"


def m3_escape_ident(name):
    """Escape a CHP-3 identifier for M3."""
    return name.replace('-', '_')


def m3_compile_expr(expr):
    """Compile a CHP-3 expression to an M3 expression string."""
    if isinstance(expr, int):
        return str(expr)
    if isinstance(expr, str):
        return f'"{expr}"'
    if isinstance(expr, bool):
        return "TRUE" if expr else "FALSE"
    if not isinstance(expr, list) or len(expr) == 0:
        return "0"

    tag = expr[0]

    if tag == 'ident':
        return m3_escape_ident(expr[1])
    if tag == 'qualified':
        return f"{expr[1]}.{expr[2]}"
    if tag == 'int-lit':
        return str(expr[1])
    if tag == 'hex-lit':
        return f"16_{expr[1]:X}"
    if tag == 'bool-lit':
        return "TRUE" if expr[1] else "FALSE"

    # Binary arithmetic → M3 infix
    binop_map = {
        'add': '+', 'sub': '-', 'mul': '*', 'div': 'DIV', 'mod': 'MOD',
        'eq': '=', 'ne': '#', 'gt': '>', 'lt': '<', 'ge': '>=', 'le': '<=',
    }
    if tag in binop_map and len(expr) == 3:
        a = m3_compile_expr(expr[1])
        b = m3_compile_expr(expr[2])
        return f"({a} {binop_map[tag]} {b})"

    # Bitwise → Word operations
    word_map = {
        'and': 'Word.And', 'or': 'Word.Or', 'xor': 'Word.Xor',
        'bit-and': 'Word.And', 'bit-or': 'Word.Or',
        'lshift': 'Word.Shift',
    }
    if tag in word_map and len(expr) == 3:
        a = m3_compile_expr(expr[1])
        b = m3_compile_expr(expr[2])
        return f"{word_map[tag]}({a}, {b})"

    if tag == 'rshift' and len(expr) == 3:
        a = m3_compile_expr(expr[1])
        b = m3_compile_expr(expr[2])
        return f"Word.Shift({a}, -({b}))"

    # Unary
    if tag == 'not':
        return f"Word.Not({m3_compile_expr(expr[1])})"
    if tag == 'neg':
        return f"(-{m3_compile_expr(expr[1])})"
    if tag == 'pos':
        return m3_compile_expr(expr[1])

    # Function call
    if tag == 'call':
        name = m3_escape_ident(expr[1])
        args = ", ".join(m3_compile_expr(a) for a in expr[2:])
        return f"{name}({args})"

    return f"(* expr: {tag} *) 0"


def m3_compile_stmt(stmt, indent=2):
    """Compile a CHP-3 statement to M3 statement lines."""
    pad = " " * indent
    if not isinstance(stmt, list) or len(stmt) == 0:
        if stmt == 'skip':
            return [f"{pad}(* skip *)"]
        return [f"{pad}(* unknown *)"]

    tag = stmt[0]

    if tag == 'seq':
        lines = []
        for s in stmt[1:]:
            lines.extend(m3_compile_stmt(s, indent))
        return lines

    if tag == 'assign':
        lhs = m3_compile_expr(stmt[1])
        rhs = m3_compile_expr(stmt[2])
        return [f"{pad}{lhs} := {rhs};"]

    if tag == 'var-decl':
        name = m3_escape_ident(stmt[1])
        ty = m3_type_name(stmt[2])
        return [f"{pad}VAR {name}: {ty};"]

    if tag == 'var-decl-init':
        name = m3_escape_ident(stmt[1])
        ty = m3_type_name(stmt[2])
        val = m3_compile_expr(stmt[3])
        return [f"{pad}VAR {name}: {ty} := {val};"]

    if tag in ('sel', 'det-sel'):
        return m3_compile_if_chain(stmt[1:], indent)

    if tag == 'loop':
        body = m3_compile_stmt(stmt[1], indent + 2)
        return [f"{pad}LOOP"] + body + [f"{pad}END;"]

    if tag == 'call':
        name = m3_escape_ident(stmt[1])
        args = ", ".join(m3_compile_expr(a) for a in stmt[2:])
        return [f"{pad}{name}({args});"]

    if tag in ('ghost-assign', 'ghost-var-decl', 'ghost-var-decl-init',
               'chp-proc-def', 'chp-task-def'):
        return []

    if tag == 'skip':
        return [f"{pad}(* skip *)"]

    return [f"{pad}(* unhandled: {tag} *)"]


def m3_compile_if_chain(guards, indent):
    """Compile guard chain to IF/ELSIF/ELSE."""
    pad = " " * indent
    lines = []
    first = True
    for g in guards:
        if isinstance(g, list) and g[0] == 'guard':
            cond = m3_compile_expr(g[1])
            body = m3_compile_stmt(g[2], indent + 2)
            kw = "IF" if first else "ELSIF"
            lines.append(f"{pad}{kw} {cond} THEN")
            lines.extend(body)
            first = False
        elif isinstance(g, list) and g[0] == 'else-guard':
            body = m3_compile_stmt(g[1], indent + 2)
            lines.append(f"{pad}ELSE")
            lines.extend(body)
    lines.append(f"{pad}END;")
    return lines


def m3_formal(formal):
    """Convert a formal parameter to M3 formal string."""
    if not isinstance(formal, list) or formal[0] != 'formal':
        return "x: INTEGER"
    name = formal[1]
    direction = formal[2]
    ty = formal[3] if len(formal) > 3 else ['nat-unbounded']
    m3ty = m3_type_name(ty)
    m3name = m3_escape_ident(name)
    if direction in ('+', '+-'):
        return f"VAR {m3name}: {m3ty}"
    return f"{m3name}: {m3ty}"


def m3_formals(formals_node):
    """Format formal parameter list."""
    if isinstance(formals_node, list) and formals_node[0] == 'formals':
        params = [m3_formal(f) for f in formals_node[1:]]
        return "; ".join(params)
    return ""


def compile_procedure(proc_def):
    """Compile a chp-proc-def to M3 PROCEDURE lines."""
    name = proc_def[1]
    formals = proc_def[2]
    ret_type = proc_def[3]
    body = proc_def[4]
    m3name = m3_escape_ident(name)
    m3params = m3_formals(formals)

    has_return = (isinstance(ret_type, list) and len(ret_type) > 0
                  and ret_type[0] not in ('void', 'void-type'))
    m3ret = f": {m3_type_name(ret_type)}" if has_return else ""

    sig = f"PROCEDURE {m3name}({m3params}){m3ret} ="
    body_lines = m3_compile_stmt(body, 4)

    return [sig, "  BEGIN"] + body_lines + [f"  END {m3name};", ""]


def extract_procedures(sexp):
    """Walk S-expression and collect chp-proc-def nodes."""
    result = []
    def walk(node):
        if not isinstance(node, list):
            return
        if len(node) > 0 and node[0] == 'chp-proc-def':
            result.append(node)
        else:
            for child in node[1:]:
                if isinstance(child, list):
                    walk(child)
    walk(sexp)
    return result


# ===================================================================
# Test cases
# ===================================================================

def test_simple_add():
    """
    procedure add_one(-x : nat[8], +y : nat[8])
      y := x + 1
    end
    """
    proc = ['chp-proc-def', 'add_one',
            ['formals',
             ['formal', 'x', '-', ['nat-sugar-type', ['int-lit', 8]]],
             ['formal', 'y', '+', ['nat-sugar-type', ['int-lit', 8]]]],
            ['void'],
            ['assign', ['ident', 'y'],
                       ['add', ['ident', 'x'], ['int-lit', 1]]]]

    lines = compile_procedure(proc)
    code = "\n".join(lines)

    assert 'PROCEDURE add_one(' in code, f"Missing PROCEDURE header: {code}"
    assert 'x: INTEGER' in code, f"Missing VALUE param x: {code}"
    assert 'VAR y: INTEGER' in code, f"Missing VAR param y: {code}"
    assert 'y := (x + 1);' in code, f"Missing assignment: {code}"
    assert 'END add_one;' in code, f"Missing END: {code}"
    print("PASS: test_simple_add")
    print(f"  Generated:\n{code}")


def test_bidirectional_param():
    """
    procedure swap(+-x : nat[8], +-y : nat[8])
      var t : nat[8]
      t := x; x := y; y := t
    end
    """
    proc = ['chp-proc-def', 'swap',
            ['formals',
             ['formal', 'x', '+-', ['nat-sugar-type', ['int-lit', 8]]],
             ['formal', 'y', '+-', ['nat-sugar-type', ['int-lit', 8]]]],
            ['void'],
            ['seq',
             ['var-decl', 't', ['nat-sugar-type', ['int-lit', 8]]],
             ['assign', ['ident', 't'], ['ident', 'x']],
             ['assign', ['ident', 'x'], ['ident', 'y']],
             ['assign', ['ident', 'y'], ['ident', 't']]]]

    lines = compile_procedure(proc)
    code = "\n".join(lines)

    assert 'VAR x: INTEGER' in code, f"Missing VAR x (bidirectional): {code}"
    assert 'VAR y: INTEGER' in code, f"Missing VAR y (bidirectional): {code}"
    assert 'VAR t: INTEGER;' in code, f"Missing local var t: {code}"
    assert 't := x;' in code, f"Missing t := x: {code}"
    assert 'x := y;' in code, f"Missing x := y: {code}"
    assert 'y := t;' in code, f"Missing y := t: {code}"
    print("PASS: test_bidirectional_param")
    print(f"  Generated:\n{code}")


def test_conditional():
    """
    procedure clamp(-x : nat[8], -max_val : nat[8], +y : nat[8])
      [x > max_val -> y := max_val
      [] else -> y := x
      ]
    end
    """
    proc = ['chp-proc-def', 'clamp',
            ['formals',
             ['formal', 'x', '-', ['nat-sugar-type', ['int-lit', 8]]],
             ['formal', 'max_val', '-', ['nat-sugar-type', ['int-lit', 8]]],
             ['formal', 'y', '+', ['nat-sugar-type', ['int-lit', 8]]]],
            ['void'],
            ['sel',
             ['guard', ['gt', ['ident', 'x'], ['ident', 'max_val']],
              ['assign', ['ident', 'y'], ['ident', 'max_val']]],
             ['else-guard',
              ['assign', ['ident', 'y'], ['ident', 'x']]]]]

    lines = compile_procedure(proc)
    code = "\n".join(lines)

    assert 'IF (x > max_val) THEN' in code, f"Missing IF: {code}"
    assert 'y := max_val;' in code, f"Missing then branch: {code}"
    assert 'ELSE' in code, f"Missing ELSE: {code}"
    assert 'y := x;' in code, f"Missing else branch: {code}"
    assert 'END;' in code, f"Missing END: {code}"
    print("PASS: test_conditional")
    print(f"  Generated:\n{code}")


def test_bitwise():
    """
    procedure mask_low(-x : bits[8], +y : bits[8])
      y := x and 0x0F
    end
    """
    proc = ['chp-proc-def', 'mask_low',
            ['formals',
             ['formal', 'x', '-', ['bits-type', ['int-lit', 8]]],
             ['formal', 'y', '+', ['bits-type', ['int-lit', 8]]]],
            ['void'],
            ['assign', ['ident', 'y'],
                       ['and', ['ident', 'x'], ['hex-lit', 15]]]]

    lines = compile_procedure(proc)
    code = "\n".join(lines)

    assert 'Word.And(x, 16_F)' in code, f"Missing Word.And: {code}"
    print("PASS: test_bitwise")
    print(f"  Generated:\n{code}")


def test_bool_param():
    """
    procedure set_flag(-cond : bool, +flag : bool)
      flag := cond
    end
    """
    proc = ['chp-proc-def', 'set_flag',
            ['formals',
             ['formal', 'cond', '-', ['bool-type']],
             ['formal', 'flag', '+', ['bool-type']]],
            ['void'],
            ['assign', ['ident', 'flag'], ['ident', 'cond']]]

    lines = compile_procedure(proc)
    code = "\n".join(lines)

    assert 'cond: BOOLEAN' in code, f"Missing BOOLEAN input: {code}"
    assert 'VAR flag: BOOLEAN' in code, f"Missing VAR BOOLEAN output: {code}"
    print("PASS: test_bool_param")
    print(f"  Generated:\n{code}")


def test_procedure_call():
    """
    procedure double(-x : nat[8], +y : nat[8])
      add_one(x, y); add_one(y, y)
    end
    """
    proc = ['chp-proc-def', 'double',
            ['formals',
             ['formal', 'x', '-', ['nat-sugar-type', ['int-lit', 8]]],
             ['formal', 'y', '+', ['nat-sugar-type', ['int-lit', 8]]]],
            ['void'],
            ['seq',
             ['call', 'add_one', ['ident', 'x'], ['ident', 'y']],
             ['call', 'add_one', ['ident', 'y'], ['ident', 'y']]]]

    lines = compile_procedure(proc)
    code = "\n".join(lines)

    assert 'add_one(x, y);' in code, f"Missing first call: {code}"
    assert 'add_one(y, y);' in code, f"Missing second call: {code}"
    print("PASS: test_procedure_call")
    print(f"  Generated:\n{code}")


def test_extract_from_tree():
    """Test extracting procedures from a full S-expression tree."""
    sexp = ['cast3-file',
            ['module', 'TestMod',
             ['reveal',
              ['process-type',
               ['port', 'A', '-', ['nat-sugar-type', ['int-lit', 8]]],
               ['port', 'B', '+', ['nat-sugar-type', ['int-lit', 8]]]],
              ['chp',
               ['seq',
                ['chp-proc-def', 'inc',
                 ['formals',
                  ['formal', 'x', '-', ['nat-sugar-type', ['int-lit', 8]]],
                  ['formal', 'y', '+', ['nat-sugar-type', ['int-lit', 8]]]],
                 ['void'],
                 ['assign', ['ident', 'y'],
                            ['add', ['ident', 'x'], ['int-lit', 1]]]],
                ['chp-proc-def', 'dec',
                 ['formals',
                  ['formal', 'x', '-', ['nat-sugar-type', ['int-lit', 8]]],
                  ['formal', 'y', '+', ['nat-sugar-type', ['int-lit', 8]]]],
                 ['void'],
                 ['assign', ['ident', 'y'],
                            ['sub', ['ident', 'x'], ['int-lit', 1]]]],
                ['loop',
                 ['seq',
                  ['recv', ['ident', 'A'], ['ident', 'v']],
                  ['call', 'inc', ['ident', 'v'], ['ident', 'w']],
                  ['send', ['ident', 'B'], ['ident', 'w']]]]]]]]]

    procs = extract_procedures(sexp)
    assert len(procs) == 2, f"Expected 2 procedures, got {len(procs)}"
    assert procs[0][1] == 'inc', f"First proc should be 'inc', got {procs[0][1]}"
    assert procs[1][1] == 'dec', f"Second proc should be 'dec', got {procs[1][1]}"

    # Compile all
    all_lines = []
    for p in procs:
        all_lines.extend(compile_procedure(p))
    code = "\n".join(all_lines)

    assert 'PROCEDURE inc(' in code
    assert 'PROCEDURE dec(' in code
    assert 'y := (x + 1);' in code
    assert 'y := (x - 1);' in code
    print("PASS: test_extract_from_tree")
    print(f"  Found {len(procs)} procedures")


def test_no_procedures():
    """Test that no-procedure designs produce empty output."""
    sexp = ['cast3-file',
            ['module', 'Simple',
             ['reveal',
              ['process-type',
               ['port', 'A', '-', ['nat-sugar-type', ['int-lit', 8]]]],
              ['chp',
               ['loop',
                ['recv', ['ident', 'A'], ['ident', 'v']]]]]]]

    procs = extract_procedures(sexp)
    assert len(procs) == 0, f"Expected 0 procedures, got {len(procs)}"
    print("PASS: test_no_procedures")


def test_hyphenated_name():
    """Test that hyphenated identifiers are escaped to underscores."""
    proc = ['chp-proc-def', 'add-one',
            ['formals',
             ['formal', 'in-val', '-', ['nat-sugar-type', ['int-lit', 8]]],
             ['formal', 'out-val', '+', ['nat-sugar-type', ['int-lit', 8]]]],
            ['void'],
            ['assign', ['ident', 'out-val'],
                       ['add', ['ident', 'in-val'], ['int-lit', 1]]]]

    lines = compile_procedure(proc)
    code = "\n".join(lines)

    assert 'PROCEDURE add_one(' in code, f"Hyphen not escaped in proc name: {code}"
    assert 'in_val: INTEGER' in code, f"Hyphen not escaped in param: {code}"
    assert 'VAR out_val: INTEGER' in code, f"Hyphen not escaped in VAR param: {code}"
    print("PASS: test_hyphenated_name")


# ===================================================================
# Main
# ===================================================================

if __name__ == '__main__':
    print("=== cast3c Phase C1+C2: Procedure Compilation Tests ===")
    print()

    tests = [
        test_simple_add,
        test_bidirectional_param,
        test_conditional,
        test_bitwise,
        test_bool_param,
        test_procedure_call,
        test_extract_from_tree,
        test_no_procedures,
        test_hyphenated_name,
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
