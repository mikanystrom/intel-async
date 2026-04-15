#!/usr/bin/env python3
"""
test-adapter.py — Test the cast3c S-expression adapter.

Parses .cast3 files with cast3fe, then applies the CHP-3 → cspc
transformation rules from cast3c-adapter.scm in Python.
This validates the mapping without requiring mscheme.
"""

import subprocess
import sys
import os

# ===================================================================
# S-expression parser (reused from run-design-lint.py)
# ===================================================================

def tokenize(s):
    tokens = []
    i = 0
    while i < len(s):
        c = s[i]
        if c in ' \t\n\r':
            i += 1
        elif c == '(':
            tokens.append('(')
            i += 1
        elif c == ')':
            tokens.append(')')
            i += 1
        elif c == '"':
            j = i + 1
            while j < len(s) and s[j] != '"':
                if s[j] == '\\':
                    j += 1
                j += 1
            tokens.append(s[i:j+1])
            i = j + 1
        elif c == ';':
            while i < len(s) and s[i] != '\n':
                i += 1
        else:
            j = i
            while j < len(s) and s[j] not in ' \t\n\r()':
                j += 1
            tokens.append(s[i:j])
            i = j
    return tokens

def parse_tokens(tokens, pos):
    if pos >= len(tokens):
        return None, pos
    if tokens[pos] == '(':
        lst = []
        pos += 1
        while pos < len(tokens) and tokens[pos] != ')':
            val, pos = parse_tokens(tokens, pos)
            if val is not None:
                lst.append(val)
        if pos < len(tokens):
            pos += 1
        return lst, pos
    elif tokens[pos] == ')':
        return None, pos + 1
    else:
        tok = tokens[pos]
        if tok.startswith('"') and tok.endswith('"'):
            return tok[1:-1], pos + 1
        try:
            return int(tok), pos + 1
        except ValueError:
            try:
                return float(tok), pos + 1
            except ValueError:
                return tok, pos + 1

def parse_sexp(s):
    tokens = tokenize(s)
    result, _ = parse_tokens(tokens, 0)
    return result

# ===================================================================
# Adapter: CHP-3 → cspc (Python port of cast3c-adapter.scm)
# ===================================================================

def convert_expr(expr):
    """Convert a CHP-3 expression to cspc format."""
    if not isinstance(expr, list) or len(expr) == 0:
        return expr

    tag = expr[0]

    # Identifiers
    if tag == 'ident':
        return ['id', expr[1]]
    if tag == 'qualified':
        return ['id', f"{expr[1]}.{expr[2]}"]

    # Literals
    if tag == 'int-lit':
        return expr[1]
    if tag == 'hex-lit':
        return expr[1]
    if tag == 'bool-lit':
        return expr[1]
    if tag == 'string-lit':
        return expr[1]

    # Binary arithmetic
    op_map = {
        'add': '+', 'sub': '-', 'mul': '*', 'div': '/', 'mod': '%',
        'exp': '**',
        'eq': '==', 'ne': '!=', 'gt': '>', 'lt': '<', 'ge': '>=', 'le': '<=',
        'and': '&', 'or': '|', 'xor': '^', 'bit-and': '&', 'bit-or': '|',
        'lshift': '<<', 'rshift': '>>',
    }
    if tag in op_map and len(expr) == 3:
        return [op_map[tag], convert_expr(expr[1]), convert_expr(expr[2])]

    # Unary
    if tag == 'not':
        return ['not', convert_expr(expr[1])]
    if tag == 'neg':
        return ['-', convert_expr(expr[1])]
    if tag == 'pos':
        return convert_expr(expr[1])

    # Bit-range: (bit-range expr hi lo) → (bits expr lo hi)
    if tag == 'bit-range':
        return ['bits', convert_expr(expr[1]),
                convert_expr(expr[3]), convert_expr(expr[2])]

    # Field access
    if tag == 'field-access':
        return ['member-access', convert_expr(expr[1]), expr[2]]

    # Array access
    if tag == 'array-access':
        return ['array-access', convert_expr(expr[1]), convert_expr(expr[2])]

    # Probe
    if tag == 'probe':
        return ['probe', convert_expr(expr[1])]

    # Conditional expression
    if tag == 'if-expr':
        return ['apply', ['id', 'choose'],
                convert_expr(expr[1]), convert_expr(expr[2]), convert_expr(expr[3])]

    # Function call
    if tag == 'call':
        return ['apply', ['id', expr[1]]] + [convert_expr(a) for a in expr[2:]]

    # Pack/unpack
    if tag in ('pack', 'unpack'):
        return ['apply', ['id', tag], convert_expr(expr[1])]

    # Default: convert children
    return [expr[0]] + [convert_expr(e) for e in expr[1:]]


def _extract_int_lit(expr):
    """Extract integer value from (int-lit N) or bare number."""
    if isinstance(expr, (int, float)):
        return int(expr)
    if isinstance(expr, list) and len(expr) > 1 and expr[0] == 'int-lit':
        return expr[1]
    return None

def convert_type(ty):
    """Convert a CHP-3 type to cspc format.

    Key distinction:
      bits[W]     → (integer #f #f W ())         — unchecked, wrapping
      sbits[W]    → (integer #f #t W ())          — unchecked signed
      nat[W]      → (integer #f #f W (0 2^W-1 #t)) — checked, full range
      nat[lo..hi] → (integer #f #f W (lo hi #t))   — checked subrange
      int[lo..hi] → (integer #f #t W (lo hi #t))   — checked signed
      bool        → (boolean #f)
    """
    if not isinstance(ty, list) or len(ty) == 0:
        return ty

    tag = ty[0]

    if tag == 'nat-sugar-type':
        width = _extract_int_lit(ty[1])
        if width is not None:
            return ['integer', False, False, width, [0, 2**width - 1, True]]
        return ['integer', False, False, [], []]

    if tag == 'bits-type':
        width = _extract_int_lit(ty[1])
        if width is not None:
            return ['integer', False, False, width, []]  # unchecked
        return ['integer', False, False, [], []]

    if tag == 'sbits-type':
        width = _extract_int_lit(ty[1])
        if width is not None:
            return ['integer', False, True, width, []]  # unchecked signed
        return ['integer', False, True, [], []]

    if tag == 'nat-type':
        lo = _extract_int_lit(ty[1])
        hi = _extract_int_lit(ty[2])
        if lo is not None and hi is not None:
            # ceiling log2: bits needed to represent [0..hi]
            width = max(1, (hi).bit_length()) if hi > 0 else 1
            return ['integer', False, False, width, [lo, hi, True]]
        return ['integer', False, False, [], []]

    if tag == 'int-type':
        lo = _extract_int_lit(ty[1])
        hi = _extract_int_lit(ty[2])
        if lo is not None and hi is not None:
            # Signed range: need enough bits for two's complement
            # [-2^(W-1), 2^(W-1)-1] requires W bits
            neg_bits = ((-lo).bit_length() if lo < 0 else 0)
            pos_bits = ((hi + 1).bit_length() if hi >= 0 else 0)
            width = max(1, 1 + max(neg_bits, pos_bits) - (1 if neg_bits > 0 or pos_bits > 0 else 0))
            # Simpler: W bits for [-2^(W-1), 2^(W-1)-1]
            # Find smallest W where -2^(W-1) <= lo and hi <= 2^(W-1)-1
            width = 1
            while width < 64:
                if -(2**(width-1)) <= lo and hi <= 2**(width-1) - 1:
                    break
                width += 1
            return ['integer', False, True, width, [lo, hi, True]]
        return ['integer', False, True, [], []]

    if tag == 'bool-type':
        return ['boolean', False]

    if tag in ('nat-unbounded', 'int-unbounded'):
        return ['integer', False, tag == 'int-unbounded', [], []]

    if tag == 'named-type':
        return ['integer', False, False, [], []]

    if tag == 'qualified-type':
        return ['integer', False, False, [], []]

    return ty


def _guard_has_probe(g):
    """Check if a CHP-3 guard contains a probe expression."""
    def _has_probe(sexp):
        if not isinstance(sexp, list) or len(sexp) == 0:
            return False
        if sexp[0] == 'probe':
            return True
        return any(_has_probe(child) for child in sexp[1:] if isinstance(child, list))
    if isinstance(g, list) and g[0] == 'guard' and len(g) > 1:
        return _has_probe(g[1])
    return False

def convert_guard(g):
    """Convert a CHP-3 guard to cspc format."""
    if isinstance(g, list):
        if g[0] == 'guard':
            return [convert_expr(g[1]), convert_stmt(g[2])]
        if g[0] == 'else-guard':
            return ['else', convert_stmt(g[1])]
    return [-1, convert_stmt(g)]


def convert_stmt(stmt):
    """Convert a CHP-3 statement to cspc format."""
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
        if isinstance(body, list) and body[0] == 'nondet-if':
            return ['nondet-do'] + body[1:]
        return ['do', [-1, body]]

    if tag in ('sel', 'det-sel'):
        guards = [convert_guard(g) for g in stmt[1:]]
        has_probe = any(_guard_has_probe(g) for g in stmt[1:])
        sel_tag = 'if' if has_probe else 'local-if'
        return [sel_tag] + guards

    if tag == 'nondet-sel':
        guards = [convert_guard(g) for g in stmt[1:]]
        return ['nondet-if'] + guards

    if tag == 'send':
        return ['send', convert_expr(stmt[1]), convert_expr(stmt[2])]

    if tag == 'recv':
        return ['recv', convert_expr(stmt[1]), convert_expr(stmt[2])]

    if tag == 'assign':
        return ['assign', convert_expr(stmt[1]), convert_expr(stmt[2])]

    if tag == 'var-decl':
        return ['var1', ['decl1', ['id', stmt[1]], convert_type(stmt[2]), 'none', []]]

    if tag == 'var-decl-init':
        return ['var1', ['decl1', ['id', stmt[1]], convert_type(stmt[2]), 'none',
                         convert_expr(stmt[3])]]

    if tag == 'skip':
        return 'skip'

    if tag in ('ghost-assign', 'ghost-var-decl', 'ghost-var-decl-init'):
        return 'skip'

    if tag == 'chp':
        return convert_stmt(stmt[1])

    if tag == 'print':
        return ['eval', ['apply', ['id', 'print'], convert_expr(stmt[1])]]

    if tag == 'assert':
        return ['eval', ['apply', ['id', 'assert'], convert_expr(stmt[1])]]

    return ['eval', convert_expr(stmt)]


def convert_port(port):
    """Convert a CHP-3 port to cspc variable declaration."""
    if isinstance(port, list) and port[0] == 'port':
        name = port[1]
        dir_map = {'-': 'in', '+': 'out', '+-': 'inout'}
        direction = dir_map.get(port[2], 'none')
        ty = convert_type(port[3])
        return ['decl1', ['id', name], ty, direction, []]
    return port


def find_chp_body(sexp):
    """Recursively find the CHP body in a cast3-file."""
    if not isinstance(sexp, list) or len(sexp) == 0:
        return None
    if sexp[0] == 'chp':
        return sexp[1]
    for child in sexp[1:]:
        if isinstance(child, list):
            result = find_chp_body(child)
            if result is not None:
                return result
    return None


def find_ports(sexp):
    """Find ports from the process-type declaration."""
    if not isinstance(sexp, list) or len(sexp) == 0:
        return []
    if sexp[0] == 'process-type':
        return [p for p in sexp[1:] if isinstance(p, list) and p[0] == 'port']
    for child in sexp[1:]:
        if isinstance(child, list):
            result = find_ports(child)
            if result:
                return result
    return []


def format_sexp(sexp, indent=0):
    """Pretty-print an S-expression."""
    if not isinstance(sexp, list):
        return repr(sexp)
    if len(sexp) == 0:
        return '()'
    # Simple lists on one line
    flat = '(' + ' '.join(format_sexp(e) for e in sexp) + ')'
    if len(flat) < 70:
        return flat
    # Multi-line
    prefix = ' ' * indent
    result = '(' + format_sexp(sexp[0])
    for e in sexp[1:]:
        result += '\n' + prefix + '  ' + format_sexp(e, indent + 2)
    result += ')'
    return result


# ===================================================================
# Test runner
# ===================================================================

def test_file(filepath, parser_cmd):
    """Parse a .cast3 file and run through the adapter."""
    print(f"\n{'='*60}")
    print(f"Testing: {os.path.basename(filepath)}")
    print(f"{'='*60}")

    # Parse
    result = subprocess.run([parser_cmd, filepath],
                            capture_output=True, text=True, timeout=30)
    if result.returncode != 0:
        print(f"PARSE ERROR: {result.stderr.strip()}")
        return False

    sexp = parse_sexp(result.stdout)
    if sexp is None:
        print("Failed to parse S-expression")
        return False

    # Find CHP body and ports
    chp_body = find_chp_body(sexp)
    ports = find_ports(sexp)

    if chp_body is None:
        print("No CHP body found")
        return False

    print(f"\n--- CHP-3 input ---")
    print(format_sexp(chp_body))

    # Convert
    cspc_body = convert_stmt(chp_body)
    port_decls = [['var1', convert_port(p)] for p in ports]

    if port_decls:
        full_body = ['sequence'] + port_decls + [cspc_body]
    else:
        full_body = cspc_body

    print(f"\n--- cspc output ---")
    print(format_sexp(full_body))

    # Validate: check that key cspc node tags are present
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

    tags = collect_tags(full_body)
    print(f"\n--- cspc node tags found ---")
    print(', '.join(sorted(tags)))

    # Check for leftover CHP-3 tags that should have been converted
    chp3_only_tags = {'ident', 'int-lit', 'seq', 'par', 'sel', 'det-sel',
                      'add', 'sub', 'mul', 'eq', 'ne', 'gt', 'lt', 'ge', 'le',
                      'nat-sugar-type', 'bits-type'}
    leftover = tags & chp3_only_tags
    if leftover:
        print(f"\nWARNING: unconverted CHP-3 tags: {leftover}")
        return False

    print(f"\nPASS: all CHP-3 tags converted to cspc format")
    return True


def main():
    parser = os.path.join(os.path.dirname(__file__), '..', '..', 'parse',
                          'ARM64_DARWIN', 'cast3fe')
    if not os.path.exists(parser):
        parser = 'cast3/parse/ARM64_DARWIN/cast3fe'

    test_dir = os.path.join(os.path.dirname(__file__), '..', '..', 'tests')
    design_dir = os.path.join(os.path.dirname(__file__), '..', '..', 'designs')

    test_files = [
        os.path.join(test_dir, 'buffer.cast3'),
        os.path.join(design_dir, 'gcd', 'gcd.cast3'),
        os.path.join(design_dir, 'counter', 'levels', 'counter_bits.cast3'),
        os.path.join(design_dir, 'buf_pipeline', 'buf_pipeline.cast3'),
    ]

    passed = 0
    failed = 0
    for f in test_files:
        if os.path.exists(f):
            if test_file(f, parser):
                passed += 1
            else:
                failed += 1
        else:
            print(f"SKIP: {f} not found")

    print(f"\n{'='*60}")
    print(f"Results: {passed} passed, {failed} failed")
    print(f"{'='*60}")
    return 0 if failed == 0 else 1


if __name__ == '__main__':
    sys.exit(main())
