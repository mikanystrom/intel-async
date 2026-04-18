# Manual Delta: Strings

Date: April 17, 2026.

CHP-3 inherits strings from FCSP exactly.  The manual currently
has 4 lines on string literals and nothing else.  The following
changes bring the manual in line with the FCSP reference manual.

---

## 1. Add `string` to the Types Chapter

**CURRENT** (Chapter 4): No `string` type section.

**PROPOSED**: Add a new section after "Boolean" (§4.1.5) or at
the end of the storage types list:

### String Type

The type `string` contains all sequences of characters, where
a character is one of 256 values (ISO-Latin-1 / 8-bit).

The shortest string is the empty string `""`.  There is no
"null string."

`string` is not a fixed-width type.  It cannot appear in
channel port declarations or synthesizable process types.
It is available in simulation, test environments, and
elaboration-time procedures.

Default initializer: the empty string `""`.

*(Source: FCSP manual §1, "String")*

---

## 2. Expand String Literals

**CURRENT** (line 419-423): Four lines listing escape sequences.

**PROPOSED**: Expand to match FCSP exactly:

A string literal is a pair of double quotes enclosing a
sequence of printable characters (excluding unescaped double
quote) and escape sequences.  The type of a string literal
is `string`.

Escape sequences: `\n` (newline), `\r` (carriage return),
`\t` (tab), `\b` (backspace), `\f` (form feed), `\"` (double
quote), `\'` (single quote), `\\` (backslash), `\xHH`
(hex byte 0x00--0xFF), `\OOO` (octal byte 0--255).

Remove `\0` from the current list (use `\x00` instead — FCSP
does not list `\0` as a separate escape).

*(Source: FCSP manual §2, "String literals")*

---

## 3. String Concatenation with `+`

**CURRENT** (line 432): `+` listed only as arithmetic.

**PROPOSED**: Add to the operators section or to a new
"String Operations" section:

`+` is overloaded for strings (following FCSP):

```
+  (string  -a, -b)         : string    (* concatenation *)
+  (Integer -a, string  -b) : string    (* int→decimal + concat *)
+  (string  -a, Integer -b) : string    (* concat + int→decimal *)
```

Examples:
```
"hello" + " world"           (* "hello world" *)
"count = " + 42              (* "count = 42" *)
```

*(Source: FCSP manual §2, "Arithmetic and string operators")*

---

## 4. Integer-to-String Assignment

**CURRENT**: Not mentioned.

**PROPOSED**: Add to the assignments or string section:

An integer value is assignable to a string variable.  The
assigned value is the decimal string representation of the
integer.

```
var s : string;
begin
  s := 42;               (* s = "42" *)
  s := "The answer is " + (4 * 10 + 2)   (* s = "The answer is 42" *)
end
```

*(Source: FCSP manual §1, "Integer to string assignment")*

---

## 5. `string()` Built-In

**CURRENT**: Not mentioned.

**PROPOSED**: Add to the built-in functions:

```
string(Integer -x, -y) : string
```

Converts integer `x` to a string representation in base `y`,
where `y` is in the range 2..36.  Digits are drawn from
`0..9,a..z`.

```
string(255, 16)          (* "ff" *)
string(42, 10)           (* "42" *)
string(7, 2)             (* "111" *)
```

*(Source: FCSP manual §2, "String from integer")*

---

## 6. Expand `print`

**CURRENT** (line 1642-1648): Two lines, no type details.

**PROPOSED**: Match FCSP:

```
print(string  -x)      (* prints the string *)
print(Integer -x)      (* prints hex: 0x... or -0x... *)
print(bool    -x)      (* prints "true" or "false" *)
```

`print` is a statement (not an expression).  No effect on
behavior; ignored by synthesizer.

For strings: prints the string using normal character
representation.

For integers: prints the absolute value in hexadecimal
(`0..9,a..f`), preceded by `0x` if non-negative, `-0x` if
negative.

For booleans: prints `true` or `false`.

*(Source: FCSP manual §2, "Printing")*

---

## 7. Expand `assert`

**CURRENT** (line 1636-1640): One-argument form only.

**PROPOSED**: Match FCSP — two forms:

```
assert(bool -x)
assert(bool -x, string -y)
```

When `x` is `true`: equivalent to `skip`.  When `x` is `false`:
checked runtime error.  The optional string `y` may be used
for error messages.  The implementation is permitted (but not
required) to skip evaluation of `y` when `x` is `true`.

```
assert(idx < N);
assert(idx < N, "index " + idx + " out of bounds");
```

*(Source: FCSP manual §2, "Assertions")*

---

## 8. Comparison Operators on Strings

**CURRENT**: Not mentioned.

**PROPOSED**: Check FCSP — does `=` and `#` work on strings?
If yes, document.  (Likely yes: equality comparison is
natural.)

---

## Where to Place in the Manual

1. **§4.1 (Storage Types)**: Add new subsection "String" after
   "Boolean" or at the end of §4.1.  Note that `string` is not
   fixed-width and not synthesizable.

2. **§3.3 (String Literals)**: Expand existing section with
   full escape sequence list per FCSP.

3. **§4.7 (after Array Types) or new §4.x**: "String Operations"
   covering `+` overloading, `string()` built-in,
   integer-to-string assignment.

4. **§9.x (Assert)**: Expand to two-argument form.

5. **§9.x (Print)**: Expand with per-type semantics.

---

## Summary of Additions

- `string` type (variable-length, not synthesizable)
- Full escape sequence list (add `\r`, `\b`, `\f`, `\'`,
  octal; remove `\0`)
- `+` overloaded for string concatenation and int+string
- Integer-to-string assignment
- `string(x, base)` built-in
- `assert(bool, string)` two-argument form
- `print` per-type semantics (string, integer hex, bool)
