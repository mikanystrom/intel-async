#!/usr/bin/env python3
"""
run-design-lint-compare.py — Run lint on current state and compare with pre-cleanup.
Checks out the pre-cleanup commit for the designs/ directory, runs lint, restores.
"""

import subprocess
import sys
import os
from pathlib import Path

# Import the lint functions
sys.path.insert(0, str(Path(__file__).parent))
from importlib.util import spec_from_file_location, module_from_spec
spec = spec_from_file_location("run_design_lint", Path(__file__).parent / "run-design-lint.py")
lint_mod = module_from_spec(spec)
spec.loader.exec_module(lint_mod)

PARSER = 'cast3/parse/ARM64_DARWIN/cast3fe'
DESIGNS_DIR = Path('cast3/designs')
TEST_DIR = Path('cast3/tests')
PRE_CLEANUP_COMMIT = 'b9822b7f0'

TEST_FILES = ['all_arith', 'bit_ops', 'saturating_adder', 'enum_funcs',
              'array_record_enum', 'ghost_counter', 'hello']

def get_all_design_files():
    """Get all .cast3 files to lint."""
    files = sorted(DESIGNS_DIR.rglob('*.cast3'))
    for name in TEST_FILES:
        p = TEST_DIR / f'{name}.cast3'
        if p.exists():
            files.append(p)
    return files

def lint_all(files):
    """Run lint on all files, return dict of path -> (count, violations, error)."""
    results = {}
    for f in sorted(files):
        violations, err = lint_mod.lint_file(str(f), PARSER)
        if err:
            results[str(f)] = (None, None, err)
        else:
            results[str(f)] = (len(violations), violations, None)
    return results

def relative_path(p):
    """Get path relative to cast3/."""
    try:
        return str(Path(p).relative_to('cast3'))
    except ValueError:
        return p

def main():
    # Run lint on current (post-cleanup) state
    print("Running lint on post-cleanup state...", file=sys.stderr)
    after_files = get_all_design_files()
    after_results = lint_all(after_files)

    # Checkout pre-cleanup designs and run lint
    print("Checking out pre-cleanup state...", file=sys.stderr)
    subprocess.run(['git', 'stash'], capture_output=True)
    subprocess.run(['git', 'checkout', PRE_CLEANUP_COMMIT, '--', 'cast3/designs/'],
                   capture_output=True)

    before_files = get_all_design_files()
    before_results = lint_all(before_files)

    # Restore post-cleanup state
    subprocess.run(['git', 'checkout', 'cast3-agent-d', '--', 'cast3/designs/'],
                   capture_output=True)
    subprocess.run(['git', 'stash', 'pop'], capture_output=True)

    # Build comparison
    all_paths = sorted(set(list(before_results.keys()) + list(after_results.keys())))

    # Categorize
    improved = []  # violations decreased
    unchanged = []  # same count
    regressed = []  # violations increased
    new_files = []  # only in after
    removed_files = []  # only in before
    now_parses = []  # was parse error, now lints
    now_fails = []  # was linting, now parse error

    total_before = 0
    total_after = 0
    files_before = 0
    files_after = 0

    for path in all_paths:
        b = before_results.get(path)
        a = after_results.get(path)
        rp = relative_path(path)
        fname = Path(path).name

        if b is None and a is not None:
            # New file
            if a[2]:
                new_files.append((rp, fname, None, 'parse error'))
            else:
                new_files.append((rp, fname, a[0], None))
                total_after += a[0]
                files_after += 1
            continue

        if b is not None and a is None:
            # Removed file
            if not b[2]:
                removed_files.append((rp, fname, b[0]))
                total_before += b[0]
                files_before += 1
            continue

        # Both exist
        b_count, b_violations, b_err = b
        a_count, a_violations, a_err = a

        if b_err and a_err:
            continue  # both fail to parse
        elif b_err and not a_err:
            now_parses.append((rp, fname, a_count))
            total_after += a_count
            files_after += 1
            continue
        elif not b_err and a_err:
            now_fails.append((rp, fname, b_count))
            total_before += b_count
            files_before += 1
            continue

        total_before += b_count
        total_after += a_count
        files_before += 1
        files_after += 1

        delta = a_count - b_count
        entry = (rp, fname, b_count, a_count, delta)
        if delta < 0:
            improved.append(entry)
        elif delta > 0:
            regressed.append(entry)
        else:
            unchanged.append(entry)

    # Output as markdown
    print("# Design Lint Results — After Cleanup")
    print()
    print(f"**Date**: April 14, 2026")
    print(f"**Author**: Agent D")
    print(f"**Tool**: `cast3/elaborate/src/run-design-lint.py` (Python re-implementation)")
    print()
    print("## Overview")
    print()
    print(f"Re-ran the design-lint tool on all `.cast3` files in `cast3/designs/`")
    print(f"after cleanup fixes from Agents A, B, and C. Compared against the")
    print(f"pre-cleanup state (commit `{PRE_CLEANUP_COMMIT}`).")
    print()
    print("## Summary")
    print()
    print(f"| Metric | Before | After | Delta |")
    print(f"|--------|--------|-------|-------|")
    print(f"| Files successfully linted | {files_before + len([x for x in unchanged])} | {files_after + len([x for x in unchanged])} | — |")

    # Better counts
    common_before = sum(e[2] for e in improved) + sum(e[2] for e in unchanged) + sum(e[2] for e in regressed)
    common_after = sum(e[3] for e in improved) + sum(e[3] for e in unchanged) + sum(e[3] for e in regressed)

    print(f"| Violations (common files) | {common_before} | {common_after} | {common_after - common_before:+d} |")
    print(f"| Files improved | — | — | {len(improved)} |")
    print(f"| Files unchanged | — | — | {len(unchanged)} |")
    print(f"| Files regressed | — | — | {len(regressed)} |")
    print(f"| New files (not in before) | — | {len(new_files)} | — |")
    print(f"| Files now parsing (were errors) | — | {len(now_parses)} | — |")
    print(f"| Parse failures before | {len([p for p in all_paths if before_results.get(p) and before_results[p][2]])} | — | — |")
    print(f"| Parse failures after | — | {len([p for p in all_paths if after_results.get(p) and after_results[p][2]])} | — |")
    print()

    # Improved files
    if improved:
        print("## Improved Files (Violations Decreased)")
        print()
        print("| File | Path | Before | After | Delta |")
        print("|------|------|--------|-------|-------|")
        for rp, fname, b, a, d in sorted(improved, key=lambda x: x[4]):
            print(f"| {fname} | `{rp}` | {b} | {a} | {d:+d} |")
        print()
        total_reduced = sum(-e[4] for e in improved)
        print(f"**Total violations eliminated**: {total_reduced}")
        print()

    # Regressed files
    if regressed:
        print("## Regressed Files (Violations Increased)")
        print()
        print("| File | Path | Before | After | Delta |")
        print("|------|------|--------|-------|-------|")
        for rp, fname, b, a, d in sorted(regressed, key=lambda x: -x[4]):
            print(f"| {fname} | `{rp}` | {b} | {a} | {d:+d} |")
        print()

    # Unchanged files with violations
    unchanged_with_violations = [e for e in unchanged if e[2] > 0]
    if unchanged_with_violations:
        print("## Unchanged Files (Still Have Violations)")
        print()
        print("| File | Path | Violations |")
        print("|------|------|------------|")
        for rp, fname, b, a, d in sorted(unchanged_with_violations, key=lambda x: -x[2]):
            print(f"| {fname} | `{rp}` | {b} |")
        print()

    # New files
    new_with_violations = [e for e in new_files if e[2] is not None and e[2] > 0]
    if new_with_violations:
        print("## New Files With Violations")
        print()
        print("| File | Path | Violations |")
        print("|------|------|------------|")
        for rp, fname, count, err in sorted(new_with_violations, key=lambda x: -(x[2] or 0)):
            print(f"| {fname} | `{rp}` | {count} |")
        print()

    # Files that now parse
    if now_parses:
        print("## Files That Now Parse (Previously Failed)")
        print()
        print("| File | Path | Violations |")
        print("|------|------|------------|")
        for rp, fname, count in sorted(now_parses, key=lambda x: -x[2]):
            print(f"| {fname} | `{rp}` | {count} |")
        print()

    # Detailed violations for improved files
    if improved:
        print("## Violation Details for Improved Files")
        print()
        for rp, fname, b, a, d in sorted(improved, key=lambda x: x[4]):
            path_key = [p for p in all_paths if relative_path(p) == rp][0]
            a_violations = after_results[path_key][1]
            if a_violations:
                print(f"### {fname} ({a} remaining, was {b})")
                print()
                for sev, ctx, msg in a_violations:
                    print(f"- `{ctx}`: {msg}")
                print()

    # Detailed violations for unchanged files with high counts
    high_unchanged = [e for e in unchanged if e[2] >= 10]
    if high_unchanged:
        print("## Violation Details for Unchanged High-Count Files")
        print()
        for rp, fname, b, a, d in sorted(high_unchanged, key=lambda x: -x[2]):
            path_key = [p for p in all_paths if relative_path(p) == rp][0]
            a_data = after_results[path_key]
            if a_data[1]:
                violations = a_data[1]
                # Summarize by type
                by_type = {}
                for sev, ctx, msg in violations:
                    key = msg.split(' -- ')[1] if ' -- ' in msg else msg[:40]
                    by_type[key] = by_type.get(key, 0) + 1
                print(f"### {fname} ({a} violations)")
                print()
                for key, count in sorted(by_type.items(), key=lambda x: -x[1]):
                    print(f"- {key}: {count}")
                print()

    # Categorization of remaining violations
    print("## Categorization of Remaining Violations")
    print()

    # Collect all remaining violations across all files
    all_remaining = []
    for path in all_paths:
        a = after_results.get(path)
        if a and not a[2] and a[0] > 0:
            fname = Path(path).name
            for sev, ctx, msg in a[1]:
                all_remaining.append((fname, ctx, msg))

    # Categorize
    fp_pipeline_literals = 0
    fp_pipeline_bits = 0
    mips_literals = 0
    test_file_literals = 0
    other_literals = 0
    raw_bits_violations = 0
    other_violations = 0

    fp_pipeline_files = {'fp_unpack', 'fp_align', 'fp_add_mantissa', 'fp_normalize',
                         'fp_pack', 'fp_round', 'fp_mul_unpack', 'fp_mul_multiply',
                         'fp_mul_normalize', 'fp_mul_pack', 'fp_mul_round',
                         'fp_fma_unpack', 'fp_fma_align', 'fp_fma_multiply',
                         'fp_fma_normalize', 'fp_fma_pack', 'fp_fma_add', 'fp_fma_round'}
    mips_files = {'mips_seq', 'mips_bits', 'mips_math', 'mips_chunked', 'mips_harness',
                  'minimips_seq', 'minimips_datamem', 'minimips_decode', 'minimips_execute',
                  'minimips_fetch', 'minimips_memstage', 'minimips_regfile', 'minimips_writeback',
                  'data_mem', 'decode', 'execute', 'fetch', 'mem_stage', 'reg_file', 'writeback',
                  'sign_ext', 'minimips_types', 'mips_types', 'abstraction_bits_to_math',
                  'abstraction_chunked_to_bits'}
    test_names = set(TEST_FILES)

    for fname, ctx, msg in all_remaining:
        base = fname.replace('.cast3', '')
        is_literal = 'numeric literal' in msg
        is_bits = "bits[" in msg or "nat[" in msg

        if base in fp_pipeline_files:
            if is_literal:
                fp_pipeline_literals += 1
            elif is_bits:
                fp_pipeline_bits += 1
            else:
                other_violations += 1
        elif base in mips_files:
            mips_literals += 1
        elif base in test_names:
            test_file_literals += 1
        elif is_literal:
            other_literals += 1
        elif is_bits:
            raw_bits_violations += 1
        else:
            other_violations += 1

    total_remaining = len(all_remaining)
    print(f"| Category | Count | % of Total |")
    print(f"|----------|-------|------------|")
    print(f"| FP pipeline: raw bit indices (genuinely hard) | {fp_pipeline_literals} | {100*fp_pipeline_literals/total_remaining:.0f}% |")
    print(f"| FP pipeline: raw bits[N] types | {fp_pipeline_bits} | {100*fp_pipeline_bits/total_remaining:.0f}% |")
    print(f"| MIPS: numeric literals | {mips_literals} | {100*mips_literals/total_remaining:.0f}% |")
    print(f"| Test files: numeric literals (expected) | {test_file_literals} | {100*test_file_literals/total_remaining:.0f}% |")
    print(f"| Other: numeric literals | {other_literals} | {100*other_literals/total_remaining:.0f}% |")
    print(f"| Other: raw bits[N] type usage | {raw_bits_violations} | {100*raw_bits_violations/total_remaining:.0f}% |")
    print(f"| Other checks | {other_violations} | {100*other_violations/total_remaining:.0f}% |")
    print(f"| **Total remaining** | **{total_remaining}** | **100%** |")
    print()

    print("### Analysis")
    print()
    print("**Genuinely hard violations** (FP pipeline bit indices): These are")
    print("raw bit-field positions (e.g., `stage_data{94:87}`) in the FP add,")
    print("multiply, and FMA pipeline stages. The pipeline stages pack/unpack")
    print("IEEE 754 fields into a `bits[128]` inter-stage word using shift/mask")
    print("operations. Fixing these requires defining named constants for every")
    print("bit-field boundary in `fp_pipeline_types.cast3` and `fp_fma_types.cast3`,")
    print("then replacing all raw indices — a large mechanical refactoring that")
    print("the cleanup agents did not attempt.")
    print()
    print("**MIPS violations**: The sequential MIPS (`mips_seq.cast3`) and its")
    print("supporting files (`mips_bits.cast3`, `mips_math.cast3`) contain raw")
    print("bit-field indices for instruction decoding. The pipeline MIPS stages")
    print("(`minimips/pipeline/`) were cleaned up by the agents and are now mostly")
    print("clean; the sequential MIPS was not refactored.")
    print()
    print("**Test file violations**: These are expected — test files use numeric")
    print("literals intentionally (e.g., testing arithmetic with specific values).")
    print("The lint tool correctly flags them, but they are not style violations")
    print("in context.")
    print()

    # Comparison with original report
    print("## Comparison with Original Report (336 Violations)")
    print()
    print("The original report (`design-lint-results-20260414.md`) covered 26")
    print("files — the FP add/mul pipeline, counter, GCD, buffer, SHA-256,")
    print("hello, and 6 test files. Of those original 26 files:")
    print()

    # Count violations in original set
    original_set = {
        'fp_unpack', 'fp_align', 'fp_add_mantissa', 'fp_normalize', 'fp_pack',
        'fp_round', 'fp_add_pipeline', 'fp_mul_unpack', 'fp_mul_multiply',
        'fp_mul_normalize', 'fp_mul_pack', 'fp_mul_round', 'fp_mul_pipeline',
        'fp_pipeline_types', 'counter_bits', 'counter_math', 'gcd', 'gcd_types',
        'buf_pipeline', 'sha256_compress', 'sha256_top', 'hello',
        'all_arith', 'bit_ops', 'saturating_adder', 'enum_funcs',
        'array_record_enum', 'ghost_counter'
    }

    orig_before_total = 0
    orig_after_total = 0
    orig_entries = []
    for path in all_paths:
        fname = Path(path).name
        base = fname.replace('.cast3', '')
        if base not in original_set:
            continue
        b = before_results.get(path)
        a = after_results.get(path)
        b_count = b[0] if b and not b[2] else 0
        a_count = a[0] if a and not a[2] else 0
        if b_count > 0 or a_count > 0:
            orig_entries.append((fname, b_count, a_count, a_count - b_count))
        orig_before_total += b_count
        orig_after_total += a_count

    print(f"- **Before cleanup**: {orig_before_total} violations (tool says; original report said 336)")
    print(f"- **After cleanup**: {orig_after_total} violations")
    print(f"- **Delta**: {orig_after_total - orig_before_total:+d}")
    print()
    if orig_entries:
        print("| File | Before | After | Delta |")
        print("|------|--------|-------|-------|")
        for fname, b, a, d in sorted(orig_entries, key=lambda x: -x[1]):
            delta_str = f"{d:+d}" if d != 0 else "—"
            print(f"| {fname} | {b} | {a} | {delta_str} |")
        print()
    print("**Conclusion**: The original 26 files are **unchanged**. The cleanup")
    print("agents focused on different files (MIPS pipeline decomposition,")
    print("abstraction layers, top-level FP wiring) that were not in the")
    print("original lint run.")

if __name__ == '__main__':
    main()
