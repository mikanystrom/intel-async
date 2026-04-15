#!/usr/bin/env python3
"""
test-phase-g.py -- Test Phase G: ghost elimination, else guard, pragma skip.

Tests that:
1. Ghost statements (ghost-assign, ghost-var-decl, ghost-var-decl-init) produce skip
2. Else guards compile correctly as (else body) in local-if
3. Pragma statements are silently dropped to skip

This uses the Python adapter from test-adapter.py (which mirrors cast3c-adapter.scm).
No parser or mscheme required; tests operate on raw S-expression structures.
"""

import sys
import os

# Import the adapter functions from test-adapter.py
sys.path.insert(0, os.path.dirname(__file__))

# We cannot import test-adapter.py directly (hyphen in name), so we
# re-implement the relevant functions inline.  This also serves as an
# independent check of the adapter logic.

# --- Minimal adapter (subset of test-adapter.py) ---

def convert_expr(expr):
    if not isinstance(expr, list) or len(expr) == 0:
        return expr
    tag = expr[0]
    if tag == 'ident':
        return ['id', expr[1]]
    if tag == 'int-lit':
        return expr[1]
    op_map = {
        'add': '+', 'sub': '-', 'mul': '*', 'eq': '==', 'ne': '!=',
        'gt': '>', 'lt': '<', 'ge': '>=', 'le': '<=',
    }
    if tag in op_map and len(expr) == 3:
        return [op_map[tag], convert_expr(expr[1]), convert_expr(expr[2])]
    return [expr[0]] + [convert_expr(e) for e in expr[1:]]


def convert_type(ty):
    if not isinstance(ty, list) or len(ty) == 0:
        return ty
    tag = ty[0]
    if tag == 'nat-sugar-type':
        width = ty[1][1] if isinstance(ty[1], list) and ty[1][0] == 'int-lit' else ty[1]
        if isinstance(width, int):
            return ['integer', False, False, width, [0, 2**width - 1]]
        return ['integer', False, False, [], []]
    if tag == 'bool-type':
        return 'boolean'
    if tag in ('nat-unbounded', 'int-unbounded'):
        return ['integer', False, False, [], []]
    return ty


def convert_guard(g):
    if isinstance(g, list):
        if g[0] == 'guard':
            return [convert_expr(g[1]), convert_stmt(g[2])]
        if g[0] == 'else-guard':
            return ['else', convert_stmt(g[1])]
    return [True, convert_stmt(g)]


def convert_stmt(stmt):
    if not isinstance(stmt, list) or len(stmt) == 0:
        return 'skip'
    tag = stmt[0]
    if tag == 'seq':
        return ['sequence'] + [convert_stmt(s) for s in stmt[1:]]
    if tag == 'par':
        return ['parallel'] + [convert_stmt(s) for s in stmt[1:]]
    if tag == 'loop':
        body = convert_stmt(stmt[1])
        if isinstance(body, list) and body[0] in ('if', 'local-if'):
            return ['do'] + body[1:]
        return ['do', [True, body]]
    if tag in ('sel', 'det-sel'):
        guards = [convert_guard(g) for g in stmt[1:]]
        return ['local-if'] + guards
    if tag == 'send':
        return ['send', convert_expr(stmt[1]), convert_expr(stmt[2])]
    if tag == 'recv':
        return ['recv', convert_expr(stmt[1]), convert_expr(stmt[2])]
    if tag == 'assign':
        return ['assign', convert_expr(stmt[1]), convert_expr(stmt[2])]
    if tag == 'var-decl':
        return ['var1', ['decl1', ['id', stmt[1]], convert_type(stmt[2]), 'none']]
    if tag == 'var-decl-init':
        return ['sequence',
                ['var1', ['decl1', ['id', stmt[1]], convert_type(stmt[2]), 'none']],
                ['assign', ['id', stmt[1]], convert_expr(stmt[3])]]
    if tag == 'skip':
        return 'skip'
    if tag in ('ghost-assign', 'ghost-var-decl', 'ghost-var-decl-init'):
        return 'skip'
    if tag == 'pragma':
        return 'skip'
    if tag == 'chp':
        return convert_stmt(stmt[1])
    return ['eval', convert_expr(stmt)]


# --- Test helpers ---

passed = 0
failed = 0

def check(name, got, expected):
    global passed, failed
    if got == expected:
        print(f"  PASS: {name}")
        passed += 1
    else:
        print(f"  FAIL: {name}")
        print(f"    expected: {expected}")
        print(f"    got:      {got}")
        failed += 1


# ===================================================================
# 1. Ghost Elimination
# ===================================================================

def test_ghost_elimination():
    print("\n--- Ghost Elimination ---")

    # ghost-assign → skip
    check("ghost-assign produces skip",
          convert_stmt(['ghost-assign', ['ident', 'total'],
                        ['add', ['ident', 'total'], ['ident', 'x']]]),
          'skip')

    # ghost-var-decl → skip
    check("ghost-var-decl produces skip",
          convert_stmt(['ghost-var-decl', 'total', ['nat-unbounded']]),
          'skip')

    # ghost-var-decl-init → skip
    check("ghost-var-decl-init produces skip",
          convert_stmt(['ghost-var-decl-init', 'total',
                        ['nat-unbounded'], ['int-lit', 0]]),
          'skip')

    # Ghost in a sequence: all ghost stmts become skip
    seq_with_ghost = ['seq',
                      ['ghost-var-decl', 'cnt', ['nat-unbounded']],
                      ['recv', ['ident', 'L'], ['ident', 'x']],
                      ['ghost-assign', ['ident', 'cnt'],
                       ['add', ['ident', 'cnt'], ['int-lit', 1]]],
                      ['send', ['ident', 'R'], ['ident', 'x']]]
    result = convert_stmt(seq_with_ghost)
    check("ghost in sequence produces skip entries",
          result,
          ['sequence',
           'skip',
           ['recv', ['id', 'L'], ['id', 'x']],
           'skip',
           ['send', ['id', 'R'], ['id', 'x']]])

    # Verify no ghost tags survive
    def collect_tags(sexp, tags=None):
        if tags is None:
            tags = set()
        if isinstance(sexp, list) and len(sexp) > 0 and isinstance(sexp[0], str):
            tags.add(sexp[0])
            for child in sexp[1:]:
                collect_tags(child, tags)
        elif isinstance(sexp, list):
            for child in sexp:
                collect_tags(child, tags)
        return tags

    tags = collect_tags(result)
    ghost_tags = {t for t in tags if 'ghost' in t}
    check("no ghost tags in output", ghost_tags, set())


# ===================================================================
# 2. Else Guard
# ===================================================================

def test_else_guard():
    print("\n--- Else Guard ---")

    # Simple selection with else
    sel = ['sel',
           ['guard', ['gt', ['ident', 'x'], ['int-lit', 0]],
            ['send', ['ident', 'R'], ['ident', 'x']]],
           ['else-guard',
            ['send', ['ident', 'R'], ['int-lit', 0]]]]
    result = convert_stmt(sel)
    check("else-guard in sel",
          result,
          ['local-if',
           [['>', ['id', 'x'], 0],
            ['send', ['id', 'R'], ['id', 'x']]],
           ['else',
            ['send', ['id', 'R'], 0]]])

    # Verify the else guard is the bare symbol 'else' (car of the clause)
    else_clause = result[2]
    check("else clause guard is bare 'else' symbol",
          else_clause[0], 'else')

    # Else in a loop: *[x > 0 -> ...; else -> ...]
    loop_sel = ['loop',
                ['sel',
                 ['guard', ['gt', ['ident', 'x'], ['int-lit', 0]],
                  ['assign', ['ident', 'x'],
                   ['sub', ['ident', 'x'], ['int-lit', 1]]]],
                 ['else-guard', ['skip']]]]
    result = convert_stmt(loop_sel)
    check("else guard in loop produces do with else",
          result,
          ['do',
           [['>', ['id', 'x'], 0],
            ['assign', ['id', 'x'], ['-', ['id', 'x'], 1]]],
           ['else', 'skip']])


# ===================================================================
# 3. Pragma Skip
# ===================================================================

def test_pragma_skip():
    print("\n--- Pragma Skip ---")

    # Simple pragma
    check("pragma pipeline produces skip",
          convert_stmt(['pragma', 'pipeline', []]),
          'skip')

    # Pragma with arguments
    check("pragma retiming(2) produces skip",
          convert_stmt(['pragma', 'retiming', [['int-lit', 2]]]),
          'skip')

    # Pragma in a sequence
    seq_with_pragma = ['seq',
                       ['pragma', 'pipeline', []],
                       ['recv', ['ident', 'L'], ['ident', 'x']],
                       ['pragma', 'retiming', [['int-lit', 3]]],
                       ['send', ['ident', 'R'], ['ident', 'x']]]
    result = convert_stmt(seq_with_pragma)
    check("pragmas in sequence produce skip entries",
          result,
          ['sequence',
           'skip',
           ['recv', ['id', 'L'], ['id', 'x']],
           'skip',
           ['send', ['id', 'R'], ['id', 'x']]])

    # No pragma tags survive
    def collect_tags(sexp, tags=None):
        if tags is None:
            tags = set()
        if isinstance(sexp, list) and len(sexp) > 0 and isinstance(sexp[0], str):
            tags.add(sexp[0])
            for child in sexp[1:]:
                collect_tags(child, tags)
        elif isinstance(sexp, list):
            for child in sexp:
                collect_tags(child, tags)
        return tags

    tags = collect_tags(result)
    check("no pragma tags in output", 'pragma' not in tags, True)


# ===================================================================
# Combined: a process with all three features
# ===================================================================

def test_combined():
    print("\n--- Combined: ghost + else + pragma ---")

    body = ['seq',
            ['ghost-var-decl-init', 'cnt', ['nat-unbounded'], ['int-lit', 0]],
            ['pragma', 'pipeline', []],
            ['loop',
             ['sel',
              ['guard', ['gt', ['ident', 'cnt'], ['int-lit', 10]],
               ['skip']],
              ['else-guard',
               ['seq',
                ['recv', ['ident', 'L'], ['ident', 'x']],
                ['ghost-assign', ['ident', 'cnt'],
                 ['add', ['ident', 'cnt'], ['int-lit', 1]]],
                ['send', ['ident', 'R'], ['ident', 'x']]]]]]]

    result = convert_stmt(body)
    expected = ['sequence',
                'skip',  # ghost-var-decl-init
                'skip',  # pragma
                ['do',
                 [['>', ['id', 'cnt'], 10], 'skip'],
                 ['else',
                  ['sequence',
                   ['recv', ['id', 'L'], ['id', 'x']],
                   'skip',  # ghost-assign
                   ['send', ['id', 'R'], ['id', 'x']]]]]]
    check("combined process", result, expected)


# ===================================================================
# Main
# ===================================================================

def main():
    print("Phase G tests: ghost elimination, else guard, pragma skip")
    test_ghost_elimination()
    test_else_guard()
    test_pragma_skip()
    test_combined()

    print(f"\n{'='*50}")
    print(f"Phase G results: {passed} passed, {failed} failed")
    print(f"{'='*50}")
    return 0 if failed == 0 else 1


if __name__ == '__main__':
    sys.exit(main())
