/* hello.c — minimal MiniMIPS test program */
extern void print_int(int n);
extern void print_char(int c);
extern void print_string(const char *s);

int main(void) {
    print_int(42);
    print_char('\n');
    return 0;
}
