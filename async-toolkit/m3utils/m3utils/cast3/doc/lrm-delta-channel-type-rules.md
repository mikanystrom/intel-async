# LRM Delta: Channel Port Type Rules

## Current LRM text (line 1321-1324)

> A channel is an untyped connection handle.  It connects exactly
> one sender (output port) to one receiver (input port).  The type
> belongs to the ports, not the channel; the elaborator checks
> that connected ports have compatible types.

## Proposed change

Replace "compatible" with "identical":

> A channel is an untyped connection handle.  It connects exactly
> one sender (output port) to one receiver (input port).  The type
> belongs to the ports, not the channel; the elaborator checks
> that connected ports have **identical** types.

Add after the existing channel section (after line 1342):

---

**Send and receive type rules.**
A send `P!e` requires that `e` be assignable to a variable of
the port type of `P`.  A receive `P?v` requires that the port
type of `P` be assignable to `v`.

Connected ports must have identical types.  If process A has
output port `+X : port T` and process B has input port
`-Y : port U`, and X and Y are connected by a channel, then
`T` and `U` must be the same type.  A type mismatch is a
static error detected at elaboration time.

The effect of `X!e` on the sender side and `Y?v` on the
receiver side is equivalent to the assignment `v := e` where
`v` has type `T` (= `U`).  The normal assignment rules
(Section 5.3) apply.

---

## Rationale

FCSP channels carry `int(W)` and the width `W` is the common
ground.  CHP-3 channels carry typed values.  "Compatible" is
ambiguous when the type system includes booleans, enums,
records, and unbounded integers.  "Identical" is precise and
enables the compiler to select a single channel implementation
from the port type alone.

See `doc/chp3-channel-types.tex` for the full design report.
