#!/usr/bin/env python3
"""
test-cast3c-topology.py — Test multi-process topology + ghost elimination.

Phase F: Multi-process compilation (channel + instance emission)
Phase G: Ghost elimination, else guard, pragma skip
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
# Topology helpers (Python port of cast3c-topology.scm)
# ===================================================================

def extract_channels(sexp):
    """Extract (name, width) pairs from chan-decl nodes."""
    channels = []
    def walk(node):
        if not isinstance(node, list) or len(node) == 0:
            return
        if node[0] == 'chan-decl' and len(node) >= 3:
            name = node[1]
            width = _extract_chan_width(node[2])
            channels.append((name, width))
        for child in node[1:]:
            if isinstance(child, list):
                walk(child)
    walk(sexp)
    return channels

def _extract_chan_width(chan_type):
    if isinstance(chan_type, list) and chan_type[0] == 'channel-type':
        inner = chan_type[1]
        if isinstance(inner, list) and inner[0] == 'bits-type':
            w = inner[1]
            if isinstance(w, list) and w[0] == 'int-lit':
                return w[1]
    return 32

def extract_instances(sexp):
    """Extract (inst-name, mod-name, [bindings]) from new-instance nodes."""
    instances = []
    def walk(node):
        if not isinstance(node, list) or len(node) == 0:
            return
        if node[0] == 'new-instance' and len(node) >= 3:
            inst_name = node[1]
            mod_type = node[2]
            mod_name = mod_type[1] if isinstance(mod_type, list) and mod_type[0] == 'qualified-type' else str(mod_type)
            bindings = []
            if len(node) > 3 and isinstance(node[3], list) and node[3][0] == 'bindings':
                for b in node[3][1:]:
                    if isinstance(b, list) and b[0] == 'ident':
                        bindings.append(b[1])
                    elif isinstance(b, str):
                        bindings.append(b)
            instances.append((inst_name, mod_name, bindings))
        for child in node[1:]:
            if isinstance(child, list):
                walk(child)
    walk(sexp)
    return instances

def emit_topology_m3(top_name, channels, instances):
    """Generate the top-level M3 driver module."""
    widths = sorted(set(w for _, w in channels))
    mod_names = sorted(set(m for _, m, _ in instances))

    lines = [f"MODULE {top_name}Main;"]
    lines.append("IMPORT CspCompiledScheduler1 AS Scheduler;")
    lines.append("IMPORT CspSim;")
    for w in widths:
        lines.append(f"IMPORT UInt{w}Chan;")
    for m in mod_names:
        lines.append(f"IMPORT {m};")
    lines.append("VAR")
    for name, width in channels:
        lines.append(f"  {name} := UInt{width}Chan.New(1);")
    for inst_name, mod_name, bindings in instances:
        binding_str = ", ".join(bindings) if bindings else ""
        if binding_str:
            binding_str = ", " + binding_str
        lines.append(f'  {inst_name}_fr := {mod_name}.Build("{inst_name}"{binding_str});')
    lines.append("BEGIN")
    lines.append("  Scheduler.Run();")
    lines.append(f"END {top_name}Main.")
    return "\n".join(lines)


# ===================================================================
# Ghost/pragma cleanup helpers
# ===================================================================

def strip_ghosts(stmt):
    """Strip ghost-*, pragma, assume, guarantee, invariant from CHP-3 AST."""
    if not isinstance(stmt, list) or len(stmt) == 0:
        return stmt

    tag = stmt[0]

    if tag in ('ghost-assign', 'ghost-var-decl', 'ghost-var-decl-init',
               'ghost-var', 'pragma', 'assume', 'guarantee', 'invariant'):
        return None

    if tag in ('seq', 'par'):
        children = [strip_ghosts(s) for s in stmt[1:]]
        children = [c for c in children if c is not None]
        if not children:
            return ['skip']
        if len(children) == 1:
            return children[0]
        return [tag] + children

    if tag == 'loop':
        body = strip_ghosts(stmt[1])
        if body is None:
            return ['skip']
        return ['loop', body]

    if tag in ('sel', 'det-sel', 'nondet-sel'):
        guards = [_strip_ghost_guard(g) for g in stmt[1:]]
        return [tag] + guards

    return stmt

def _strip_ghost_guard(g):
    if isinstance(g, list) and g[0] == 'guard':
        body = strip_ghosts(g[2]) or ['skip']
        return ['guard', g[1], body]
    if isinstance(g, list) and g[0] == 'else-guard':
        body = strip_ghosts(g[1]) or ['skip']
        return ['else-guard', body]
    return g


# ===================================================================
# Tests
# ===================================================================

def test_topology_extraction():
    """Phase F: Extract topology from MIPS pipeline top-level."""
    print("=" * 60)
    print("Phase F: Multi-Process Topology")
    print("=" * 60)

    parser = os.path.join(os.path.dirname(__file__), '..', '..',
                          'parse', 'ARM64_DARWIN', 'cast3fe')
    top_file = os.path.join(os.path.dirname(__file__), '..', '..',
                            'designs', 'minimips', 'minimips_top.cast3')

    result = subprocess.run([parser, top_file],
                            capture_output=True, text=True, timeout=30)
    if result.returncode != 0:
        print(f"  FAIL: parse error")
        return False

    sexp = adapter.parse_sexp(result.stdout)

    channels = extract_channels(sexp)
    instances = extract_instances(sexp)

    print(f"  Channels: {len(channels)}")
    for name, width in channels[:5]:
        print(f"    {name}: bits[{width}]")
    if len(channels) > 5:
        print(f"    ... and {len(channels)-5} more")

    print(f"\n  Instances: {len(instances)}")
    for inst_name, mod_name, bindings in instances:
        print(f"    {inst_name} : {mod_name} ({len(bindings)} port bindings)")

    # Verify we got the expected 7 pipeline stages
    if len(instances) != 7:
        print(f"  FAIL: expected 7 instances, got {len(instances)}")
        return False
    print(f"  PASS: 7 pipeline instances found")

    # Generate M3 driver
    m3_code = emit_topology_m3("MiniMIPS", channels, instances)
    print(f"\n  Generated M3 driver ({len(m3_code)} chars):")
    for line in m3_code.split('\n')[:10]:
        print(f"    {line}")
    print(f"    ...")
    for line in m3_code.split('\n')[-3:]:
        print(f"    {line}")

    # Verify key elements
    assert "Scheduler.Run()" in m3_code
    assert "Fetch.Build" in m3_code
    assert "fd_pc" in m3_code
    assert "MODULE MiniMIPSMain;" in m3_code
    print(f"\n  PASS: M3 driver has Scheduler.Run, Build calls, channel vars")
    return True


def test_ghost_elimination():
    """Phase G: Test ghost state removal."""
    print("\n" + "=" * 60)
    print("Phase G: Ghost Elimination")
    print("=" * 60)

    # Build a body with ghost state mixed in
    body = ['seq',
            ['var-decl', 'x', ['nat-sugar-type', ['int-lit', 8]]],
            ['ghost-var-decl', 'ghost_x', ['seq-type']],
            ['assign', ['ident', 'x'], ['int-lit', 0]],
            ['ghost-assign', ['ident', 'ghost_x'], ['int-lit', 42]],
            ['send', ['ident', 'R'], ['ident', 'x']],
            ['pragma', 'ordering', 'sequential']]

    cleaned = strip_ghosts(body)
    print(f"  Before cleanup: {adapter.format_sexp(body)}")
    print(f"  After cleanup:  {adapter.format_sexp(cleaned)}")

    # Verify ghost and pragma are gone
    def has_tag(sexp, tag):
        if not isinstance(sexp, list):
            return False
        if sexp[0] == tag:
            return True
        return any(has_tag(c, tag) for c in sexp[1:] if isinstance(c, list))

    ok = True
    for tag in ('ghost-var-decl', 'ghost-assign', 'pragma'):
        if has_tag(cleaned, tag):
            print(f"  FAIL: {tag} still present after cleanup")
            ok = False
        else:
            print(f"  PASS: {tag} removed")

    # Verify real statements survived
    if has_tag(cleaned, 'assign') and has_tag(cleaned, 'send'):
        print(f"  PASS: assign and send survived cleanup")
    else:
        print(f"  FAIL: real statements were removed")
        ok = False

    return ok


def test_else_guard():
    """Phase G: Test else guard produces correct cspc form."""
    print("\n" + "=" * 60)
    print("Phase G: Else Guard")
    print("=" * 60)

    sel = ['sel',
           ['guard', ['gt', ['ident', 'x'], ['int-lit', 0]],
            ['assign', ['ident', 'y'], ['int-lit', 1]]],
           ['else-guard',
            ['assign', ['ident', 'y'], ['int-lit', 0]]]]

    cspc = adapter.convert_stmt(sel)
    print(f"  CHP-3: {adapter.format_sexp(sel)}")
    print(f"  cspc:  {adapter.format_sexp(cspc)}")

    # The else-guard should produce ('else', body) not ('True', body)
    last_guard = cspc[-1]
    if isinstance(last_guard, list) and last_guard[0] == 'else':
        print(f"  PASS: else-guard → (else body), not (True body)")
        return True
    else:
        print(f"  FAIL: else-guard produced {last_guard[0]}, expected 'else'")
        return False


def test_contract_removal():
    """Phase G: Test assume/guarantee/invariant removal."""
    print("\n" + "=" * 60)
    print("Phase G: Contract Removal")
    print("=" * 60)

    body = ['seq',
            ['assume', ['gt', ['ident', 'x'], ['int-lit', 0]]],
            ['assign', ['ident', 'y'], ['ident', 'x']],
            ['guarantee', ['gt', ['ident', 'y'], ['int-lit', 0]]],
            ['invariant', ['ge', ['ident', 'y'], ['int-lit', 0]]]]

    cleaned = strip_ghosts(body)
    print(f"  Before: {adapter.format_sexp(body)}")
    print(f"  After:  {adapter.format_sexp(cleaned)}")

    # Should have only the assign left
    if isinstance(cleaned, list) and cleaned[0] == 'assign':
        print(f"  PASS: only assign remains, contracts stripped")
        return True
    elif isinstance(cleaned, list) and cleaned[0] == 'seq':
        remaining = [s for s in cleaned[1:] if isinstance(s, list) and s[0] == 'assign']
        if len(remaining) == 1:
            print(f"  PASS: only assign remains in seq, contracts stripped")
            return True
    print(f"  FAIL: unexpected result")
    return False


def main():
    results = [
        ("Phase F: Topology", test_topology_extraction()),
        ("Phase G: Ghost elimination", test_ghost_elimination()),
        ("Phase G: Else guard", test_else_guard()),
        ("Phase G: Contract removal", test_contract_removal()),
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
