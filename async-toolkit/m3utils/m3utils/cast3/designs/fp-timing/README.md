# Fp(64) — Floating-Point via bits[64] and FFI

CHP-3 has no floating-point type. But `bits[64]` holds exactly
64 bits, and IEEE 754 double-precision values are exactly 64 bits.
By passing raw bit patterns through `bits[64]` channels and
variables, CHP-3 can manipulate floating-point values using
external procedures for conversion.

## How It Works

```
CHP-3 world          Scheme FFI world
─────────────        ──────────────────
bits[64]        ←→   integer (scaled microseconds)
                     ↕
                     LONGREAL (IEEE 754 double)
```

Since mscheme cannot directly LOOPHOLE between LONGREAL and
INTEGER, we use **scaled-integer encoding**: the bits[64] value
stores microseconds as an integer. Scheme procedures convert
between this representation and inexact (LONGREAL) arithmetic.

When `cast3interp` is built with `SchemeStubs("Time")`, the
`time_now_fp64` procedure calls `Time.Now` directly and encodes
the result. In plain mscheme, a monotonic counter simulates time.

## Files

- `FpTiming.cast3` — CHP-3 design that times compute work
- `FpTiming.setup` — Scheme FFI implementations

## Running

```sh
bash cast3/scripts/run-interp.sh cast3/designs/fp-timing/FpTiming.cast3
```

## External Procedures

| CHP-3 signature | Scheme binding | Description |
|-----------------|----------------|-------------|
| `time_now_fp64() : bits[64]` | `fp64-time-now` | Wall-clock time as Fp(64) |
| `fp64_sub(a, b) : bits[64]` | `fp64-sub` | Floating-point subtraction |
| `fp64_mul(a, b) : bits[64]` | `fp64-mul` | Floating-point multiplication |
| `print_fp64(x)` | `fp64-print` | Print float value |
| `fp64_to_usec(x) : nat` | `fp64-to-usec` | Convert to microseconds |

## True IEEE 754 Approach

For true bit-level IEEE 754 representation (not scaled integers),
the `cast3interp` binary would need a helper module that uses M3's
`LOOPHOLE` to convert between `LONGREAL` and `Word.T` pairs:

```modula3
PROCEDURE LongRealToBits(x: LONGREAL): ARRAY [0..1] OF Word.T =
  BEGIN RETURN LOOPHOLE(x, ARRAY [0..1] OF Word.T) END;
```

This would be exposed via `SchemeStubs` and bound as:
```
external procedure time_now_bits() : bits[64] = m3 "FpHelper.TimeNowBits";
```
