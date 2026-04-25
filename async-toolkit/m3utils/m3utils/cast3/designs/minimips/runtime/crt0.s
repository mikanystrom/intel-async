## crt0.s — MIPS startup code for MiniMIPS simulator
## Sets up stack pointer and calls main, then exits via SYSCALL 10.

    .set noreorder
    .text
    .globl _start
    .ent _start

_start:
    li      $sp, 0xFFFC         # stack at top of 64KB data memory
    jal     main
    nop                         # delay slot
    move    $a0, $v0            # main's return value
    li      $v0, 10             # syscall: exit
    syscall
    ## Spin after exit: the pipeline takes several cycles to propagate
    ## the halt from Execute → Writeback → Fetch. Without this loop,
    ## Fetch continues into the next function in memory and may execute
    ## spurious syscalls. The J loop keeps PC in safe territory.
1:  j       1b
    nop                         # delay slot

    .end _start
