# FFI + FPI Interop Demos

Date: April 19, 2026.

Six demos showing how CHP-3 code interoperates with M3 and
Scheme through the foreign function interface (FFI) and
foreign process interface (FPI).

## Demo 1: FFI — M3 external procedure

`ffi_m3_hamming.cast3` + `HammingM3.{i3,m3}`

An M3 procedure (Hamming weight / popcount) called from CHP
at runtime.  The external procedure is declared in the interface.
The M3 implementation is in `HammingM3.m3`.

The `.expected.sexp` shows the intended output WITH binding:
```
(func-external "hamming_weight" ... (binding "m3" "HammingM3.Weight"))
```

## Demo 2: FFI — Scheme external procedure

`ffi_scheme_hamming.cast3` + `hamming-weight.scm`

Same functionality implemented in Scheme.  The mscheme runtime
handles type conversion at the call boundary.

## Demo 3: FFI — elaboration-time constant

`ffi_elab_time.cast3`

An external procedure that would be called at elaboration time
to compute a compile-time constant (Hamming redundancy formula
for ECC).  The result folds into the design statically.

Currently the constant is hardcoded because the binding clause
(`= m3 "HammingM3.Redundancy"`) does not parse (parser conflict
in `ext_proc_bind` rule — Agent C domain).

## Demo 4: FPI — M3 foreign process

`fpi_host_model.cast3` + `HostModelM3.{i3,m3}`

A CHP process whose body is M3 code.  The M3 process uses
CastPort.Send/Recv for blocking communication on CHP channels.
Demonstrates a host model (register interface) that can do
arbitrary M3 computation.

The `.expected.sexp` shows the intended output with:
```
(reveal "T" (external-process (binding "m3" "HostModelM3.Run")))
```

## Demo 5: FPI — M3 testbench process

`fpi_testbench.cast3` + `AdderTbM3.{i3,m3}`

An M3 foreign process acting as a testbench: generates random
stimulus, drives a CHP adder DUT, and checks results against
a reference model.  Demonstrates testbench-in-M3 driving
CHP hardware.

## Demo 6: FFI — Record and Enum types

`ffi_record_enum.cast3` + `InstrDecodeM3.{i3,m3}`

An M3 procedure that decodes a 32-bit instruction word into a
CHP-3 record containing enum and nat fields.  Demonstrates:
- CastRecord.T construction from M3 (field-by-field)
- CastEnum.T creation from ordinal position
- CastOrdinal.T field extraction at the M3 boundary

The M3 implementation uses Word.Extract for bit-field extraction
and builds the result record using CastRecord methods.

## Status

| Demo | Parse | Elaborate | Compile | Run |
|------|-------|-----------|---------|-----|
| 1    | OK    | OK        | blocked | -   |
| 2    | OK    | OK        | blocked | -   |
| 3    | OK    | OK        | blocked | -   |
| 4    | OK    | OK        | blocked | -   |
| 5    | OK    | OK        | blocked | -   |
| 6    | OK    | OK        | blocked | -   |

All five demos parse and elaborate without errors.

### Blocked: parser conflict for binding clause

The grammar defines `ext_proc_bind` and `reveal_ext_proc` rules,
but the parser cannot reach them due to a reduce/reduce or
shift/reduce conflict.  Specifically:

- `external procedure f(-n : nat) : nat = m3 "Foo.Bar";` fails
  at the `=` after the return type.
- `reveal T = external process = m3 "Foo.Bar";` fails at
  `external`.

This is Agent C's domain.  The `.expected.sexp` files show the
intended S-expression output once the parser conflict is resolved.

### Blocked: codegen for FFI calls

The code generator (cast3c) does not yet emit M3 code for
external procedure calls or external process instantiation.
Specifically:

- `(func-external ... (binding "m3" "..."))` needs to emit
  an M3 procedure call with Cast* type conversion at the boundary.
- `(external-process (binding "m3" "..."))` needs to emit
  a CastProcess.Start call wiring the foreign thread to the
  CHP scheduler.

### File inventory

```
ffi_m3_hamming.cast3          Demo 1 CHP source
ffi_m3_hamming.expected.sexp  Demo 1 expected S-expression (with binding)
HammingM3.i3                  Demo 1 M3 interface
HammingM3.m3                  Demo 1 M3 implementation

ffi_scheme_hamming.cast3      Demo 2 CHP source
hamming-weight.scm            Demo 2 Scheme implementation

ffi_elab_time.cast3           Demo 3 CHP source

fpi_host_model.cast3          Demo 4 CHP source (requester only)
fpi_host_model.expected.sexp  Demo 4 expected S-expression (with ext process)
HostModelM3.i3                Demo 4 M3 interface
HostModelM3.m3                Demo 4 M3 implementation

fpi_testbench.cast3           Demo 5 CHP source (DUT + TB interface)
fpi_testbench.expected.sexp   Demo 5 expected S-expression (with ext process)
AdderTbM3.i3                  Demo 5 M3 testbench interface
AdderTbM3.m3                  Demo 5 M3 testbench implementation

ffi_record_enum.cast3         Demo 6 CHP source (record + enum FFI)
ffi_record_enum.expected.sexp Demo 6 expected S-expression
InstrDecodeM3.i3              Demo 6 M3 interface
InstrDecodeM3.m3              Demo 6 M3 implementation
```
