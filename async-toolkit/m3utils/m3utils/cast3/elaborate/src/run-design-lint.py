#!/usr/bin/env python3
"""
run-design-lint.py — Python re-implementation of design-lint.scm checks.

Parses S-expression output from cast3fe and runs the 8 CHP-3 style checks.
Produces per-file violation counts and details.
"""

import subprocess
import sys
import os
import re
from pathlib import Path

# ===================================================================
# S-expression parser
# ===================================================================

def parse_sexp(s):
    """Parse an S-expression string into nested Python lists/strings/ints."""
    tokens = tokenize(s)
    result, _ = parse_tokens(tokens, 0)
    return result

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
            # string literal
            j = i + 1
            while j < len(s) and s[j] != '"':
                if s[j] == '\\':
                    j += 1
                j += 1
            tokens.append(s[i:j+1])
            i = j + 1
        elif c == ';':
            # comment to end of line
            while i < len(s) and s[i] != '\n':
                i += 1
        else:
            # atom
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
            pos += 1  # skip ')'
        return lst, pos
    elif tokens[pos] == ')':
        return None, pos + 1
    else:
        tok = tokens[pos]
        # Try to parse as number
        if tok.startswith('"') and tok.endswith('"'):
            return tok[1:-1], pos + 1  # strip quotes
        try:
            return int(tok), pos + 1
        except ValueError:
            try:
                return float(tok), pos + 1
            except ValueError:
                return tok, pos + 1

# ===================================================================
# S-expression walkers
# ===================================================================

def walk_sexp(sexp, visitor, context=""):
    """Walk all nodes, calling visitor(node, context) on each list node."""
    if isinstance(sexp, list):
        visitor(sexp, context)
        for child in sexp[1:]:
            if isinstance(child, list):
                walk_sexp(child, visitor, context)

def collect_nodes(sexp, tag):
    """Collect all list nodes whose first element matches tag."""
    result = []
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 0 and node[0] == tag:
            result.append(node)
    walk_sexp(sexp, visitor)
    return result

# ===================================================================
# Context gathering
# ===================================================================

def is_types_interface(sexp):
    """Check if this file is a types-only interface (no module, no process-type)."""
    has_module = [False]
    has_process_type = [False]
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 0:
            if node[0] == 'module':
                has_module[0] = True
            if node[0] == 'process-type':
                has_process_type[0] = True
    walk_sexp(sexp, visitor)
    return not has_module[0] and not has_process_type[0]

def get_interface_names(sexp):
    names = []
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 1:
            if node[0] in ('interface', 'generic-interface') and isinstance(node[1], str):
                names.append(node[1])
    walk_sexp(sexp, visitor)
    return names

def collect_type_defs(sexp):
    """Returns list of (name, type-expr) tuples."""
    types = []
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 2 and node[0] == 'type-def' and isinstance(node[1], str):
            types.append((node[1], node[2]))
    walk_sexp(sexp, visitor)
    return types

def collect_enum_types(sexp):
    """Returns dict of enum_name -> [val1, val2, ...]."""
    enums = {}
    for name, texp in collect_type_defs(sexp):
        if isinstance(texp, list) and len(texp) > 0 and texp[0] == 'enum-type':
            enums[name] = texp[1:]
    return enums

def build_bits_to_name_map(sexp):
    """Build mapping from bit-width -> named type."""
    mapping = {}
    for name, texp in collect_type_defs(sexp):
        if isinstance(texp, list) and len(texp) > 1:
            if texp[0] in ('bits-type', 'nat-sugar-type'):
                if isinstance(texp[1], list) and len(texp[1]) > 1 and texp[1][0] == 'int-lit':
                    width = texp[1][1]
                    mapping[width] = name
    return mapping

def collect_var_types(sexp):
    """Returns list of (name, type-expr)."""
    vars_ = []
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 2:
            if node[0] in ('var-decl', 'var-decl-init') and isinstance(node[1], str):
                vars_.append((node[1], node[2]))
    walk_sexp(sexp, visitor)
    return vars_

def collect_proc_defs(sexp):
    procs = []
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 1:
            if node[0] in ('func-def', 'chp-proc-def', 'chp-task-def') and isinstance(node[1], str):
                procs.append(node)
    walk_sexp(sexp, visitor)
    return procs

def collect_represents(sexp):
    reps = []
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 2:
            if node[0] == 'represents-decl':
                reps.append(node)
            elif node[0] == 'type-def' and isinstance(node[2], list) and len(node[2]) > 0 and node[2][0] == 'represents-type':
                reps.append(['represents-decl', node[1], node[2]])
    walk_sexp(sexp, visitor)
    return reps

# ===================================================================
# Checks
# ===================================================================

def check_numeric_in_chp(chp_sexp, context, violations):
    """Check 1: Flag int-lit values other than 0 and 1 in CHP bodies."""
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 1 and node[0] == 'int-lit':
            val = node[1]
            if isinstance(val, (int, float)) and val != 0 and val != 1:
                violations.append(('warning', f'process {context}',
                    f'numeric literal {val} -- should be a named constant'))
    walk_sexp(chp_sexp, visitor, context)

def check_raw_bits(sexp, bits_map, context, violations):
    """Check 7: Flag bits[N] or nat[N] where a named type with that width exists."""
    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 1:
            if node[0] in ('bits-type', 'nat-sugar-type'):
                if isinstance(node[1], list) and len(node[1]) > 1 and node[1][0] == 'int-lit':
                    width = node[1][1]
                    if width in bits_map:
                        prefix = 'bits[' if node[0] == 'bits-type' else 'nat['
                        violations.append(('warning', ctx or context,
                            f"{prefix}{width}] -- use '{bits_map[width]}'"))
    walk_sexp(sexp, visitor, context)

def check_param_count(sexp, context, violations):
    """Check 8: Flag procedures with >6 parameters."""
    for proc in collect_proc_defs(sexp):
        name = proc[1]
        formals_nodes = collect_nodes(proc, 'formals')
        for fn in formals_nodes:
            nparams = len(fn) - 1  # subtract 'formals' tag
            if nparams > 6:
                violations.append(('warning', f'{proc[0]} {name}',
                    f'has {nparams} parameters (max 6) -- consider decomposing'))

def check_param_directions(sexp, context, violations):
    """Check 4: Flag parameter direction misuse."""
    for proc in collect_proc_defs(sexp):
        name = proc[1]
        formals_nodes = collect_nodes(proc, 'formals')
        if not formals_nodes:
            continue
        formals = formals_nodes[0][1:]  # skip 'formals' tag

        # Collect reads and writes in the body
        body_rest = proc[3:] if len(proc) > 3 else []
        all_reads = set()
        all_writes = set()
        for part in body_rest:
            def read_visitor(node, ctx):
                if isinstance(node, list) and len(node) > 1 and node[0] == 'ident' and isinstance(node[1], str):
                    all_reads.add(node[1])
            walk_sexp(part, read_visitor)
            def write_visitor(node, ctx):
                if isinstance(node, list) and len(node) > 2 and node[0] == 'assign':
                    lhs = node[1]
                    if isinstance(lhs, list) and len(lhs) > 1 and lhs[0] == 'ident' and isinstance(lhs[1], str):
                        all_writes.add(lhs[1])
            walk_sexp(part, write_visitor)

        for formal in formals:
            if isinstance(formal, list) and len(formal) > 2 and formal[0] == 'formal' and isinstance(formal[1], str):
                fname = formal[1]
                direction = formal[2]
                is_read = fname in all_reads
                is_written = fname in all_writes
                if direction == '-' and not is_read:
                    violations.append(('warning', f'procedure {name}',
                        f"READONLY parameter '{fname}' is never read -- dead parameter?"))
                elif direction == '+-':
                    if is_read and not is_written:
                        violations.append(('warning', f'procedure {name}',
                            f"VAR parameter '{fname}' is only read -- should be READONLY (-)"))
                    elif not is_read and is_written:
                        violations.append(('warning', f'procedure {name}',
                            f"VAR parameter '{fname}' is only written -- should be output (+)"))

def check_enum_comparisons(sexp, enum_types, var_types, context, violations):
    """Check 3: Flag numeric comparison on enum variables."""
    enum_vars = set()
    for vname, vtype in var_types:
        if isinstance(vtype, list) and len(vtype) > 1 and vtype[0] == 'named-type':
            if isinstance(vtype[1], str) and vtype[1] in enum_types:
                enum_vars.add(vname)

    def visitor(node, ctx):
        if isinstance(node, list) and len(node) == 3 and node[0] in ('eq', 'ne'):
            lhs, rhs = node[1], node[2]
            # Check lhs=ident(enum), rhs=int-lit
            if (isinstance(lhs, list) and len(lhs) > 1 and lhs[0] == 'ident' and isinstance(lhs[1], str) and lhs[1] in enum_vars
                and isinstance(rhs, list) and len(rhs) > 1 and rhs[0] == 'int-lit'):
                violations.append(('warning', ctx or context,
                    f"comparing enum '{lhs[1]}' to numeric {rhs[1]} -- use enum value"))
            # Check reversed
            if (isinstance(rhs, list) and len(rhs) > 1 and rhs[0] == 'ident' and isinstance(rhs[1], str) and rhs[1] in enum_vars
                and isinstance(lhs, list) and len(lhs) > 1 and lhs[0] == 'int-lit'):
                violations.append(('warning', ctx or context,
                    f"comparing enum '{rhs[1]}' to numeric {lhs[1]} -- use enum value"))
    walk_sexp(sexp, visitor, context)

def check_bit_range_on_represented(sexp, represents_list, var_types, context, violations):
    """Check 2: Flag bit-range or shift on variables with representation."""
    represented_types = set()
    for r in represents_list:
        if isinstance(r, list) and len(r) > 1 and isinstance(r[1], str):
            represented_types.add(r[1])

    repr_vars = {}
    for vname, vtype in var_types:
        if isinstance(vtype, list) and len(vtype) > 1 and vtype[0] == 'named-type':
            if isinstance(vtype[1], str) and vtype[1] in represented_types:
                repr_vars[vname] = vtype[1]

    def visitor(node, ctx):
        if isinstance(node, list) and len(node) > 1 and node[0] in ('bit-range', 'rshift'):
            target = node[1]
            if isinstance(target, list) and len(target) > 1 and target[0] == 'ident' and isinstance(target[1], str):
                vname = target[1]
                if vname in repr_vars:
                    op = 'bit-range' if node[0] == 'bit-range' else 'shift'
                    violations.append(('warning', ctx or context,
                        f"{op} on '{vname} : {repr_vars[vname]}' -- use unpack via representation"))
    walk_sexp(sexp, visitor, context)

def check_unused_abstractions(sexp, context, violations):
    """Check 5: Flag represents/enum types that are never used."""
    for name, texp in collect_type_defs(sexp):
        if isinstance(texp, list) and len(texp) > 0 and texp[0] == 'represents-type':
            has_use = [False]
            def visitor(node, ctx):
                if isinstance(node, list) and len(node) > 0 and node[0] in ('pack', 'unpack', 'rep', 'abstract', 'decode'):
                    has_use[0] = True
            walk_sexp(sexp, visitor)
            if not has_use[0]:
                violations.append(('warning', context,
                    f"type '{name}' has representation but pack/unpack is never used"))

    for ename, vals in collect_enum_types(sexp).items():
        has_use = [False]
        for v in vals:
            def visitor(node, ctx, v=v):
                if isinstance(node, list) and len(node) > 1 and node[0] == 'ident' and isinstance(node[1], str) and node[1] == v:
                    has_use[0] = True
            walk_sexp(sexp, visitor)
        # Also check named-type references
        def visitor2(node, ctx):
            if isinstance(node, list) and len(node) > 1 and node[0] == 'named-type' and isinstance(node[1], str) and node[1] == ename:
                has_use[0] = True
        walk_sexp(sexp, visitor2)
        if not has_use[0]:
            violations.append(('warning', context,
                f"enum type '{ename}' is defined but never used"))

def check_local_type_redefs(sexp, context, violations):
    """Check 6: Flag module re-defining an interface type."""
    intf_types = {}
    for intf in collect_nodes(sexp, 'interface'):
        for name, texp in collect_type_defs(intf):
            intf_types[name] = texp

    for mod in collect_nodes(sexp, 'module'):
        mod_name = mod[1] if len(mod) > 1 and isinstance(mod[1], str) else '?'
        for name, texp in collect_type_defs(mod):
            if name in intf_types:
                violations.append(('warning', f'module {mod_name}',
                    f"redefines type '{name}' -- import it instead"))

# ===================================================================
# Main lint function
# ===================================================================

def design_lint(sexp):
    """Run all 8 checks on a parsed S-expression. Returns list of (severity, context, msg)."""
    violations = []

    is_types = is_types_interface(sexp)
    intf_names = get_interface_names(sexp)
    context = intf_names[0] if intf_names else 'unknown'
    bits_map = build_bits_to_name_map(sexp)
    var_types = collect_var_types(sexp)
    enum_types = collect_enum_types(sexp)
    represents = collect_represents(sexp)

    # Check 1: numeric literals in CHP bodies (not types files)
    if not is_types:
        for mod in collect_nodes(sexp, 'module'):
            mod_name = mod[1] if len(mod) > 1 and isinstance(mod[1], str) else '?'
            for reveal in collect_nodes(mod, 'reveal'):
                for chp in collect_nodes(reveal, 'chp'):
                    check_numeric_in_chp(chp, mod_name, violations)

    # Check 2: bit-range on represented types
    if not is_types:
        check_bit_range_on_represented(sexp, represents, var_types, context, violations)

    # Check 3: numeric comparison on enum types
    if not is_types:
        check_enum_comparisons(sexp, enum_types, var_types, context, violations)

    # Check 4: parameter direction
    check_param_directions(sexp, context, violations)

    # Check 5: unused abstractions
    check_unused_abstractions(sexp, context, violations)

    # Check 6: local type redefs
    check_local_type_redefs(sexp, context, violations)

    # Check 7: raw bits[N] where named type exists
    if not is_types:
        check_raw_bits(sexp, bits_map, context, violations)

    # Check 8: parameter count
    check_param_count(sexp, context, violations)

    return violations

# ===================================================================
# File runner
# ===================================================================

def lint_file(filepath, parser_cmd):
    """Parse a .cast3 file and run lint. Returns (violations, error_msg)."""
    try:
        result = subprocess.run(
            [parser_cmd, filepath],
            capture_output=True, text=True, timeout=30
        )
        if result.returncode != 0:
            return None, f"parse error: {result.stderr.strip()}"
        sexp_str = result.stdout
        if not sexp_str.strip():
            return None, "empty parser output"
        sexp = parse_sexp(sexp_str)
        if sexp is None:
            return None, "failed to parse S-expression"
        violations = design_lint(sexp)
        return violations, None
    except subprocess.TimeoutExpired:
        return None, "parser timeout"
    except Exception as e:
        return None, str(e)

def main():
    parser = os.environ.get('CAST3FE', 'cast3/parse/ARM64_DARWIN/cast3fe')

    # Collect all .cast3 files in designs/ and specific test files
    design_dir = Path('cast3/designs')
    test_dir = Path('cast3/tests')

    design_files = sorted(design_dir.rglob('*.cast3'))

    # Also include test files from the original run + hello
    test_files_to_include = [
        'all_arith', 'bit_ops', 'saturating_adder', 'enum_funcs',
        'array_record_enum', 'ghost_counter', 'hello'
    ]
    for name in test_files_to_include:
        p = test_dir / f'{name}.cast3'
        if p.exists():
            design_files.append(p)

    results = {}
    total_violations = 0
    total_files = 0
    parse_failures = []

    for f in sorted(design_files):
        fname = f.name
        violations, err = lint_file(str(f), parser)
        if err:
            parse_failures.append((fname, err))
            continue
        total_files += 1
        n = len(violations)
        total_violations += n
        results[str(f)] = {
            'name': fname,
            'violations': violations,
            'count': n,
        }

    # Print summary
    print(f"\n{'='*60}")
    print(f"Design Lint Results — Post-Cleanup")
    print(f"{'='*60}")
    print(f"Files linted: {total_files}")
    print(f"Files failed to parse: {len(parse_failures)}")
    print(f"Total violations: {total_violations}")
    print()

    # Per-file table
    print(f"{'File':<50} {'Violations':>10}")
    print(f"{'-'*50} {'-'*10}")
    for path in sorted(results.keys()):
        r = results[path]
        print(f"{r['name']:<50} {r['count']:>10}")

    # Files with violations - details
    print(f"\n{'='*60}")
    print("Detailed violations (files with >0 violations)")
    print(f"{'='*60}")
    for path in sorted(results.keys()):
        r = results[path]
        if r['count'] > 0:
            print(f"\n--- {r['name']} ({r['count']} violations) ---")
            for sev, ctx, msg in r['violations']:
                print(f"  {sev.upper()}: {ctx}: {msg}")

    # Parse failures
    if parse_failures:
        print(f"\n{'='*60}")
        print("Parse failures")
        print(f"{'='*60}")
        for fname, err in parse_failures:
            print(f"  {fname}: {err}")

    return results, parse_failures

if __name__ == '__main__':
    main()
