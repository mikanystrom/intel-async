#!/usr/bin/env python3
"""Generate UInt/SInt .i3/.m3 modules and m3makefile entries for cast3c builds.

Usage:
    python3 gen-int-modules.py BUILD_SRC_DIR

Reads *.imports files from BUILD_SRC_DIR, generates:
- UIntN.i3/UIntN.m3 for each unsigned width
- SIntN.i3/SIntN.m3 for each signed width
- Appends Module/Channel/Node/NarrowIntOps/WideIntOps to m3makefile
"""

import re, glob, sys, os

def is_native(kind, width):
    """Check if the type fits in a native M3 INTEGER."""
    if kind == 'UInt':
        return width <= 63  # unsigned: [0..2^w-1] fits if w <= 63
    else:  # SInt
        return width <= 64  # signed: [-2^(w-1)..2^(w-1)-1] fits if w <= 64

def gen_interface(kind, width, outdir):
    """Generate IntType.i3 file."""
    name = f"{kind}{width}"
    native = is_native(kind, width)
    signed = (kind == 'SInt')

    lines = []
    lines.append(f"INTERFACE {name};")
    lines.append("IMPORT Mpz; IMPORT NativeInt, DynamicInt; <*NOWARN*>IMPORT Word;")
    lines.append(f"CONST Width = {width}; CONST Signed = {'TRUE' if signed else 'FALSE'};")
    lines.append("VAR(*CONST*) Min, Max : Mpz.T;")

    if native:
        if signed:
            if width == 64:
                lines.append("TYPE T = INTEGER;")
            else:
                lo = -(1 << (width - 1))
                hi = (1 << (width - 1)) - 1
                lines.append(f"TYPE T = [ {fmt_m3_int(lo)} .. {fmt_m3_int(hi)} ];")
        else:
            if width == 63:
                lines.append("TYPE T = CARDINAL;")
            else:
                hi = (1 << width) - 1
                lines.append(f"TYPE T = [ 16_0 .. {fmt_m3_hex(hi)} ];")
        lines.append("")
        lines.append("CONST Wide = FALSE;")
        lines.append("")
        lines.append("CONST Mask = Word.Minus(Word.Shift(1, Width), 1);")
        lines.append("CONST NotMask = Word.Not(Mask);")
    else:
        lines.append("")
        lines.append("TYPE T = DynamicInt.T;")
        lines.append("")
        lines.append("CONST Wide = TRUE;")
        lines.append("")
        lines.append("VAR(*CONST*) Mask, NotMask : Mpz.T;")

    lines.append(f'CONST Brand = "{name}";')
    lines.append("")
    lines.append("PROCEDURE ForceRange(VAR tgt : T; src : T);")
    lines.append("")
    lines.append(f"END {name}.")

    with open(os.path.join(outdir, f"{name}.i3"), 'w') as f:
        f.write('\n'.join(lines) + '\n')

def gen_module(kind, width, outdir):
    """Generate IntType.m3 file."""
    name = f"{kind}{width}"
    native = is_native(kind, width)
    signed = (kind == 'SInt')

    lines = []
    lines.append(f"MODULE {name};")
    lines.append("IMPORT Mpz; IMPORT Word; IMPORT CspDebug, Debug; IMPORT NativeInt, DynamicInt;")

    if native:
        lines.append("PROCEDURE ForceRange(VAR tgt : T; src : T) =")
        lines.append("  BEGIN tgt := Word.And(src, Mask) END ForceRange;")
    else:
        lines.append("PROCEDURE ForceRange(VAR tgt : T; src : T) =")
        lines.append("  BEGIN")
        lines.append("    Mpz.and(tgt, src, Mask);")
        if signed:
            lines.append("    IF Mpz.tstbit(tgt, Width - 1) = 1 THEN")
            lines.append("      Mpz.com(tgt, tgt);")
            lines.append("      Mpz.and(tgt, tgt, Mask);")
            lines.append("      Mpz.sub(tgt, tgt, One)")
            lines.append("    END")
        lines.append("  END ForceRange;")

    lines.append("")
    lines.append("VAR One : T;")
    lines.append("BEGIN")

    if native:
        if signed:
            lo = -(1 << (width - 1))
            hi = (1 << (width - 1)) - 1
        else:
            lo = 0
            hi = (1 << width) - 1
        lines.append("  Min := Mpz.New();")
        lines.append("  Max := Mpz.New();")
        lines.append(f"  Mpz.init_set_si(Min, {fmt_m3_int(lo)});")
        lines.append(f"  Mpz.init_set_si(Max, {fmt_m3_int(hi)});")
        lines.append("  One := 1;")
    else:
        if signed:
            lo_hex = format(abs(1 << (width - 1)), 'X')
            hi_hex = format((1 << (width - 1)) - 1, 'X')
            lo_str = f"-{lo_hex}"
        else:
            lo_str = "0"
            hi_hex = format((1 << width) - 1, 'X')
        lines.append("  Min := Mpz.New();")
        lines.append("  Max := Mpz.New();")
        lines.append(f'  EVAL Mpz.init_set_str(Min, "{lo_str}", 16);')
        lines.append(f'  EVAL Mpz.init_set_str(Max, "{hi_hex}", 16);')
        lines.append("  Mask := Mpz.New();")
        lines.append("  NotMask := Mpz.New();")
        lines.append("  Mpz.set_ui   (Mask, 1);")
        lines.append("  Mpz.LeftShift(Mask, Mask, Width);")
        lines.append("  Mpz.sub_ui   (Mask, Mask, 1);")
        lines.append("  Mpz.com      (NotMask, Mask);")
        lines.append("  One := Mpz.NewInt(1);")

    lines.append(f"END {name}.")

    with open(os.path.join(outdir, f"{name}.m3"), 'w') as f:
        f.write('\n'.join(lines) + '\n')

def gen_makefile_entries(kind, width):
    """Generate m3makefile entries for this type."""
    name = f"{kind}{width}"
    native = is_native(kind, width)
    ops = "NarrowIntOps" if native else "WideIntOps"

    lines = []
    lines.append(f'Module ("{name}")')
    lines.append(f'{ops} ("{name}Ops", "{name}")')
    return lines

def fmt_m3_hex(val):
    """Format as M3 hex literal."""
    if val < 0:
        return f"-16_{format(-val, 'X')}"
    return f"16_{format(val, 'X')}"

def fmt_m3_int(val):
    """Format as M3 integer literal (hex for large values)."""
    if abs(val) > 255:
        return fmt_m3_hex(val)
    return str(val)

def main():
    outdir = sys.argv[1]

    # Read all .imports files
    types = set()  # (kind, width)
    chan_widths = set()  # widths that need Channel instantiation
    for f in glob.glob(os.path.join(outdir, '*.imports')):
        with open(f) as fh:
            data = fh.read()
        for m in re.findall(r'\((\w+) \. (\d+)\)', data):
            kind, width = m[0], int(m[1])
            if kind in ('UInt', 'SInt'):
                types.add((kind, width))
            elif kind == 'UIntOps':
                types.add(('UInt', width))
            elif kind == 'SIntOps':
                types.add(('SInt', width))
            elif kind == 'UIntChan':
                types.add(('UInt', width))
                chan_widths.add(width)
            elif kind == 'Node':
                types.add(('UInt', width))

    # Always need UInt1 for Node
    types.add(('UInt', 1))

    # Generate files
    mk_lines = []
    for kind, width in sorted(types):
        gen_interface(kind, width, outdir)
        gen_module(kind, width, outdir)
        mk_lines.extend(gen_makefile_entries(kind, width))

        # Channel for widths that need it
        if kind == 'UInt' and width in chan_widths:
            mk_lines.append(f'Channel ("UInt{width}", "UInt{width}")')
        # Node for UInt1
        if kind == 'UInt' and width == 1:
            mk_lines.append(f'Node ("UInt1", "UInt1")')

    # Write makefile fragment
    with open(os.path.join(outdir, 'int-types.mk'), 'w') as f:
        f.write('\n'.join(mk_lines) + '\n')

    print(f"Generated {len(types)} int type modules: "
          + ", ".join(f"{k}{w}" for k,w in sorted(types)))

if __name__ == '__main__':
    main()
