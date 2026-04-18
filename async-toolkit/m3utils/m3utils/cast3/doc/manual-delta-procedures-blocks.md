# Manual Delta: Procedures and Blocks

Date: April 17, 2026.

This document lists what the manual currently says about procedures
and blocks versus what it should say, based on the design discussions.

---

## 1. Procedure Purity and Evaluability

**CURRENT** (line 1145-1147): "A procedure is a pure computation.
It may not access ports (no send, receive, or probe).  It may
recurse.  It is evaluable at elaboration time."

**PROPOSED**: A procedure is a computation with no port access
(no send, receive, or probe).  It may recurse.

Whether a procedure is evaluable at elaboration time depends on
where it is declared:

- **Module-level procedures** are elaboration-time evaluable.
  They can appear in `const` expressions.  They can also be
  called at execution time from CHP process bodies.

- **Procedures declared inside CHP** are NOT elaboration-time
  evaluable.  They can reference variables in the enclosing CHP
  scope, which makes them depend on execution-time state.  They
  are runtime-only helpers.

Both kinds share the same syntax, nesting rules, and closure
semantics.  The no-port-access constraint applies to both.

---

## 2. Where Procedures Can Be Declared

**CURRENT** (line 1149-1177): The manual shows two places:
interface (signature) and module (body).  No mention of local
or nested procedures.

**PROPOSED**: A procedure may be declared in any of these contexts:

- In an interface (signature only, `;`).
- At module top level (body with `=`).
- Inside a process body (local to the process).
- Inside another procedure (nested).
- In the declaration section of any block.

In all cases the syntax is the same.  Interface declarations
use `;` after the signature.  All other declarations use `=`
before the body.

---

## 3. Block Structure

**CURRENT** (line 1172-1177): Describes `var...begin...end` as
if `var` is the only kind of declaration before `begin`.

**PROPOSED**: A block consists of a declaration section followed
by `begin...end`:

```
<declarations>
begin
  <statements>
end
```

The declaration section may contain any mix of:
- `var` declarations
- `procedure` declarations (with bodies)
- `type` declarations
- `const` declarations

These may appear in any order and are freely interleaved.
A procedure declared before a `var` can reference that variable,
and vice versa --- all declarations are visible throughout
their enclosing scope regardless of textual order (M3 rule).

No declarations may appear after `begin`.

---

## 4. Closure Semantics

**CURRENT**: Not discussed.

**PROPOSED**: Procedures close over their enclosing scope,
following Pascal and Modula-3.  A nested procedure can read
and write variables, parameters, and constants from any
enclosing scope.

```
procedure helper(-n : nat) : nat =
begin
  helper := n + offset        (* offset declared below --- fine *)
end helper;

var x : nat;
var offset : nat;

begin
  offset := 10;
  x := helper(41)             (* returns 51 *)
end
```

`helper` references `offset`, which is declared textually after
`helper`.  Both are in the same scope, so this is valid.

Nested procedures inside CHP process bodies can reference the
process's local variables:

```
type T = process (-L : port nat[8]; +R : port nat[8]) =
  procedure double(-x : nat) : nat =
  begin
    double := (x + bias) & MASK       (* bias from enclosing scope *)
  end double;

  var bias : nat;

  begin
    bias := 3;
    *[ var x : nat; L?x; R!(double(x)) ]
  end;
```

The implementation is the standard static link (display) from
Pascal/M3: each inner procedure receives a pointer to the
enclosing activation record.

---

## 5. Mutual Recursion

**CURRENT** (line 1211): Mentions "mutual recursion works without
forward declarations" but only for tasks.

**PROPOSED**: The same rule applies to procedures.  All
declarations in a scope are visible throughout that scope, so
two procedures declared in the same block can call each other
without forward declarations:

```
procedure is_even(-n : nat) : bool =
begin
  is_even := <? n = 0 -> true [] else -> is_odd(n - 1) >
end is_even;

procedure is_odd(-n : nat) : bool =
begin
  is_odd := <? n = 0 -> false [] else -> is_even(n - 1) >
end is_odd;

begin
  ...
end
```

---

## 6. Procedures in CHP Context

**CURRENT**: Not addressed explicitly.  The REFERENCE file uses
procedures (exec_rtype, exec_itype, etc.) called from CHP, but
the manual doesn't explain this pattern.

**PROPOSED**: Procedures declared at module level or in an
exported interface can be called from CHP process bodies.  This
is the primary factoring mechanism: decompose a complex process
into procedures for decode, execute, memory access, etc.

```
module MipsExecute(W : nat) exports MipsExecute(W);

  procedure exec_rtype(...) : alu_result =
  var ...
  begin
    ...
  end exec_rtype;

  (* ... more procedures ... *)

begin
end MipsExecute.
```

These procedures are called from CHP in the process body of
another module (e.g., MipsSeq).  They are ordinary procedure
calls --- the CHP compiler inlines or generates a call as
appropriate.

Procedures called from CHP must not access ports.  To factor
code that needs port access, use `task` instead.

---

## Summary of Changes

- Clarify that elaboration-time evaluability depends on
  declaration context, not an intrinsic property of procedures
- Document all valid declaration sites (including nested, local)
- Block = declaration section (any mix of var/procedure/type/const)
  + begin...end.  No ordering within declaration section.
- Document closure semantics (Pascal/M3 static link)
- Extend mutual recursion rule to procedures (not just tasks)
- Document procedures-called-from-CHP pattern
