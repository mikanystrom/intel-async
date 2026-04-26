# Minimal ANSI C Environment for MipsSeq

April 26, 2026

## Goal

Make C programs for MipsSeq look like standard ANSI C. A user
writes `#include <stdio.h>`, calls `printf`, and returns from
`main` with an exit status. No bare-metal syscall wrappers.

## Current State

The runtime (`cast3/designs/minimips/runtime/`) has `crt0.s`,
`syscalls.c`, and `link.ld`. Users declare `print_int`/`halt`
by hand and know the syscall ABI. We want to hide all of that.

## Design

### Headers

Two headers in `runtime/include/`:

**`stdio.h`**

```c
#ifndef _MIPS_STDIO_H
#define _MIPS_STDIO_H

int putchar(int c);
int puts(const char *s);
int printf(const char *fmt, ...);

#endif
```

**`stdlib.h`**

```c
#ifndef _MIPS_STDLIB_H
#define _MIPS_STDLIB_H

void exit(int status) __attribute__((noreturn));

#endif
```

### Implementation: `runtime/libc.c`

- `putchar(c)` -- syscall 11 (`SC_PRINT_CHAR`). Returns `c`.
- `puts(s)` -- loop calling `putchar`, then `putchar('\n')`.
- `exit(status)` -- `$a0 = status`, `$v0 = 10`, `syscall`.
- `printf(fmt, ...)` -- tiny variadic implementation.
  Supports `%d`, `%s`, `%c`, `%x`, `%%`. No heap, no floats,
  no width/precision specifiers. About 60 lines of C.

### Exit Status

crt0 already does the right thing:

```asm
jal main
nop
move $a0, $v0    # main's return value -> $a0
li $v0, 10       # halt syscall
syscall
```

So `$a0` carries main's return value at halt time.
MipsSeq needs a one-line change: on `SC_HALT`, read `reg[4]`
(`$a0`) and print it: `print("EXIT ", reg[4])` or similar.

### Build

Makefile adds `-Iinclude` to CFLAGS and links `libc.c`:

```
make program.hex PROG=mytest.c
```

### User Experience

```c
#include <stdio.h>
#include <stdlib.h>

int main(void) {
    for (int i = 1; i <= 10; i++)
        printf("%d\n", i);
    return 0;
}
```

Compile, copy hex files, run sim. Standard C.

## Not Included (Yet)

- `scanf` / any input (no input channel on MipsSeq)
- `malloc` / heap (no `sbrk` syscall)
- `<string.h>` (`memcpy`, `strlen` -- easy to add)
- File I/O (no filesystem)
- Floating point `printf`

## Effort

About 100 lines of C (`libc.c` + headers), a one-line
MipsSeq change for exit status, and a Makefile update.
