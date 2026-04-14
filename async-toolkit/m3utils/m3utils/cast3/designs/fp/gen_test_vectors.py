#!/usr/bin/env python3
"""Generate IEEE 754 fadd test vectors for the CAST-3 FP adder.

Replicates the simplified fadd algorithm from interp_fadd.cast3:
- No rounding bits (RTZ only, no << 1 shift)
- Simplified normalize (carry at bit 24 only, no CLZ/left-shift)
- Special-case handling matches the CHP implementation exactly

Outputs:
  1. test_vectors.csv — machine-readable (a_hex, b_hex, mode, expected_hex, category)
  2. interp_fadd_vectors.cast3 — self-contained interpreter test
"""

import struct
import sys

# ===========================================================================
# Reference implementation (matches interp_fadd.cast3 exactly)
# ===========================================================================

EXP_MAX = 255

def fadd_ref(a_uint, b_uint, mode=0):
    """Replicate the simplified fadd from interp_fadd.cast3.

    Args:
        a_uint, b_uint: 32-bit unsigned integers (IEEE 754 binary32)
        mode: rounding mode (unused in simplified version)
    Returns:
        32-bit unsigned integer result
    """
    # Unpack
    a_sign = (a_uint >> 31) & 1
    a_exp = (a_uint >> 23) & 0xFF
    a_mant = a_uint & 0x7FFFFF
    b_sign = (b_uint >> 31) & 1
    b_exp = (b_uint >> 23) & 0xFF
    b_mant = b_uint & 0x7FFFFF

    # Add implicit 1 for normals
    if a_exp != 0:
        a_mant = (1 << 23) | a_mant
    if b_exp != 0:
        b_mant = (1 << 23) | b_mant

    # Treat denormal exponent as 1
    if a_exp == 0:
        a_exp = 1
    if b_exp == 0:
        b_exp = 1

    # Special cases (checked on ORIGINAL packed values)
    a_exp_orig = (a_uint >> 23) & 0xFF
    a_mant_orig = a_uint & 0x7FFFFF
    b_exp_orig = (b_uint >> 23) & 0xFF
    b_mant_orig = b_uint & 0x7FFFFF

    # NaN A
    if a_exp_orig == EXP_MAX and a_mant_orig != 0:
        return a_uint | 0x00400000  # quiet NaN
    # NaN B
    if b_exp_orig == EXP_MAX and b_mant_orig != 0:
        return b_uint | 0x00400000
    # Inf + Inf
    if a_exp_orig == EXP_MAX and a_mant_orig == 0 and b_exp_orig == EXP_MAX and b_mant_orig == 0:
        if a_sign == b_sign:
            return a_uint
        else:
            return 0x7FC00000  # NaN
    # Inf A
    if a_exp_orig == EXP_MAX and a_mant_orig == 0:
        return a_uint
    # Inf B
    if b_exp_orig == EXP_MAX and b_mant_orig == 0:
        return b_uint
    # Zero + Zero
    if (a_uint & 0x7FFFFFFF) == 0 and (b_uint & 0x7FFFFFFF) == 0:
        return 0  # simplified: always +0
    # Zero A
    if (a_uint & 0x7FFFFFFF) == 0:
        return b_uint
    # Zero B
    if (b_uint & 0x7FFFFFFF) == 0:
        return a_uint

    # Align: ensure a_exp >= b_exp
    if a_exp < b_exp:
        a_sign, b_sign = b_sign, a_sign
        a_exp, b_exp = b_exp, a_exp
        a_mant, b_mant = b_mant, a_mant

    exp_diff = a_exp - b_exp
    if exp_diff > 24:
        b_mant = 0
    elif exp_diff > 0:
        b_mant = b_mant >> exp_diff

    # Add/subtract
    r_sign = a_sign
    r_exp = a_exp
    if a_sign == b_sign:
        r_mant = a_mant + b_mant
    else:
        if a_mant >= b_mant:
            r_mant = a_mant - b_mant
        else:
            r_mant = b_mant - a_mant
            r_sign = b_sign

    # Normalize
    if r_mant == 0:
        r_exp = 0
    if (r_mant >> 24) & 1:
        r_mant = r_mant >> 1
        r_exp = r_exp + 1

    # Pack
    if r_exp >= EXP_MAX:
        return (r_sign << 31) | (EXP_MAX << 23)  # infinity
    else:
        return (r_sign << 31) | ((r_exp & 0xFF) << 23) | (r_mant & 0x7FFFFF)


def float_to_uint(f):
    """Convert Python float to IEEE 754 binary32 uint."""
    return struct.unpack('>I', struct.pack('>f', f))[0]

def uint_to_float(u):
    """Convert IEEE 754 binary32 uint to Python float."""
    return struct.unpack('>f', struct.pack('>I', u))[0]

def make_float(sign, exp, mant):
    """Build IEEE 754 binary32 from components."""
    return (sign << 31) | ((exp & 0xFF) << 23) | (mant & 0x7FFFFF)

# ===========================================================================
# Test vector definitions
# ===========================================================================

vectors = []  # (a_hex, b_hex, mode, expected_hex, category)

def add_vector(a, b, mode, category):
    expected = fadd_ref(a, b, mode)
    vectors.append((a, b, mode, expected, category))

# --- Normal arithmetic: same exponent, same sign ---
# 1.0 + 1.0
add_vector(0x3F800000, 0x3F800000, 0, "normal_same_exp_same_sign")
# 1.5 + 0.5
add_vector(0x3FC00000, 0x3F000000, 0, "normal_same_exp_same_sign")
# 1.25 + 1.75
add_vector(0x3FA00000, 0x3FE00000, 0, "normal_same_exp_same_sign")
# 2.0 + 2.0
add_vector(0x40000000, 0x40000000, 0, "normal_same_exp_same_sign")
# Large: 2^20 + 2^20
add_vector(float_to_uint(2**20), float_to_uint(2**20), 0, "normal_same_exp_same_sign")
# Negative: -1.0 + -1.0
add_vector(0xBF800000, 0xBF800000, 0, "normal_same_exp_same_sign")
# -3.5 + -1.5
add_vector(float_to_uint(-3.5), float_to_uint(-1.5), 0, "normal_same_exp_same_sign")

# --- Normal arithmetic: same exponent, different sign (cancellation) ---
# 1.0 + (-1.0) = 0
add_vector(0x3F800000, 0xBF800000, 0, "cancellation")
# 1.5 + (-1.5) = 0
add_vector(0x3FC00000, 0xBFC00000, 0, "cancellation")
# 3.0 + (-1.0) = 2.0
add_vector(0x40400000, 0xBF800000, 0, "cancellation_partial")
# -5.0 + 3.0 = -2.0
add_vector(float_to_uint(-5.0), float_to_uint(3.0), 0, "cancellation_partial")
# 1.0 + (-2.0) = -1.0 (b larger)
add_vector(0x3F800000, 0xC0000000, 0, "cancellation_b_larger")
# -1.0 + 2.0 = 1.0
add_vector(0xBF800000, 0x40000000, 0, "cancellation_b_larger")

# --- Different exponents: small differences (1, 2, 5) ---
# exp diff = 1: 2.0 + 1.0 = 3.0
add_vector(0x40000000, 0x3F800000, 0, "exp_diff_1")
# exp diff = 1: 1.0 + 2.0 = 3.0 (reversed)
add_vector(0x3F800000, 0x40000000, 0, "exp_diff_1")
# exp diff = 2: 4.0 + 1.0 = 5.0
add_vector(0x40800000, 0x3F800000, 0, "exp_diff_2")
# exp diff = 2: 1.0 + 0.25 = 1.25
add_vector(0x3F800000, 0x3E800000, 0, "exp_diff_2")
# exp diff = 5: 32.0 + 1.0 = 33.0
add_vector(float_to_uint(32.0), float_to_uint(1.0), 0, "exp_diff_5")
# exp diff = 5: subtraction: 32.0 + (-1.0) = 31.0
add_vector(float_to_uint(32.0), float_to_uint(-1.0), 0, "exp_diff_5_sub")

# --- Different exponents: near mantissa width (23, 24, 25) ---
# exp diff = 23: 2^23 + 1.0 = 8388609.0
add_vector(float_to_uint(2.0**23), float_to_uint(1.0), 0, "exp_diff_23")
# exp diff = 24: 2^24 + 1.0 (1.0 shifts completely out)
add_vector(float_to_uint(2.0**24), float_to_uint(1.0), 0, "exp_diff_24")
# exp diff = 25: 2^25 + 1.0 (vanishes)
add_vector(float_to_uint(2.0**25), float_to_uint(1.0), 0, "exp_diff_25")
# exp diff > 24: huge + tiny
add_vector(float_to_uint(1.0e30), float_to_uint(1.0), 0, "exp_diff_huge")

# --- Different exponents: subtraction with alignment ---
# 2.0 - 1.0 = 1.0
add_vector(float_to_uint(2.0), float_to_uint(-1.0), 0, "sub_aligned")
# 4.0 - 3.0 = 1.0
add_vector(float_to_uint(4.0), float_to_uint(-3.0), 0, "sub_aligned")
# 100.0 - 99.0 = 1.0
add_vector(float_to_uint(100.0), float_to_uint(-99.0), 0, "sub_aligned")
# 1.0 - 0.5 = 0.5
add_vector(float_to_uint(1.0), float_to_uint(-0.5), 0, "sub_aligned")

# --- Special values: zeros ---
# +0 + +0 = +0
add_vector(0x00000000, 0x00000000, 0, "zero_pp")
# +0 + -0 = +0
add_vector(0x00000000, 0x80000000, 0, "zero_pn")
# -0 + +0 = -0 (returns b=+0... no, returns a=+0... check)
add_vector(0x80000000, 0x00000000, 0, "zero_np")
# -0 + -0 = +0 (simplified: always +0 for 0+0)
add_vector(0x80000000, 0x80000000, 0, "zero_nn")
# 0 + 1.0 = 1.0
add_vector(0x00000000, 0x3F800000, 0, "zero_plus_normal")
# 1.0 + 0 = 1.0
add_vector(0x3F800000, 0x00000000, 0, "normal_plus_zero")
# -0 + 1.0 = 1.0
add_vector(0x80000000, 0x3F800000, 0, "negzero_plus_normal")

# --- Special values: infinities ---
# +Inf + 1.0 = +Inf
add_vector(0x7F800000, 0x3F800000, 0, "inf_plus_finite")
# 1.0 + +Inf = +Inf
add_vector(0x3F800000, 0x7F800000, 0, "finite_plus_inf")
# -Inf + 1.0 = -Inf
add_vector(0xFF800000, 0x3F800000, 0, "neg_inf_plus_finite")
# +Inf + +Inf = +Inf
add_vector(0x7F800000, 0x7F800000, 0, "inf_plus_inf_same")
# -Inf + -Inf = -Inf
add_vector(0xFF800000, 0xFF800000, 0, "neg_inf_plus_neg_inf")
# +Inf + -Inf = NaN
add_vector(0x7F800000, 0xFF800000, 0, "inf_plus_neg_inf")
# -Inf + +Inf = NaN
add_vector(0xFF800000, 0x7F800000, 0, "neg_inf_plus_inf")
# +Inf + -1.0 = +Inf
add_vector(0x7F800000, 0xBF800000, 0, "inf_plus_neg_finite")

# --- Special values: NaN ---
# qNaN + 1.0 = qNaN (a propagated)
add_vector(0x7FC00000, 0x3F800000, 0, "qnan_plus_finite")
# 1.0 + qNaN = qNaN (b propagated)
add_vector(0x3F800000, 0x7FC00000, 0, "finite_plus_qnan")
# qNaN + qNaN = qNaN (a propagated)
add_vector(0x7FC00000, 0x7FC00000, 0, "qnan_plus_qnan")
# sNaN + 1.0 = qNaN (a quieted)
add_vector(0x7F800001, 0x3F800000, 0, "snan_plus_finite")
# 1.0 + sNaN = qNaN (b quieted)
add_vector(0x3F800000, 0x7F800001, 0, "finite_plus_snan")
# NaN with payload
add_vector(0x7FC0DEAD, 0x3F800000, 0, "nan_payload")
# -NaN + 1.0
add_vector(0xFFC00000, 0x3F800000, 0, "neg_qnan")
# qNaN + Inf
add_vector(0x7FC00000, 0x7F800000, 0, "qnan_plus_inf")
# Inf + qNaN
add_vector(0x7F800000, 0x7FC00000, 0, "inf_plus_qnan")

# --- Denormals ---
# Smallest denormal + 0
add_vector(0x00000001, 0x00000000, 0, "denorm_plus_zero")
# 0 + smallest denormal
add_vector(0x00000000, 0x00000001, 0, "zero_plus_denorm")
# Smallest denormal + smallest denormal
add_vector(0x00000001, 0x00000001, 0, "denorm_plus_denorm")
# Largest denormal + 0
add_vector(0x007FFFFF, 0x00000000, 0, "largest_denorm_plus_zero")
# Denormal + normal (normal much larger)
add_vector(0x00000001, 0x3F800000, 0, "denorm_plus_normal")
# Normal + denormal
add_vector(0x3F800000, 0x00000001, 0, "normal_plus_denorm")
# Negative denormal
add_vector(0x80000001, 0x00000000, 0, "neg_denorm_plus_zero")
# Denormal + denormal (different signs, cancel)
add_vector(0x00000001, 0x80000001, 0, "denorm_cancel")
# Largest denormal + largest denormal
add_vector(0x007FFFFF, 0x007FFFFF, 0, "largest_denorm_add")

# --- Overflow ---
# MAX_FLOAT + MAX_FLOAT -> Inf
MAX_FLOAT = 0x7F7FFFFF  # ~3.4028235e38
add_vector(MAX_FLOAT, MAX_FLOAT, 0, "overflow_to_inf")
# MAX_FLOAT + 1 ulp of MAX_FLOAT
add_vector(MAX_FLOAT, 0x73800000, 0, "overflow_near_max")
# Large + large
add_vector(float_to_uint(1.0e38), float_to_uint(1.0e38), 0, "overflow_large")

# --- Underflow ---
# MIN_NORMAL - (almost MIN_NORMAL) -> denormal
MIN_NORMAL = 0x00800000  # 2^-126
add_vector(MIN_NORMAL, 0x80800000 | 1, 0, "underflow_to_denorm")
# Tiny - tiny -> zero
add_vector(0x00800000, 0x80800000, 0, "tiny_cancel_to_zero")

# --- Mantissa boundary cases ---
# All mantissa bits set + 1 ulp (carry propagation)
add_vector(0x3FFFFFFF, 0x3F800000, 0, "mant_carry_propagate")
# Alternating bits
add_vector(make_float(0, 127, 0x555555), make_float(0, 127, 0x2AAAAA), 0, "mant_alternating")
# Single bit set in mantissa
add_vector(make_float(0, 127, 1), make_float(0, 127, 1), 0, "mant_lsb")
# MSB of mantissa only
add_vector(make_float(0, 127, 0x400000), make_float(0, 127, 0x400000), 0, "mant_msb")

# --- Sign combinations on normals ---
# +a + +b (already covered)
# +a + -b where a > b
add_vector(float_to_uint(5.0), float_to_uint(-3.0), 0, "sign_pos_minus_smaller")
# +a + -b where a < b
add_vector(float_to_uint(3.0), float_to_uint(-5.0), 0, "sign_pos_minus_larger")
# -a + +b where |a| > |b|
add_vector(float_to_uint(-5.0), float_to_uint(3.0), 0, "sign_neg_plus_smaller")
# -a + +b where |a| < |b|
add_vector(float_to_uint(-3.0), float_to_uint(5.0), 0, "sign_neg_plus_larger")
# -a + -b
add_vector(float_to_uint(-5.0), float_to_uint(-3.0), 0, "sign_neg_neg")

# --- Powers of 2 ---
add_vector(float_to_uint(0.5), float_to_uint(0.5), 0, "pow2_half")
add_vector(float_to_uint(0.25), float_to_uint(0.25), 0, "pow2_quarter")
add_vector(float_to_uint(64.0), float_to_uint(64.0), 0, "pow2_64")
add_vector(float_to_uint(0.125), float_to_uint(0.875), 0, "pow2_mixed")

# --- Near-integer values ---
add_vector(float_to_uint(1.0000001), float_to_uint(1.0000001), 0, "near_integer")
add_vector(float_to_uint(16777215.0), float_to_uint(1.0), 0, "near_2pow24")
add_vector(float_to_uint(16777216.0), float_to_uint(1.0), 0, "exact_2pow24")

# --- Symmetry checks (a+b should equal b+a) ---
add_vector(float_to_uint(1.5), float_to_uint(2.5), 0, "commutative_1")
add_vector(float_to_uint(2.5), float_to_uint(1.5), 0, "commutative_2")
add_vector(float_to_uint(-1.5), float_to_uint(3.5), 0, "commutative_3")
add_vector(float_to_uint(3.5), float_to_uint(-1.5), 0, "commutative_4")

# --- Extreme exponents ---
add_vector(make_float(0, 1, 0), make_float(0, 1, 0), 0, "min_exp_normal")
add_vector(make_float(0, 254, 0x7FFFFF), make_float(0, 254, 0x7FFFFF), 0, "max_exp_normal")
add_vector(make_float(0, 254, 0), make_float(0, 1, 0), 0, "extreme_exp_diff")

# --- Additional coverage to reach 100+ ---
# Pi-like values
add_vector(float_to_uint(3.14159), float_to_uint(2.71828), 0, "irrational_approx")
# Subtraction producing denormal
add_vector(make_float(0, 1, 1), make_float(1, 1, 0), 0, "sub_to_denorm")
# Add smallest normal to itself
add_vector(0x00800000, 0x00800000, 0, "min_normal_double")
# Carry chain: mantissa all 1s + 1
add_vector(make_float(0, 127, 0x7FFFFF), make_float(0, 127, 0x000001), 0, "mant_all_ones_plus_1")
# exp diff = 10
add_vector(float_to_uint(1024.0), float_to_uint(1.0), 0, "exp_diff_10")
# exp diff = 15
add_vector(float_to_uint(32768.0), float_to_uint(1.0), 0, "exp_diff_15")
# exp diff = 20
add_vector(float_to_uint(1048576.0), float_to_uint(1.0), 0, "exp_diff_20")
# Negative overflow
add_vector(0xFF7FFFFF, 0xFF7FFFFF, 0, "neg_overflow_to_neg_inf")
# Opposite signs, equal magnitude normals
add_vector(float_to_uint(42.0), float_to_uint(-42.0), 0, "cancel_42")
# Opposite signs, nearly equal
add_vector(make_float(0, 127, 0x000001), make_float(1, 127, 0x000000), 0, "near_cancel")
# Self + self for various exponents
add_vector(make_float(0, 50, 0), make_float(0, 50, 0), 0, "double_exp50")
add_vector(make_float(0, 100, 0), make_float(0, 100, 0), 0, "double_exp100")
add_vector(make_float(0, 200, 0), make_float(0, 200, 0), 0, "double_exp200")
# Small negative + large positive
add_vector(float_to_uint(-0.001), float_to_uint(1000.0), 0, "small_neg_large_pos")
# Large negative + small positive
add_vector(float_to_uint(-1000.0), float_to_uint(0.001), 0, "large_neg_small_pos")

# ===========================================================================
# Output
# ===========================================================================

# Verify we have enough vectors
print(f"Generated {len(vectors)} test vectors", file=sys.stderr)

# Output CSV
with open("test_vectors.csv", "w") as f:
    f.write("a_hex,b_hex,mode,expected_hex,expected_dec,category\n")
    for a, b, mode, exp, cat in vectors:
        f.write(f"0x{a:08X},0x{b:08X},{mode},0x{exp:08X},{exp},{cat}\n")

# Output .cast3 test file
with open("../../tests/interp/interp_fadd_comprehensive.cast3", "w") as f:
    f.write("(* interp_fadd_comprehensive.cast3 — comprehensive IEEE 754 fadd test *)\n")
    f.write(f"(* {len(vectors)} test vectors across {len(set(c for _,_,_,_,c in vectors))} categories *)\n")
    f.write("(* Generated by gen_test_vectors.py *)\n\n")
    f.write("interface InterpFaddComprehensive;\n")
    f.write("  type T <: process (port +R : bits[32]);\n")
    f.write("end InterpFaddComprehensive.\n\n")
    f.write("module InterpFaddComprehensive;\n")
    f.write("  reveal T = process\n")
    f.write("    chp {\n")
    f.write("      procedure fadd(a : -bits[32]; b : -bits[32]; mode : -nat) : bits[32] = begin\n")
    f.write("        var EXP_MAX : nat = 255;\n")
    f.write("        var a_sign : bits[1] = a{31:31};\n")
    f.write("        var a_exp : nat = a{30:23};\n")
    f.write("        var a_mant : bits[26] = a{22:0};\n")
    f.write("        var b_sign : bits[1] = b{31:31};\n")
    f.write("        var b_exp : nat = b{30:23};\n")
    f.write("        var b_mant : bits[26] = b{22:0};\n")
    f.write("        var result : bits[32] = 0;\n")
    f.write("        var is_special : bool = false;\n\n")
    f.write("        (* Add implicit 1 for normals *)\n")
    f.write("        #[ a_exp # 0 -> a_mant := (1 << 23) | a_mant ];\n")
    f.write("        #[ b_exp # 0 -> b_mant := (1 << 23) | b_mant ];\n")
    f.write("        #[ a_exp = 0 -> a_exp := 1 ];\n")
    f.write("        #[ b_exp = 0 -> b_exp := 1 ];\n\n")
    f.write("        (* Special cases *)\n")
    f.write("        #[ (a{30:23} = EXP_MAX) & (a{22:0} # 0) ->\n")
    f.write("            result := a | 16_00400000; is_special := true ];\n")
    f.write("        #[ is_special = false & (b{30:23} = EXP_MAX) & (b{22:0} # 0) ->\n")
    f.write("            result := b | 16_00400000; is_special := true ];\n")
    f.write("        #[ is_special = false & (a{30:23} = EXP_MAX) & (a{22:0} = 0) & (b{30:23} = EXP_MAX) & (b{22:0} = 0) ->\n")
    f.write("            [ a_sign = b_sign -> result := a\n")
    f.write("            : else -> result := 16_7FC00000\n")
    f.write("            ];\n")
    f.write("            is_special := true ];\n")
    f.write("        #[ is_special = false & (a{30:23} = EXP_MAX) & (a{22:0} = 0) ->\n")
    f.write("            result := a; is_special := true ];\n")
    f.write("        #[ is_special = false & (b{30:23} = EXP_MAX) & (b{22:0} = 0) ->\n")
    f.write("            result := b; is_special := true ];\n")
    f.write("        #[ is_special = false & (a{30:0} = 0) & (b{30:0} = 0) ->\n")
    f.write("            result := 0; is_special := true ];\n")
    f.write("        #[ is_special = false & (a{30:0} = 0) ->\n")
    f.write("            result := b; is_special := true ];\n")
    f.write("        #[ is_special = false & (b{30:0} = 0) ->\n")
    f.write("            result := a; is_special := true ];\n\n")
    f.write("        #[ is_special = false ->\n\n")
    f.write("          (* Align: ensure a_exp >= b_exp *)\n")
    f.write("          #[ a_exp < b_exp ->\n")
    f.write("              var ts : bits[1] = a_sign; var te : nat = a_exp; var tm : bits[26] = a_mant;\n")
    f.write("              a_sign := b_sign; a_exp := b_exp; a_mant := b_mant;\n")
    f.write("              b_sign := ts; b_exp := te; b_mant := tm\n")
    f.write("          ];\n")
    f.write("          var exp_diff : nat = a_exp - b_exp;\n")
    f.write("          #[ exp_diff > 24 -> b_mant := 0\n")
    f.write("          : exp_diff > 0 -> b_mant := b_mant >> exp_diff\n")
    f.write("          : else -> skip\n")
    f.write("          ];\n\n")
    f.write("          (* Add/subtract *)\n")
    f.write("          var r_sign : bits[1] = a_sign;\n")
    f.write("          var r_exp : nat = a_exp;\n")
    f.write("          var r_mant : bits[26] = 0;\n")
    f.write("          [ a_sign = b_sign -> r_mant := a_mant + b_mant\n")
    f.write("          : else ->\n")
    f.write("              [ a_mant >= b_mant -> r_mant := a_mant - b_mant\n")
    f.write("              : else -> r_mant := b_mant - a_mant; r_sign := b_sign\n")
    f.write("              ]\n")
    f.write("          ];\n\n")
    f.write("          (* Normalize *)\n")
    f.write("          #[ r_mant = 0 -> r_exp := 0 ];\n")
    f.write("          #[ r_mant{24:24} = 1 ->\n")
    f.write("              r_mant := r_mant >> 1;\n")
    f.write("              r_exp := r_exp + 1\n")
    f.write("          ];\n\n")
    f.write("          (* Pack *)\n")
    f.write("          [ r_exp >= EXP_MAX ->\n")
    f.write("              result := (r_sign << 31) | (EXP_MAX << 23)\n")
    f.write("          : else ->\n")
    f.write("              result := (r_sign << 31) | ((r_exp & 16_FF) << 23) | (r_mant & 16_7FFFFF)\n")
    f.write("          ]\n")
    f.write("        ];\n\n")
    f.write("        fadd := result\n")
    f.write("      end;\n\n")

    # Write test vector assertions
    f.write(f"      (* === {len(vectors)} test vectors === *)\n")
    f.write("      var pass_count : nat = 0;\n")
    f.write("      var fail_count : nat = 0;\n")
    f.write("      var r : bits[32] = 0;\n\n")

    for i, (a, b, mode, exp, cat) in enumerate(vectors):
        f.write(f"      (* #{i+1}: {cat} *)\n")
        f.write(f"      r := fadd(16_{a:08X}, 16_{b:08X}, {mode});\n")
        f.write(f"      [ r = {exp} -> pass_count := pass_count + 1\n")
        f.write(f"      : else -> fail_count := fail_count + 1; print(r)\n")
        f.write(f"      ];\n\n")

    f.write("      (* Print summary *)\n")
    f.write("      print(pass_count);\n")
    f.write("      print(fail_count);\n")
    f.write("      R!0\n")
    f.write("    }\n")
    f.write("  end;\n")
    f.write("begin\n")
    f.write("end InterpFaddComprehensive.\n")

print(f"Wrote test_vectors.csv ({len(vectors)} vectors)", file=sys.stderr)
print(f"Wrote interp_fadd_comprehensive.cast3", file=sys.stderr)

# Print summary by category
cats = {}
for _, _, _, _, c in vectors:
    cats[c] = cats.get(c, 0) + 1
print("\nCategory counts:", file=sys.stderr)
for c in sorted(cats.keys()):
    print(f"  {c}: {cats[c]}", file=sys.stderr)
