# LRM Delta: Implicit Struct Packing on Channels

## Current LRM text

The send statement (csp.tex line 1425-1426):

> `OPort ! e` where `OPort` is an output port of width `W` and
> `e` is an expression assignable to a variable of type `int(W)`.

The receive statement (csp.tex line 1442-1444):

> `IPort ? v` where `IPort` is an input port of width `W` and
> `v` is a writable designator assignable from an expression of
> type `int(W)`.

## What cspc actually implements

cspc accepts struct-typed expressions in send and struct-typed
designators in receive, inserting pack/unpack automatically
(csp/src/comms.scm, `convert-send-struct` and
`convert-recv-struct`).

**Send:** `OPort ! s` where `s` is a struct is compiled as:

    var temp : int;
    temp := pack(s);
    OPort ! temp

**Receive:** `IPort ? s` where `s` is a struct is compiled as:

    var temp : int;
    IPort ? temp;
    unpack(s, temp)

## Width mismatch behavior

The channel width `W` and the struct's packed bit width need
not match.  The intermediate value is an integer, and integer
assignment rules apply:

- **Struct wider than channel:** the packed integer is truncated
  to `W` bits on send (high bits discarded).  On receive, the
  narrower integer unpacks with upper fields as zero.

- **Channel wider than struct:** the packed integer has fewer
  bits than `W`.  The extra high bits are zero.  On receive,
  the wider integer's low bits are unpacked into the struct;
  extra high bits are ignored.

No error is raised in either case.  This follows from the
integer assignment rule (csp.tex line 1042-1046): "interpreting
the RHS as a two's-complement number and performing a bitwise
assignment into the locations representing the LHS...discarding
any bits that do not fit in the target locations."

## Required LRM change

The assignability rules for send and receive should be extended:

- A struct value is assignable to `int(W)` via implicit
  `pack`.  The packed integer is the value transacted on the
  channel.

- An `int(W)` value is assignable to a struct variable via
  implicit `unpack`.  The received integer is unpacked into
  the struct fields.

This is intentional behavior, correctly implemented in cspc,
but not documented in the LRM.
