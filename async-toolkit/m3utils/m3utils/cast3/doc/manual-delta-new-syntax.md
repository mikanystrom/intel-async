# Manual Delta: `new` as a function

Date: April 22, 2026.

## Current manual text

```
var mid := new(channel);
var s0 := new Stage(8).T(L, mid);
```

`new` appears as a keyword followed by a type expression, no
parentheses around the argument.

## Proposed change

`new` is a function that takes a type expression as its argument:

```
var mid := new(channel);
var s0 := new(Stage(8).T(L, mid));
```

Note the parentheses around the entire type expression in the
second line: `new(Stage(8).T(L, mid))`, not `new Stage(8).T(L, mid)`.

## Rationale

Treating `new` as a function with a single argument (the type
expression) is cleaner:
- Unambiguous parse: `new(X)` is always a function call
- No special grammar rule for `new` — it's just a call
- Consistent with other type-level operations like `bitsize(T)`,
  `first(T)`, `val(n, T)`
- Channel declarations: `new(channel)` already uses this form

## Impact

- Parser: `new` is already a keyword. In expression position,
  `new(...)` parses as a call. No grammar change needed if the
  parser already handles `new(channel)`.
- Existing code: `var fetch : new Fetch.T(...)` →
  `var fetch := new(Fetch.T(...))`
  Both `:` → `:=` and adding outer parens.
- Manual: update §9.3 (Subcells) examples.
