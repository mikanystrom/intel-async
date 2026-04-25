/* syscalls.c — C wrappers for MiniMIPS simulator syscalls */

void print_int(int n) {
    register int a0 asm("a0") = n;
    register int v0 asm("v0") = 1;
    asm volatile("syscall" : : "r"(v0), "r"(a0));
}

void print_char(int c) {
    register int a0 asm("a0") = c;
    register int v0 asm("v0") = 11;
    asm volatile("syscall" : : "r"(v0), "r"(a0));
}

void print_string(const char *s) {
    while (*s) {
        print_char(*s);
        s++;
    }
}

void halt(void) {
    register int v0 asm("v0") = 10;
    asm volatile("syscall" : : "r"(v0));
    __builtin_unreachable();
}
