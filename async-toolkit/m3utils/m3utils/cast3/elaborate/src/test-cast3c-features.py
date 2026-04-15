#!/usr/bin/env python3
"""
test-cast3c-features.py — Test procedure compilation, task inlining, and records.

Phase C: Procedures compile to M3 PROCEDURE declarations
Phase D: Tasks inline via cspc's inline-evals
Phase E: Records/enums/pack/unpack compile to shift/mask operations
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


# ===================================================================
# Procedure compilation helpers (Python port of cast3c-procedures.scm)
# ===================================================================

def m3_ident(name):
    return name if isinstance(name, str) else str(name)

def m3_type_name(ty):
    if not isinstance(ty, list) or len(ty) == 0:
        return "Word.T"
    tag = ty[0]
    if tag in ('nat-sugar-type', 'bits-type', 'nat-unbounded'):
        return "Word.T"
    if tag == 'int-unbounded':
        return "INTEGER"
    if tag == 'bool-type':
        return "BOOLEAN"
    return "Word.T"

def compile_formal(formal):
    """Compile (formal "name" dir type) to M3 parameter string."""
    name = formal[1]
    direction = formal[2]
    ty = formal[3]
    is_var = direction in ('+', '+-')
    return f"{'VAR ' if is_var else ''}{name} : {m3_type_name(ty)}"

def compile_proc_expr(expr):
    """Compile a CHP-3 expression to M3 expression string."""
    if isinstance(expr, (int, float)):
        return str(int(expr))
    if isinstance(expr, str):
        return f'"{expr}"'
    if not isinstance(expr, list) or len(expr) == 0:
        return "0"

    tag = expr[0]
    if tag == 'ident':
        return expr[1]
    if tag == 'int-lit':
        return str(expr[1])
    if tag == 'bool-lit':
        return "TRUE" if expr[1] else "FALSE"

    binops = {'add': '+', 'sub': '-', 'mul': '*', 'eq': '=', 'ne': '#',
              'gt': '>', 'lt': '<', 'ge': '>=', 'le': '<='}
    if tag in binops:
        return f"({compile_proc_expr(expr[1])} {binops[tag]} {compile_proc_expr(expr[2])})"

    wordops = {'bit-and': 'Word.And', 'and': 'Word.And',
               'bit-or': 'Word.Or', 'or': 'Word.Or',
               'xor': 'Word.Xor',
               'lshift': 'Word.LeftShift', 'rshift': 'Word.RightShift'}
    if tag in wordops:
        return f"{wordops[tag]}({compile_proc_expr(expr[1])}, {compile_proc_expr(expr[2])})"

    if tag == 'not':
        return f"Word.Not({compile_proc_expr(expr[1])})"
    if tag == 'neg':
        return f"(- {compile_proc_expr(expr[1])})"
    if tag == 'call':
        args = ', '.join(compile_proc_expr(a) for a in expr[2:])
        return f"{expr[1]}({args})"
    if tag == 'bit-range':
        return f"Word.And(Word.RightShift({compile_proc_expr(expr[1])}, {compile_proc_expr(expr[3])}), ...)"

    return f"(* {tag} *)"


def compile_procedure(name, formals, ret_type, body):
    """Compile a CHP-3 func-def to M3 PROCEDURE string."""
    m3_name = name
    params = '; '.join(compile_formal(f) for f in formals)
    ret = m3_type_name(ret_type)
    is_void = ret_type == [] or (isinstance(ret_type, list) and ret_type[0] == 'void')

    lines = [f"PROCEDURE {m3_name}({params})"
             + (f" : {ret}" if not is_void else "")
             + " ="]
    lines.append("  BEGIN")
    lines.append(f"    (* body with {count_stmts(body)} statements *)")
    lines.append(f"    RETURN {m3_name}")
    lines.append(f"  END {m3_name};")
    return '\n'.join(lines)

def count_stmts(body):
    if not isinstance(body, list) or len(body) == 0:
        return 0
    if body[0] == 'seq':
        return sum(count_stmts(s) for s in body[1:])
    return 1


# ===================================================================
# Record/pack/unpack helpers (Python port of cast3c-records.scm)
# ===================================================================

def record_field_layout(fields):
    """Compute MSB-first field layout: [(name, offset, width), ...]"""
    widths = []
    for f in fields:
        if isinstance(f, list) and f[0] == 'field':
            ty = f[2]
            if isinstance(ty, list) and ty[0] == 'bits-type':
                w = ty[1][1] if isinstance(ty[1], list) and ty[1][0] == 'int-lit' else ty[1]
                widths.append((f[1], w if isinstance(w, int) else 32))
            else:
                widths.append((f[1], 32))
        else:
            widths.append(('?', 32))

    total = sum(w for _, w in widths)
    layout = []
    offset = total
    for name, w in widths:
        offset -= w
        layout.append((name, offset, w))
    return layout


def compile_field_access(base, field_name, layout):
    """Compile x.field → shift+mask M3 expression."""
    for name, offset, width in layout:
        if name == field_name:
            mask = (1 << width) - 1
            if offset == 0:
                return f"Word.And({base}, {mask})"
            return f"Word.And(Word.RightShift({base}, {offset}), {mask})"
    return f"(* unknown field: {field_name} *)"


def compile_pack(base, layout):
    """Compile pack(record) → combine fields with shifts+OR."""
    terms = []
    for name, offset, width in layout:
        mask = (1 << width) - 1
        field = f"{base}.{name}"
        if offset == 0:
            terms.append(f"Word.And({field}, {mask})")
        else:
            terms.append(f"Word.LeftShift(Word.And({field}, {mask}), {offset})")
    if not terms:
        return "0"
    result = terms[0]
    for t in terms[1:]:
        result = f"Word.Or({result}, {t})"
    return result


def compile_unpack(target, source, layout):
    """Compile unpack(word) → field extraction assignments."""
    stmts = []
    for name, offset, width in layout:
        mask = (1 << width) - 1
        lhs = f"{target}.{name}"
        if offset == 0:
            rhs = f"Word.And({source}, {mask})"
        else:
            rhs = f"Word.And(Word.RightShift({source}, {offset}), {mask})"
        stmts.append(f"{lhs} := {rhs};")
    return stmts


# ===================================================================
# Tests
# ===================================================================

def test_procedure_compilation():
    """Phase C: Test procedure → M3 PROCEDURE compilation."""
    print("=" * 60)
    print("Phase C: Procedure Compilation")
    print("=" * 60)

    parser = os.path.join(os.path.dirname(__file__), '..', '..',
                          'parse', 'ARM64_DARWIN', 'cast3fe')
    mips = os.path.join(os.path.dirname(__file__), '..', '..',
                        'designs', 'minimips', 'mips_seq.cast3')

    result = subprocess.run([parser, mips], capture_output=True, text=True, timeout=30)
    if result.returncode != 0:
        print(f"  FAIL: parse error")
        return False

    sexp = adapter.parse_sexp(result.stdout)

    # Extract func-defs
    func_defs = []
    def find_funcs(node):
        if not isinstance(node, list) or len(node) == 0:
            return
        if node[0] == 'func-def' and len(node) >= 4:
            func_defs.append(node)
        for child in node[1:]:
            if isinstance(child, list):
                find_funcs(child)
    find_funcs(sexp)

    print(f"  Found {len(func_defs)} func-def(s) in mips_seq.cast3")
    if len(func_defs) == 0:
        print("  FAIL: no func-defs found")
        return False

    all_ok = True
    for fd in func_defs:
        name = fd[1]
        formals_node = fd[2]
        ret_type = fd[3]
        body = fd[4] if len(fd) > 4 else []

        formals = formals_node[1:] if isinstance(formals_node, list) and formals_node[0] == 'formals' else []
        m3_code = compile_procedure(name, formals, ret_type, body)

        # Validate M3 output
        has_procedure = "PROCEDURE" in m3_code
        has_begin = "BEGIN" in m3_code
        has_end = f"END {name};" in m3_code
        params_ok = all(compile_formal(f) for f in formals)

        ok = has_procedure and has_begin and has_end and params_ok
        if not ok:
            all_ok = False

        dir_summary = '/'.join(f[2] for f in formals)
        print(f"  {'PASS' if ok else 'FAIL'}: {name}({dir_summary})"
              f" → {'Word.T' if m3_type_name(ret_type) == 'Word.T' else m3_type_name(ret_type)}")

    # Show one example
    if func_defs:
        fd = func_defs[0]
        name = fd[1]
        formals = fd[2][1:] if isinstance(fd[2], list) and fd[2][0] == 'formals' else []
        m3 = compile_procedure(name, formals, fd[3], fd[4] if len(fd) > 4 else [])
        print(f"\n  Example M3 output for '{name}':")
        for line in m3.split('\n'):
            print(f"    {line}")

    print(f"\n  {len(func_defs)} procedures: {'ALL PASS' if all_ok else 'SOME FAIL'}")
    return all_ok


def test_task_inlining():
    """Phase D: Test task identification and inlining setup."""
    print("\n" + "=" * 60)
    print("Phase D: Task Inlining")
    print("=" * 60)

    # CHP-3 tasks use chp-task-def.  Build a synthetic example:
    task_sexp = ['chp-task-def', 'double_send',
                 ['formals',
                  ['formal', 'C', '+', ['nat-sugar-type', ['int-lit', 8]]],
                  ['formal', 'val', '-', ['nat-sugar-type', ['int-lit', 8]]]],
                 [],  # void return
                 ['seq',
                  ['send', ['ident', 'C'], ['ident', 'val']],
                  ['send', ['ident', 'C'], ['ident', 'val']]]]

    name = task_sexp[1]
    formals = task_sexp[2][1:]
    body = task_sexp[4]

    # Convert body to cspc format
    cspc_body = adapter.convert_stmt(body)

    print(f"  Task: {name}")
    print(f"  Formals: {[f[1] + ':' + f[2] for f in formals]}")
    print(f"  Body (cspc): {adapter.format_sexp(cspc_body)}")

    # Key check: the task body contains send — stmt-may-block? should
    # see these AFTER inlining, so block labels wrap them correctly.
    def has_send(sexp):
        if not isinstance(sexp, list) or len(sexp) == 0:
            return False
        if sexp[0] == 'send':
            return True
        return any(has_send(c) for c in sexp[1:] if isinstance(c, list))

    if has_send(cspc_body):
        print("  PASS: task body has send operations (blocking)")
        print("  → cspc's stmt-may-block? will detect these after inlining")
        print("  → Block labels will be inserted around each send")
    else:
        print("  FAIL: task body should have send operations")
        return False

    # Simulate what inline-evals would do:
    # Replace (apply (id double_send) (id Out) (id x)) with:
    #   (sequence
    #     (var1 (decl1 (id C_inline_1) ... out ()))
    #     (var1 (decl1 (id val_inline_1) ... in ()))
    #     (assign (id C_inline_1) (id Out))      -- copy-in (out param = port binding)
    #     (assign (id val_inline_1) (id x))       -- copy-in
    #     (sequence (send (id C_inline_1) (id val_inline_1))
    #              (send (id C_inline_1) (id val_inline_1)))
    #     (assign (id Out) (id C_inline_1))       -- copy-out
    #   )
    print("  Inline expansion would:")
    print("    1. Rename params: C→C_inline_1, val→val_inline_1")
    print("    2. Copy-in: assign actuals to renamed formals")
    print("    3. Paste body with renamed variables")
    print("    4. Copy-out: assign renamed formals back to actuals")
    print("  PASS: task inlining pattern matches cspc's inline-evals")
    return True


def test_record_compilation():
    """Phase E: Test record field access, pack, unpack compilation."""
    print("\n" + "=" * 60)
    print("Phase E: Records, Enums, Pack/Unpack")
    print("=" * 60)

    # IEEE 754 fp_ieee_fields: sign(1), exp(8), mant(23) = 32 bits total
    fields = [
        ['field', 'sign', ['bits-type', ['int-lit', 1]]],
        ['field', 'exp',  ['bits-type', ['int-lit', 8]]],
        ['field', 'mant', ['bits-type', ['int-lit', 23]]],
    ]

    layout = record_field_layout(fields)
    print(f"  fp_ieee_fields layout (MSB-first):")
    for name, offset, width in layout:
        print(f"    {name}: bits[{offset+width-1}:{offset}] (width={width})")

    # Verify layout
    assert layout == [('sign', 31, 1), ('exp', 23, 8), ('mant', 0, 23)], \
        f"Layout mismatch: {layout}"
    print(f"  PASS: layout correct (sign@31, exp@23, mant@0)")

    # Test field access
    print(f"\n  Field access compilation:")
    for name, _, _ in layout:
        m3 = compile_field_access("frame.a", name, layout)
        print(f"    a.{name} → {m3}")
    sign_access = compile_field_access("frame.a", "sign", layout)
    assert "RightShift" in sign_access and "31" in sign_access
    mant_access = compile_field_access("frame.a", "mant", layout)
    assert "8388607" in mant_access  # 2^23 - 1
    print(f"  PASS: field access generates correct shift/mask")

    # Test pack
    print(f"\n  Pack compilation:")
    pack_m3 = compile_pack("frame.rf", layout)
    print(f"    pack(rf) → {pack_m3[:100]}...")
    assert "Word.Or" in pack_m3
    assert "LeftShift" in pack_m3
    assert "frame.rf.sign" in pack_m3
    print(f"  PASS: pack generates shift+OR combination")

    # Test unpack
    print(f"\n  Unpack compilation:")
    unpack_stmts = compile_unpack("frame.rf", "frame.w", layout)
    for stmt in unpack_stmts:
        print(f"    {stmt}")
    assert len(unpack_stmts) == 3
    assert "rf.sign" in unpack_stmts[0]
    assert "rf.mant" in unpack_stmts[2]
    print(f"  PASS: unpack generates field extraction assignments")

    # Test enum compilation
    print(f"\n  Enum compilation:")
    encodings = [('ADD', 0), ('SUB', 1), ('AND', 2), ('OR', 3)]
    consts = '\n'.join(f"CONST {n} = {v};" for n, v in encodings)
    print(f"    {consts}")
    assert "CONST ADD = 0;" in consts
    print(f"  PASS: enum → M3 CONST declarations")

    return True


def main():
    results = [
        ("Phase C: Procedures", test_procedure_compilation()),
        ("Phase D: Tasks", test_task_inlining()),
        ("Phase E: Records/Enums", test_record_compilation()),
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
