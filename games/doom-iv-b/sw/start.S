# Anfang von DOOM.BIN (geladen nach 0x40000000), Aufruf mit a0 = WAD-Groesse
        .option norelax
        .option arch, +zicsr
        .section .head, "ax"
        .globl _start
_start: j     1f
        .align 2
        .word 0x31535553
1:      la    gp, __global_pointer$
        la    sp, _stack
        la    tp, _tls                          # errno von picolibc
        la    t0, trap
        csrw  mtvec, t0
        la    t1, _bss
        la    t2, _ebss
2:      bgeu  t1, t2, 3f
        sw    zero, 0(t1)
        addi  t1, t1, 4
        j     2b
3:      call  main
4:      j     4b
# Ausnahmen: schiefe Zugriffe (Ursache 4 und 6) macht trap_c nach.
        .align 2
trap:   addi  sp, sp, -144
        .irp r,1,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
        sw    x\r, 4*\r(sp)
        .endr
        addi  t0, sp, 144
        sw    t0, 8(sp)
        mv    a0, sp
        csrr  a1, mcause
        csrr  a2, mepc
        csrr  a3, mtval
        call  trap_c
        csrw  mepc, a0
        .irp r,1,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
        lw    x\r, 4*\r(sp)
        .endr
        addi  sp, sp, 144
        mret
