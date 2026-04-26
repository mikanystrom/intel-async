/* stdio.h — MiniMIPS minimal standard I/O
 *
 * Supports: putchar, puts, printf (%d %s %c %x %%).
 * No FILE*, no fopen, no scanf, no buffering.
 */
#ifndef _MINIMIPS_STDIO_H
#define _MINIMIPS_STDIO_H

int putchar(int c);
int puts(const char *s);
int printf(const char *fmt, ...);

#endif /* _MINIMIPS_STDIO_H */
