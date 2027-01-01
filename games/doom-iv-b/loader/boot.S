# Startet im ROM, kopiert das Ladeprogramm ans Ende des SDRAMs.
        .option norelax
        .option arch, +zicsr
        .option arch, +zifencei
        .section .boot, "ax"
        .globl _start
_start: la    t0, trap
        csrw  mtvec, t0
        csrw  mie, zero
        la    t0, _lprog
        la    t1, _prog
        la    t2, _eprog
1:      lw    t3, 0(t0)
        sw    t3, 0(t1)
        addi  t0, t0, 4
        addi  t1, t1, 4
        bltu  t1, t2, 1b
        la    t1, _bss
        la    t2, _ebss
2:      bgeu  t1, t2, 3f
        sw    zero, 0(t1)
        addi  t1, t1, 4
        j     2b
3:      fence.i
        la    gp, __global_pointer$
        la    sp, _stack
        la    t0, main
        jalr  ra, t0
4:      j     4b
        .align 2
trap:   li    t0, 0x80000000 + 4*(28*40+1)      # rotes T, mcause, mepc
        li    t1, 0xC0 + 'T' - 32
        sw    t1, 0(t0)
        li    t0, 0x80010000
        csrr  t1, mepc
        li    t1, 4
        sw    t1, 12(t0)
        li    t1, 0x80000001
        sw    t1, 16(t0)
5:      j     5b
