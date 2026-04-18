# Manual Delta: External Processes

Date: April 18, 2026.

---

## Add to the Foreign Function Interop appendix

### External Processes

An external process has a normal CHP-3 port signature but
its body is implemented in a foreign language.  From the
rest of the system it is indistinguishable from a CHP
process — it participates in channels, is scheduled by the
simulator, and can be wired into subcells like any other
process.

#### Syntax

The interface is normal:

```
interface HostModel;
  type T <: process (-Cmd : port bits[32]; +Resp : port bits[32]);
end HostModel.
```

The module reveals an external process with a language tag
and entry point:

```
module HostModel;
  reveal T = external process = scheme "host-model-loop";
begin
end HostModel.
```

Wiring in subcells is normal:

```
subcells {
  var c1 := new(channel);
  var c2 := new(channel);
  var host := new HostModel.T(Cmd => c1, Resp => c2);
}
```

#### Scheduling

An external process is scheduled the same way as a cspc
compiled basic block.  The scheduler calls the foreign
entry point when a pending channel operation completes.
The foreign code does computation, then returns with the
next channel operation it wants to perform (send, receive,
or probe).  Same yield/resume mechanism as compiled CHP —
no threads, no special scheduling.

#### M3 Implementation

The foreign process is a subtype of `Process.T`:

```modula3
TYPE ForeignProcess = Process.T OBJECT
  entry: PROCEDURE(self: ForeignProcess);
OVERRIDES
  run := RunForeign;
END;
```

The foreign code calls `self.recv(port)` and
`self.send(port, val)` which suspend back to the
scheduler.  Port values are `CastType.T` at the
foreign function boundary.

#### Scheme Implementation

The entry point is a Scheme procedure receiving a process
object with send/recv/probe methods:

```scheme
(define (host-model-loop proc)
  (let loop ()
    (let ((cmd (proc-recv proc "Cmd")))
      (proc-send proc "Resp" (process-command cmd))
      (loop))))
```

mscheme's continuation support handles suspend/resume.

#### Use Cases

- **Hardware-software co-simulation**: a CPU model in
  Scheme or M3 connected to CHP hardware via channels.
- **External world modeling**: sensor inputs, host
  interfaces, network traffic generators.
- **Testbenches**: complex stimulus generation in a
  general-purpose language rather than CHP.
- **Firmware modeling**: software running on a modeled
  processor, communicating with CHP hardware through
  memory-mapped channels.

#### Restrictions

- External processes participate in the normal channel
  protocol.  They block on send/receive like CHP
  processes.
- The language tag determines the runtime binding
  (same as external procedures: m3, scheme, c, python).
- The ABI is the Cast* M3 type hierarchy (same as
  external procedures).
