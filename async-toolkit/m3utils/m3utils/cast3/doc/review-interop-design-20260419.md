# Critical Review: Foreign Function/Process Interface Design

Date: April 19, 2026
Reviewer: Agent C
Sources: DESIGN.md, CastPort.i3, CastProcess.i3, CastProcessRep.i3,
CastProcess.m3, CastM3.i3, CastObject.i3, manual Ch17

---

## 1. CastPort Blocking API: Is It Realistic?

The CastPort API (`Send`, `Recv`, `Probe`, `Peek`) presents blocking
semantics to foreign code. The implementation (CastProcess.m3) bridges
to cspc's cooperative scheduler via a thread-based mechanism:

```
Foreign thread                Scheduler thread
   |                              |
   Send(port, val)                |
   → set opKind := Send           |
   → WAIT on p.cond              MonitorClosure.run
   |                              → sees opKind # None
   |                              → schedules PortClosure
   |                              PortClosure.run
   |                              → ops.sendDynamic(buf, self)
   |                              → if ok: Signal(p.cond)
   ← wakes up                     |
```

**Verdict: FEASIBLE but with significant issues.**

**Issue B1: Polling, not event-driven.** The `MonitorClosure` (line 221)
reschedules itself every scheduler timestep to check for pending port
operations. This is polling — it burns scheduler cycles even when the
foreign thread is blocked. For a system with many foreign processes, this
is O(N*P) work per timestep (N foreign processes, P ports each).

**Issue B2: Probe is blocking.** `Probe(p)` (line 324) calls
`SubmitAndWait`, which blocks the foreign thread until the scheduler
runs. But a real probe is supposed to be non-blocking — it returns
immediately with `TRUE`/`FALSE`. The current implementation blocks the
foreign thread on every probe, serializing it with the scheduler. This
defeats the purpose of probing (which is to check without blocking).

**Issue B3: Peek is implemented as Recv.** `Peek(p)` (line 335) calls
`Recv(p)`, which consumes the value from the channel. The manual says
peek "reads the next value without consuming it" (cR is not incremented).
The implementation is functionally incorrect — it consumes the value.

---

## 2. Thread Model Soundness

**Architecture:** Each foreign process gets its own M3 thread. The
foreign thread calls blocking operations (Send/Recv) which park the
thread on a condition variable. The scheduler thread runs closures
that perform the actual channel operations.

**Verdict: SOUND in concept, fragile in practice.**

**Issue T1: No graceful shutdown.** When the foreign entry procedure
returns (line 242: `self.ff.alive := FALSE`), the MonitorClosure stops
rescheduling. But port closures already scheduled may still run on
dead ports. There is no fence between the foreign thread's exit and
the scheduler thread's port-closure execution.

**Issue T2: `alive` flag is not synchronized.** The `alive` field
(line 171) is read by `MonitorRun` (line 224) on the scheduler thread
and written by `ForeignApply` (line 242) on the foreign thread. There
is no mutex or memory barrier protecting this access. This is a data
race.

**Issue T3: Foreign exception handling.** If the foreign entry
procedure raises an M3 exception, `ForeignApply` does not catch it.
The uncaught exception will crash the foreign thread but `alive` will
never be set to `FALSE`, so the MonitorClosure will run forever.

---

## 3. Race Conditions

**Race R1: `alive` flag (described in T2 above).**

**Race R2: `opKind` access pattern.** In `Send()` (line 305):
```
LOCK p.mu DO p.opKind := OpKind.Send END;
SubmitAndWait(p);
```
The lock is released between setting `opKind` and entering the wait.
The MonitorClosure could run, see `opKind # None`, and schedule the
PortClosure. The PortClosure could complete, signal `p.cond`, and
the foreign thread could miss the signal because it hasn't entered
`WAIT` yet. However, `SubmitAndWait` re-checks `p.wakeup` inside
the lock:
```
LOCK p.mu DO
  WHILE NOT p.wakeup DO Thread.Wait(p.mu, p.cond) END;
  p.wakeup := FALSE;
END;
```
This is correct — the `wakeup` flag prevents the lost-signal problem.
**No race here.**

**Race R3: Probe `opKind` set without lock.** In `Probe()` (line 327):
```
p.opKind := OpKind.RecvProbe;
SubmitAndWait(p);
```
The `opKind` is set WITHOUT holding `p.mu`. The MonitorClosure reads
`opKind` under `p.mu` (line 228), but the foreign thread writes it
without the lock. This is a data race — the monitor could read a
partially-written `opKind` value.

**Compare with Send (line 305):** `LOCK p.mu DO p.opKind := ... END`.
Send correctly holds the lock; Probe does not.

---

## 4. Type Conversion Completeness

The boundary converts between internal channel representation
(`DynamicInt.T`/`Mpz.T`) and Cast* types. Let me audit each type:

| CHP-3 Type | Send Path | Recv Path | Status |
|------------|-----------|-----------|--------|
| `bits[W]` | TypeToMpz → sendDynamic | recvDynamic → maker | OK if maker provided |
| `nat[lo..hi]` | TypeToMpz → sendDynamic | recvDynamic → maker | OK if maker provided |
| `int[lo..hi]` | TypeToMpz → sendDynamic | recvDynamic → maker | OK if maker provided |
| `sbits[W]` | TypeToMpz → sendDynamic | recvDynamic → maker | OK if maker provided |
| `bool` | TypeToMpz (via MpzValue) | recvDynamic → ??? | **INCOMPLETE** |
| `enum` | TypeToMpz (via MpzValue) | recvDynamic → ??? | **INCOMPLETE** |
| `record` | **NOT SUPPORTED** | **NOT SUPPORTED** | **MISSING** |
| `string` | **NOT SUPPORTED** | **NOT SUPPORTED** | **MISSING** |
| `array` | **NOT SUPPORTED** | **NOT SUPPORTED** | **MISSING** |
| `set` | **NOT SUPPORTED** | **NOT SUPPORTED** | **MISSING** |
| `nil` | TypeToMpz (sets to 0) | MpzValue (width=0) | **WEAK** |

**Issue TC1: `CastType.T` referenced but deleted.** CastProcess.m3
imports `CastType` and uses `CastType.T` throughout (lines 21, 250,
270, 301, etc.). But `CastType.i3` was deleted in the runtime
redesign — it no longer exists! The type hierarchy root is now
`CastObject.T`. The code will not compile.

**Issue TC2: TypeToMpz only handles MpzValue.** The `TypeToMpz`
procedure (line 250) does TYPECASE and only handles `MpzValue`.
It does NOT handle `CastBits.T`, `CastNat.T`, `CastBool.T`,
`CastEnum.T`, `CastRecord.T`, etc. A foreign process that creates
a proper CastBits value and sends it will get a crash:
"unsupported type: CastBits".

**Issue TC3: Records, strings, arrays cannot cross the boundary.**
The channel infrastructure operates on `DynamicInt.T` (integers).
Records, strings, and arrays are compound types that cannot be
reduced to a single integer. There is no pack/unpack at the
foreign boundary. A foreign process cannot send or receive records.

**Issue TC4: No CastObject ↔ DynamicInt conversion layer.** The
DESIGN.md says conversion happens "at the foreign function boundary"
but the implementation only handles Mpz values, not the full Cast*
hierarchy. The `CastM3.i3` interface provides `ToInteger`/
`FromInteger` but there's no integration between CastM3 and the
port send/recv path.

---

## 5. Deadlock Potential

**Issue D1: Foreign process can deadlock the scheduler.** If the
foreign process blocks on `SubmitAndWait` but the MonitorClosure
is not running (e.g., the scheduler ran out of work), the foreign
thread will wait forever. The MonitorClosure keeps the scheduler
alive by rescheduling itself (line 235), but if it is not initially
scheduled (before the foreign thread starts its first operation),
there's a window where the foreign thread blocks with no monitor.

**However:** Looking at `StartRun` (line 205), the monitor is
scheduled immediately after forking the foreign thread (line 218:
`monitor.schedFn(monitor)`). This should prevent the gap.

**Issue D2: Mutual blocking between foreign processes.** Two foreign
processes communicating through a shared channel could deadlock if
both are sending (or both receiving) at the same time. This is a
normal CHP deadlock, not a design bug — the monitor/scheduler
mechanism handles it correctly.

**Issue D3: MonitorClosure starvation.** If the scheduler has a
large number of closures to run, the MonitorClosure might be
delayed, causing the foreign thread to wait longer than necessary.
This is a performance issue, not a correctness issue.

**Verdict:** No structural deadlock bugs in the design. The main
risk is the startup window (D1), which appears to be handled.

---

## 6. Scheme Integration via mscheme

**Issue SCH1: No concrete integration exists.** The manual says
`= scheme "host-model-loop"` binds to a Scheme procedure, but
there is no implementation of how mscheme would call a foreign
process entry point. The cast3c-generated wrapper (from our
earlier work) emits:
```
proc := SchemeEnvironment.Lookup("ext-printer");
SchemeApply.Apply1(proc, self);
```
But `SchemeEnvironment.Lookup` and `SchemeApply.Apply1` don't
exist in mscheme. These were placeholder names.

**Issue SCH2: mscheme runs on the main thread.** mscheme is not
thread-safe. A foreign process that calls mscheme procedures would
need to serialize with the main mscheme interpreter. Since the
CastProcess model forks a separate M3 thread for each foreign
process, calling mscheme from that thread would corrupt mscheme's
internal state.

**Issue SCH3: Scheme values ≠ Cast* values.** mscheme uses its own
value representation (`SchemeObject.T`). There's no conversion
between `CastObject.T` and `SchemeObject.T`. A Scheme foreign
process would need a bridge layer that converts at every port
operation.

**Verdict: NOT FEASIBLE without significant work.** The Scheme
integration requires: (1) a mscheme-to-Cast* value bridge, (2) a
thread-safety solution (either run mscheme on the scheduler thread
or use a lock), and (3) actual implementation of the Scheme lookup/
call mechanism.

---

## 7. Missing APIs

| Need | Current State | Impact |
|------|--------------|--------|
| Port direction query | Not exposed | Foreign code can't discover port directions |
| Port type query | Not exposed | Foreign code can't discover data types |
| Port name iteration | `PortTable.nth`/`name` exist | OK |
| Channel close/disconnect | Not supported | Foreign processes run forever |
| Error reporting | Process.Crash (fatal) | No recovery path |
| Timeout on Recv | Not supported | Foreign code can't time out |
| Select (wait on multiple ports) | Not supported | Must poll with Probe |
| Nondeterministic receive | Not supported | Can't implement CHP `[:` nondeterministic selection |
| Record send/recv | Not supported (TC3) | Can't use record-typed channels |
| Bulk transfer | Not supported | Must send/recv one value at a time |

**Issue API1: No Select/Guard mechanism.** A foreign process that
needs to wait on multiple ports (the common case: "receive from
whichever port has data") cannot do so. It must poll each port with
`Probe()`, which is both incorrect (B2) and inefficient. CHP's
nondeterministic selection `[: #A -> A?x : #B -> B?y ]` has no
foreign equivalent.

**Issue API2: No channel close.** When a foreign process finishes,
its port resources are never released. The `alive := FALSE` flag
stops the monitor, but the ports remain allocated and any partner
process waiting on them will block forever.

---

## Summary

| # | Category | Severity | Description |
|---|----------|----------|-------------|
| B1 | Performance | Medium | MonitorClosure polls every timestep |
| B2 | Correctness | **High** | Probe blocks instead of returning immediately |
| B3 | Correctness | **High** | Peek consumes value (should be non-consuming) |
| T1 | Correctness | Medium | No graceful shutdown / fence on process exit |
| T2 | Correctness | **High** | `alive` flag data race (no synchronization) |
| T3 | Correctness | Medium | Uncaught foreign exceptions leave process in limbo |
| R3 | Correctness | Medium | Probe sets `opKind` without lock |
| TC1 | Build | **Critical** | `CastType.i3` deleted but still referenced |
| TC2 | Completeness | **High** | TypeToMpz only handles MpzValue, not Cast* types |
| TC3 | Completeness | **High** | Records/strings/arrays can't cross boundary |
| TC4 | Design | Medium | No CastObject↔DynamicInt conversion layer |
| SCH1 | Completeness | **High** | Scheme integration is placeholder only |
| SCH2 | Correctness | **High** | mscheme is not thread-safe |
| SCH3 | Completeness | Medium | No SchemeObject↔CastObject bridge |
| API1 | Design | **High** | No Select/Guard for multi-port foreign processes |
| API2 | Completeness | Medium | No channel close / resource cleanup |

### Severity counts:
- **Critical:** 1 (TC1 — code won't compile)
- **High:** 8 (B2, B3, T2, TC2, TC3, SCH1, SCH2, API1)
- **Medium:** 7 (B1, T1, T3, R3, TC4, SCH3, API2)

### Priority actions:

1. **Fix TC1:** Replace all `CastType.T` references in CastProcess.m3
   and CastProcessRep.i3 with `CastObject.T` (the new root type)
2. **Fix B3:** Implement Peek as probe+read or buffered preview, not
   as a consuming Recv
3. **Fix B2:** Implement Probe as a non-blocking query (no
   SubmitAndWait), or at minimum make it a fast-path non-blocking check
4. **Fix T2:** Protect `alive` with a mutex or make it an atomic
5. **Fix TC2:** Add TYPECASE branches for CastBits, CastNat, CastBool,
   CastEnum in TypeToMpz, extracting the underlying integer value
6. **Design API1:** Add a `Select` procedure that waits on multiple
   ports — this is essential for any non-trivial foreign process
