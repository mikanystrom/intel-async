/* libc.c — MiniMIPS minimal C library
 *
 * Implements putchar, puts, printf, exit using simulator syscalls.
 * Syscall interface:
 *   $v0=1,  $a0=n   → print integer n as decimal
 *   $v0=10          → halt simulation (exit status in $a0)
 *   $v0=11, $a0=c   → print character c
 *
 * printf supports: %d %s %c %x %%
 * No heap, no floats, no width/precision.
 */

#include <stdarg.h>

/* ------------------------------------------------------------------ */
/* Low-level syscall wrappers                                         */
/* ------------------------------------------------------------------ */

static void sc_print_char(int c) {
    register int a0 asm("a0") = c;
    register int v0 asm("v0") = 11;
    asm volatile("syscall" : : "r"(v0), "r"(a0));
}

static void sc_print_int(int n) {
    register int a0 asm("a0") = n;
    register int v0 asm("v0") = 1;
    asm volatile("syscall" : : "r"(v0), "r"(a0));
}

static void sc_halt(int status) {
    register int a0 asm("a0") = status;
    register int v0 asm("v0") = 10;
    asm volatile("syscall" : : "r"(v0), "r"(a0));
}

/* ------------------------------------------------------------------ */
/* Public API                                                         */
/* ------------------------------------------------------------------ */

int putchar(int c) {
    sc_print_char(c);
    return c;
}

int puts(const char *s) {
    while (*s)
        sc_print_char(*s++);
    sc_print_char('\n');
    return 0;
}

void exit(int status) {
    sc_halt(status);
    __builtin_unreachable();
}

/* ------------------------------------------------------------------ */
/* printf — tiny variadic implementation                              */
/* ------------------------------------------------------------------ */

static void print_unsigned(unsigned int n) {
    if (n >= 10)
        print_unsigned(n / 10);
    sc_print_char('0' + (n % 10));
}

static void print_int_decimal(int n) {
    if (n < 0) {
        sc_print_char('-');
        /* Handle INT_MIN: -(unsigned)n avoids overflow */
        print_unsigned(-(unsigned int)n);
    } else {
        print_unsigned((unsigned int)n);
    }
}

static void print_hex(unsigned int n) {
    static const char digits[] = "0123456789abcdef";
    if (n >= 16)
        print_hex(n / 16);
    sc_print_char(digits[n & 0xF]);
}

int printf(const char *fmt, ...) {
    va_list ap;
    int count = 0;
    va_start(ap, fmt);

    while (*fmt) {
        if (*fmt != '%') {
            sc_print_char(*fmt++);
            count++;
            continue;
        }
        fmt++; /* skip '%' */
        switch (*fmt) {
        case 'd': {
            int n = va_arg(ap, int);
            print_int_decimal(n);
            count++;
            break;
        }
        case 'x': {
            unsigned int n = va_arg(ap, unsigned int);
            print_hex(n);
            count++;
            break;
        }
        case 's': {
            const char *s = va_arg(ap, const char *);
            while (*s) {
                sc_print_char(*s++);
                count++;
            }
            break;
        }
        case 'c': {
            int c = va_arg(ap, int);
            sc_print_char(c);
            count++;
            break;
        }
        case '%':
            sc_print_char('%');
            count++;
            break;
        case '\0':
            goto done;
        default:
            /* Unknown format: print literally */
            sc_print_char('%');
            sc_print_char(*fmt);
            count += 2;
            break;
        }
        fmt++;
    }
done:
    va_end(ap);
    return count;
}

/* ------------------------------------------------------------------ */
/* Backward compatibility: old syscalls.c API                         */
/* ------------------------------------------------------------------ */

void print_int(int n)         { sc_print_int(n); }
void print_char(int c)        { sc_print_char(c); }
void print_string(const char *s) { while (*s) sc_print_char(*s++); }
void halt(void)               { sc_halt(0); }
