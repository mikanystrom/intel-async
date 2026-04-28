# Contract 1: S-Expression Schema

## Purpose

This document defines the S-expression format that the parser
(Agent A) produces and the elaborator (Agent B), test suite
(Agent C), and extraction tool (Agent D) consume.  Every CAST-3
and CHP-3 construct has a defined S-expression representation.
The format is the interface contract between all four agents.

## Conventions

- Every node is a list whose first element is a symbol naming the
  node kind.
- Source locations are attached as `(@loc "file" line col)` nodes
  where relevant (at least on every top-level declaration and
  every CHP statement).
- Identifiers are strings: `"Adder"`, `"x"`, `"HalfFP"`.
- Qualified names: `(qualified "Intf" "name")`.
- Literal integers: `(int-lit value)`.
- Literal hex integers: `(hex-lit value)`.
- Literal booleans: `(bool-lit true)` or `(bool-lit false)`.
- Literal strings: `(string-lit "text")`.

## Top Level

A file produces:

```scheme
(cast3-file
  decl ...
  decl ...)
```

where each `decl` is one of the forms below.

## Interfaces

```scheme
(interface "Name"
  import ...
  decl ...)
```

## Modules

```scheme
(module "Name" (exports "Intf1" "Intf2" ...)
  import ...
  body ...)
```

If `exports` is omitted, it defaults to `(exports "Name")`.

## Generic Interfaces

```scheme
(generic-interface "Name" (params param ...)
  import ...
  decl ...)
```

## Generic Modules

```scheme
(generic-module "Name" (params param ...) (exports "Intf" ...)
  import ...
  body ...)
```

## Generic Instantiation

```scheme
(interface-inst "Name" "Generic" (actuals actual ...))
(module-inst    "Name" "Generic" (actuals actual ...))
```

Equivalent to `interface Name = Generic(actual, ...) end Name.` and
`module Name = Generic(actual, ...) end Name.` respectively.

## Extends

```scheme
(module-extends "Name" "ParentModule"
  replace ...)
```

## Imports

```scheme
(import "Intf")
(import-as "Intf" "LocalName")
(from-import "Intf" "Name")
(from-import-as "Intf" "OrigName" "LocalName")
```

## Generic Parameters

```scheme
(param-interface "Name")
(param-nat "Name")
(param-int "Name")
(param-bool "Name")
(param-function "Name" (formals formal ...) return-type)
```

## Declarations (in interfaces)

### Type declarations

```scheme
(type-def "Name" type-expr)
(type-opaque "Name" type-expr)       ;; type Name <: T
;; (type-branded "Name" type-expr)   ;; REMOVED — branded keyword dropped
```

### Process type

```scheme
(process-type
  (port "Name" - type-expr)     ;; port keyword: input port
  (port "Name" + type-expr)     ;; port keyword: output port
  ...)
```

Direction is the symbol `-`, `+`, or `+-`.

Port arrays declare multiple ports indexed by a range:

```scheme
(port-array "Name" (range lo-expr hi-expr) direction type-expr)
```

Each `Name[i]` is a separate port with its own channel.  In CHP,
`Name[i]!expr` and `Name[i]?lvalue` access the i-th port.  This
is distinct from a port carrying an array type (which is one channel).

Process types may include a methods clause (M3-style objects):

```scheme
(process-type
  (port "In" - (bits-type 8))
  (port "Out" + (bits-type 8))
  (methods
    (proc-method "bytewidth" (formals) (nat-unbounded))
    (task-method "drain" (formals) (bool-type))))
```

Method kinds:
- `proc-method`: non-blocking, cannot send/recv/probe
- `task-method`: blocking, can access ports (send/recv/probe)
- `method-override`: overrides inherited method (kind from parent)

### Constant

```scheme
(const-def "Name" expr)
```

### Function

```scheme
(func-def "Name" (formals formal ...) return-type body-expr)
(func-external "Name" (formals formal ...) return-type)

;; Void procedures omit the return-type annotation in source.  The
;; parser emits (void-type) in the return-type slot so downstream
;; consumers always see a 4-element node.
(func-def "Name" (formals formal ...) (void-type) body-expr)
(func-external "Name" (formals formal ...) (void-type))
```

### Function formal

```scheme
(formal "Name" - type-expr)    ;; input parameter
(formal "Name" + type-expr)    ;; output parameter
(formal "Name" +- type-expr)   ;; inout parameter
```

### Abstraction declaration (multi-level representation)

```scheme
;; Full form (in modules — with alpha/gamma bodies):
(abstraction "ConcreteType" "AbstractType"
  (alpha "name" (formals formal ...) return-type body-expr)
  (gamma "name" (formals formal ...) return-type body-expr))

;; Forward form (in interfaces — signatures only):
(abstraction-forward "ConcreteType" "AbstractType"
  (alpha "name" (formals formal ...) return-type)
  (gamma "name" (formals formal ...) return-type))
```

The alpha procedure maps concrete to abstract; gamma maps abstract to
concrete.  Together they form a Galois connection (proof obligations
deferred to the Lean extraction phase).

After elaboration, the flat-design output includes:

```scheme
(representation "ConcreteType" "AbstractType" "alpha-name" "gamma-name")
```

### Record type

```scheme
(record-type
  (field "Name" type-expr)
  (field "Name" type-expr)
  ...)
(record-type)                  ;; empty record (zero cardinality)
```

### Enumeration

```scheme
(enum-type "val1" "val2" "val3" ...)
```

### Represents

```scheme
(represents-type type-expr (encoding-named "onehot"))
(represents-type type-expr (encoding-named "ord"))
(represents-type type-expr (encoding-named "gray"))
(represents-type type-expr (encoding-explicit
  ("val1" int-value) ("val2" int-value) ...))
```

### Set type

```scheme
(option-type inner-type-expr)    ;; option T (ghost-only)
(map-type key-type-expr val-type-expr)  ;; map from K to V (ghost-only)
(seq-type elem-type-expr)     ;; seq of T (ghost-only)
(set-type base-type-expr)
```

### Array type

```scheme
(array-type lo-expr hi-expr elem-type-expr)
```

### Channel type (for subcells declarations)

```scheme
(channel-type data-type-expr)
```

### Assume / guarantee / invariant

```scheme
(assume "Name" "description string")
(guarantee "Name" "description string")
(invariant "Name" "description string")
```

### Ghost variable

```scheme
(ghost-var "Name" type-expr)
```

### Reveal

```scheme
(reveal "Name" type-expr)           ;; full: reveal T = ...
(reveal-partial "Name" type-expr)   ;; partial: reveal T <: ...
```

## Type Expressions

```scheme
(nat-type lo-expr hi-expr)    ;; nat[lo..hi]
(nat-sugar-type width-expr)   ;; nat[W]  = nat[0..2^W-1]
(int-type lo-expr hi-expr)    ;; int[lo..hi]
(int-sugar-type width-expr)   ;; int[W]
(bits-type width-expr)        ;; bits[W]
(sbits-type width-expr)       ;; sbits[W]
(bool-type)
(int-unbounded)               ;; int (elaboration-time)
(nat-unbounded)               ;; nat (elaboration-time)
(named-type "Name")           ;; reference to declared type
(qualified-type "Intf" "Name")
(process-type port ...)       ;; see above
(record-type field ...)       ;; see above
(enum-type "val" ...)         ;; see above
(set-type base)               ;; see above
(array-type lo hi elem)       ;; see above
(open-array-type elem)        ;; array of T (no bounds)
(channel-type data)           ;; see above
(represents-type abs enc)     ;; see above
;; (branded-type inner)       ;; REMOVED
```

## Module Body

### Reveal with process

```scheme
(reveal "T" (process
  block ...))
```

where each `block` is one of:

```scheme
(chp stmt ...)
(subcells subcell-stmt ...)
(prs "raw prs text")          ;; PRS body is opaque string
(env named-env ...)
```

### Named environment

```scheme
(named-env "Name" block ...)
```

## Subcells Statements

```scheme
(chan-decl "Name" type-expr)
(chan-decl "Name" type-expr (slack expr))   ;; FCSP slack, Σ >= 0; default 1
(chan-array-decl "Name" "Index" type-expr)  ;; `var c[i] : channel(...)` in elab loops
(instance "Name" process-type-expr (actuals actual ...) (bindings port-expr ...))
(elab-loop "i" range-expr subcell-stmt ...)
(elab-if guard-expr subcell-stmt ...)
(alias "LHS" "RHS")
```

### Replace (inside extends)

```scheme
(replace "InstanceName" new-process-type-expr)
```

## CHP Statements

```scheme
(var-decl "Name" type-expr)
(var-decl-init "Name" type-expr expr)
(ghost-var-decl "Name" type-expr)
(ghost-var-decl-init "Name" type-expr expr)
(assign lvalue-expr expr)
(ghost-assign lvalue-expr expr)
(send chan-expr expr)
(recv chan-expr lvalue-expr)
(skip)
(assert expr)
(print expr)
(seq stmt stmt ...)
(par stmt stmt ...)
(sel (guard expr stmt ...) (guard expr stmt ...) ...)
(det-sel (guard expr stmt ...) (guard expr stmt ...) ...)
(loop stmt ...)
(elab-loop "i" range-expr stmt ...)

;; Replicated guard elements (inside sel/det-sel guard lists)
(repl-det-guard "i" range-expr (guard expr stmt ...))
(repl-nondet-guard "i" range-expr (guard expr stmt ...))
(elab-par-loop "i" range-expr stmt ...)

;; Scheduling pragma
(pragma "name" (arg-expr ...))

;; M3-style nested block (decls before begin...end)
(block (decls decl ...) (body stmt ...))

;; Method call on process instance
(method-call obj-expr "method-name" arg-expr ...)

;; Nested procedure/task declarations (inside chp or block decls)
(chp-proc-def "name" (formals formal ...) ret-type body-stmt)
(chp-task-def "name" (formals formal ...) ret-type body-stmt)

;; Method reveal (inside process body)
(reveal-proc-method "name" body-stmt)
(reveal-task-method "name" body-stmt)
```

## CHP Expressions

```scheme
(ident "x")
(qualified "Intf" "name")
(int-lit value)
(hex-lit value)
(bool-lit true)
(bool-lit false)
(string-lit "text")

;; Binary operators
(add e1 e2)
(sub e1 e2)
(mul e1 e2)
(div e1 e2)
(mod e1 e2)
(exp e1 e2)           ;; **
(eq e1 e2)
(ne e1 e2)
(lt e1 e2)
(gt e1 e2)
(le e1 e2)
(ge e1 e2)
(and e1 e2)
(or e1 e2)
(xor e1 e2)
(lshift e1 e2)        ;; <<
(rshift e1 e2)        ;; >>

;; Unary operators
(neg expr)
(not expr)
(pos expr)

;; Access
(field-access expr "fieldname")     ;; x::field
(array-access expr index-expr)      ;; x[i]
(array-slice expr lo-expr hi-expr)  ;; x[lo..hi]  (range slice)
(bit-range expr hi-expr lo-expr)    ;; x{hi:lo}

;; Probe
(probe chan-expr)                    ;; #Chan

;; Record/bits conversion
(pack expr)                          ;; record → packed bits
(unpack expr)                        ;; packed bits → record

;; Function call
(call "funcname" expr ...)
(call-qualified "Intf" "funcname" expr ...)

;; Type operations
(bitsize type-expr)
(bytesize type-expr)
(first type-expr)
(last type-expr)
(succ expr)
(pred expr)
(ord expr)
(val expr type-expr)
(rep expr type-expr)
(abstract expr)
(number expr)                       ;; number(expr) — count of elements
(decode expr type-expr)

;; Anonymous array
(anon-array expr ...)

;; Reduction loops
(reduce-add "i" range-expr expr)
(reduce-mul "i" range-expr expr)
(reduce-and "i" range-expr expr)
(reduce-or  "i" range-expr expr)
(reduce-xor "i" range-expr expr)
```

## Range

```scheme
(range lo-expr hi-expr)
```

## Lvalue

An lvalue is an expression of kind `ident`, `qualified`,
`field-access`, `array-access`, `array-slice`, or `bit-range`.

## Notes

- The parser emits this format directly from semantic actions.
- The elaborator consumes this format and produces a flat process
  graph in a subset of this format (no unresolved generics, no
  `elab-loop`, no `elab-if`, all types concrete).
- Agent C writes expected S-expressions in this format by hand.
- Agent D's extraction tool reads the elaborated subset and emits
  Lean constructors.
