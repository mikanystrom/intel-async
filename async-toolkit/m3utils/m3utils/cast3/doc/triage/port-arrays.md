# Triage: Port Array Investigation

Date: 2026-05-16

## Feature Description

Two distinct features:

**Port Arrays** — array of ports, each index is a separate channel:
```
-L : port array [0..1] of nat[8]
```
Each `L[i]` is independent. Use case: routers, crossbars, multi-bank.

**Channel Arrays** — single channel carrying array data:
```
+X : port vec3   (* where vec3 = array [0..2] of bits[8] *)
```
One channel, payload is multi-element array.

## Current Status

| Layer | Port Arrays | Channel Arrays |
|-------|------------|----------------|
| Parser | PASS | PASS |
| Elaborator | Partial | FAILS (import resolution) |
| cast3c cellinfo | Implemented | Not reached |
| compile6! (range) | **FAILS** | Not reached |
| cspc runtime | Works natively | Presumably works |

## Port-Array-Basic Error

```
ERROR: cast3c -c: ("not a channel type I understand : "
  (channel CAST3-GENERIC (integer #f #f 8 (0 255)) 1 -1 f ()))
```

The cellinfo builder correctly wraps port arrays into
`(array (range 0 1) (channel CAST3-GENERIC ...))`. But during
compile6! (range analysis), `get-channel-type-bit-width` in
`csp/src/vars.scm:489` extracts the inner channel from the array
but doesn't recognize `CAST3-GENERIC` as a valid channel marker.
It only handles `standard.channel.bd`, `standard.channel.bool`, etc.

A scalar CAST3-GENERIC bypass exists in `csp/src/type.scm:87-89`
but is not reached for array-indexed port access.

## Fix Required

For port arrays: add CAST3-GENERIC handling in
`get-channel-type-bit-width` (~10 lines).

For channel arrays: requires elaborator cross-file type resolution
to work first (broader issue).

## Test Coverage

| Test | Status |
|------|--------|
| port-array-basic | FAIL (compile6!) |
| chan-array | FAIL (elaborator) |
| chan-array-2d | FAIL (elaborator) |
| chan-array-record | FAIL (elaborator) |
| chan-array-enum | FAIL (elaborator) |

No test has ever passed end-to-end (no .result files exist).

## Key Files

- `cast3/cast3c/src/cast3c-driver.scm:270-322` — cellinfo builder
- `csp/src/vars.scm:489-513` — get-channel-type-bit-width (failure site)
- `csp/src/type.scm:86-90` — scalar CAST3-GENERIC bypass
- `cast3/doc/port-arrays-study.md` — design study (April 2026)
