# Probe Guard Compilation Investigation (Phase 2.4)

## Summary

Probe-guarded selections compile through the full cast3c pipeline
(parse → elaborate → lower → cspc → codegen-m3) and produce
correct M3 code structure. However, the generated code has a
type width mismatch at channel recv sites that prevents cm3
compilation.

## Test Design

```cast3
interface ProbeGuardBasic;
  type T <: process (-A : port nat[8]; -B : port nat[8]; +R : port nat[8]);
end ProbeGuardBasic.

module ProbeGuardBasic;
  reveal T = process
    chp {
      var x : nat[8];
      begin
        *[ [ #A -> A?x; R!x
          [] #B -> B?x; R!x
        ] ]
      end
    }
  end;
begin end ProbeGuardBasic.
```

## Pipeline Results

### Step 1: Parser — OK
Parses correctly. Probe guards become `(probe (id A))` expressions
inside an `(if ...)` selection node. The `*[ [...] ]` infinite loop
wrapping is correctly recognized.

### Step 2: Elaborator — OK
Single-process mode. No subcells, no topology. Design elaborates
without errors.

### Step 3: Lowerer + CSPC — OK
The probe guards are lowered to a "waiting-if" pattern:
- `implement-waiting-if2` = `(probe (id A))`
- `implement-waiting-if3` = `(probe (id B))`
- `arrconv-wif8` = boolean array holding probe results
- `wif-state6` = round-robin state variable for fairness
- `conv-wif7` = selected guard index
- `not-done-conv-wif10` = loop control (repeat until a probe succeeds)

### Step 4: M3 Code Generation — OK (structurally)
The generated M3 code uses:
- `UInt8Chan.RecvProbe(frame.m3__A, cl)` — non-blocking probe
- Boolean array to collect probe results
- Sequential loop scanning guards with round-robin offset
- `local-if` branches to dispatch to the matching guard
- Proper `goto` control flow through closure blocks

The pattern is: probe all channels → find first true probe
(with round-robin fairness) → execute that guard's body → repeat.

### Step 5: cm3 Compilation — FAIL

Two errors at the `recv` statements inside guard bodies:

```
m3__ProbeGuardBasic.m3, line 643: Actual's type must equal VAR formal's (2.3.2): (x)
m3__ProbeGuardBasic.m3, line 670: Actual's type must equal VAR formal's (2.3.2): (x)
```

**Root cause:** The variable `x` is declared as `nat[8]` (range 0..255)
which the codegen widens to `UInt9.T` (9 bits) in the frame object.
But `UInt8Chan.Recv` takes `VAR x : UInt8.T`. The VAR formal requires
exact type equality in Modula-3, so `UInt9.T` ≠ `UInt8.T` is rejected.

This is the same recv-width-mismatch bug that affects any process
receiving into a variable whose declared width differs from the
channel type width. It's not specific to probe guards.

**Location:** `codegen-m3.scm`, in the recv statement emission.
The fix would be to recv into a temporary of the correct channel
width, then assign to the user variable with masking.

## Findings

### What works
1. Parser: probe syntax `#ch` fully supported
2. Elaborator: probe expressions handled correctly
3. Lowerer: waiting-if transformation is correct
4. CSPC: probe compilation produces valid CSP intermediate form
5. M3 codegen: waiting-if pattern generates correct control flow
6. RecvProbe: non-blocking probe call correctly generated

### What doesn't work
1. **recv-width mismatch:** `UInt8Chan.Recv` requires exact `UInt8.T`
   but frame variable is `UInt9.T`. This is a general codegen issue,
   not probe-specific.

### Priority
The recv-width mismatch blocks all channel-using tests where the
variable width differs from the channel width. This is likely masked
in existing tests because they either:
- Don't use channels (pure computation tests)
- Use topology-level wiring (testbench handles channel creation)

**Fix:** In `codegen-m3.scm`, recv into a temp of the channel's
exact type, then assign with masking: `temp := Chan.Recv(); x := temp`.

## Files

- Test: `cast3/tests/types/probe-guard-basic/src/ProbeGuardBasic.cast3`
- Generated: `cast3/tests/types/probe-guard-basic/ARM64_DARWIN/m3__ProbeGuardBasic.m3`
