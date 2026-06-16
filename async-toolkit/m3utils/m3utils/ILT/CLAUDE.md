# CLAUDE.md — ILT (Inverse Lithography Technology) Project

## What This Is

A Modula-3 implementation of Inverse Lithography Technology (ILT) — computational
mask optimization for sub-wavelength photolithography. Sibling project to `Al_Ga/`
in the m3utils tree.

The theoretical background is documented in `doc/primer.tex`.

## Project Structure

```
ILT/
├── doc/              LaTeX documentation (primer.tex, primer.pdf)
├── gridlib/          2D complex grid with FFT support
│   └── src/          Grid2D.{i3,m3}
├── litholib/         Forward imaging model + ILT optimization
│   └── src/          Litho.{i3,m3}
├── iltdemo/          Demo program (contact hole optimization)
│   └── src/          Main.m3
├── m3overrides       Build config (build_standalone + local overrides)
└── CLAUDE.md         This file
```

## Build System

This project follows the same conventions as `Al_Ga/` and the parent m3utils tree.

### Building

```sh
export PATH=/Users/mika/cm3/install/bin:$PATH

# Build libraries first, then program:
cd gridlib/src  && cm3 -override
cd litholib/src && cm3 -override
cd iltdemo/src  && cm3 -override

# Run:
./iltdemo/ARM64_DARWIN/iltdemo
```

The `-override` flag is required — it reads `m3overrides` to resolve local
inter-package dependencies (gridlib, litholib) without shipping to the system
package pool.

### Dependencies

**System packages** (must be installed via `cm3 -ship`):
- `libm3` — standard library
- `arithmetic` — complex numbers (`LongRealComplex`), vectors, matrices
- `fft` — 1D FFT (power-of-2, pure M3; lives at `cm3/m3-libs/fft/`)

**Local packages** (resolved via m3overrides):
- `gridlib` — 2D complex grid + 2D FFT (row-column decomposition)
- `litholib` — coherent forward model, sigmoid resist, adjoint gradient, gradient descent

### m3makefile / m3overrides Pattern

Each package `src/m3overrides` contains:
```
ILT = path() & "/../.."
include(ILT & "/m3overrides")
```

Top-level `m3overrides`:
```
build_standalone()
override("gridlib",  ILT)
override("litholib", ILT)
```

## Modula-3 Conventions

- `.i3` files = interfaces, `.m3` files = implementations
- `Module("Foo")` in m3makefile compiles `Foo.i3` + `Foo.m3`
- PascalCase for module and type names
- Build artifacts: `<package>/ARM64_DARWIN/`
- Complex numbers: `LongRealComplex.T = RECORD re, im: LONGREAL END`
- FFT: `NEW(FFT.T).forward(arr)` / `.inverse(arr)` on `REF ARRAY OF LongRealComplex.T`

## Key Interfaces

### Grid2D (gridlib)

```modula3
TYPE T <: Public;
  init(n): T                  (* n x n complex grid, power-of-2 *)
  get/set(i,j): C.T           (* complex element access *)
  getReal/setReal(i,j)        (* real-only convenience *)
  copy(): T                   (* deep copy *)
  fftForward() / fftInverse() (* in-place 2D FFT *)
  mulPointwise(other)         (* element-wise complex multiply *)
  intensity(): 2D LONGREAL    (* |z|^2 for all elements *)
```

### Litho (litholib)

```modula3
TYPE Params = RECORD n, na, lambda, pitch, steepness, threshold END;
TYPE T <: Public;
  init(params, target): T     (* set up imaging system + target *)
  forward(mask): Grid2D.T     (* coherent E-field at wafer: IFFT(FFT(M)*H) *)
  aerialIntensity(mask)       (* |E|^2 *)
  resist(intensity)           (* sigmoid model *)
  cost(mask): LONGREAL        (* L2 error *)
  gradient(mask): Grid2D.T    (* adjoint dJ/dM *)
  step(mask, alpha): Grid2D.T (* one GD step, clamped [0,1] *)
  optimize(mask, alpha, n)    (* n gradient descent steps *)
```

## CM3 Libraries Available for Future Work

Located in `/Users/mika/cm3/cm3/`:

| Library | Package name | What it provides |
|---------|-------------|-----------------|
| `m3-libs/fftw` | `m3fftw` | FFTW bindings (fast 2D/3D FFT) |
| `m3-libs/arithmetic` | `arithmetic` | Complex numbers, vectors, matrices, Fourier, eigensolvers |
| `caltech-other/matrix` | `matrix` | SVD, LU, Newton (needed for TCC eigendecomposition / SOCS) |
| `caltech-other/minimize` | `minimize` | Conjugate gradient, Powell, line search (for L-BFGS-style optimization) |
| `caltech-other/simplegrid` | `simplegrid` | 2D regular grid structures |
| `m3-libs/wellfett` | `wellfett` | Wavelets, convolution, signal processing |

## Current State (June 2026)

Working coherent-imaging ILT with gradient descent on a 64x64 grid. The demo
optimizes a 16px contact hole (800nm at 50nm pitch) with NA=0.85, λ=193nm.
Cost drops ~500x over 200 iterations.

## Planned Next Steps

1. **Sub-wavelength targets** — shrink features to force SRAF emergence
2. **SOCS partially coherent imaging** — TCC eigendecomposition via SVD
3. **TV regularization** — Total Variation penalty for manufacturable masks
4. **Better optimizer** — conjugate gradient or L-BFGS via `minimize` package
5. **Gnuplot visualization** — use m3utils `gnuplot` library for mask/intensity plots
6. **Phase-shifting masks** — extend mask to complex-valued (phase + amplitude)
