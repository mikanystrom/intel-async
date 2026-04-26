/* stdlib.h — MiniMIPS minimal standard library
 *
 * Supports: exit.
 * No malloc, no free, no atoi, no rand.
 */
#ifndef _MINIMIPS_STDLIB_H
#define _MINIMIPS_STDLIB_H

void exit(int status) __attribute__((noreturn));

#endif /* _MINIMIPS_STDLIB_H */
