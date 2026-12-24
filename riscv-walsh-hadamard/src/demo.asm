# Assemble this file in RARS (RV32). It includes both routines.
# After exit, inspect samples as signed words. Expect 10, -2, -4, 0.
.data
samples: .word 1, 2, 3, 4

.text
.globl main
main:
    la   a0, samples
    li   a1, 4
    jal  ra, wht_iter     # Change to wht_rec and reassemble for the second run
    li   a7, 10
    ecall

.include "wht.asm"
