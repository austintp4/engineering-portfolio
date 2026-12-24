.text 
.globl wht_iter 
.globl wht_rec 

wht_iter:

addi t0, x0, 1 

iter_Loop: 
bge t0, a1, done

addi t1, x0, 0 
slli t2, t0, 1

iter_Loop2: 
bge t1, a1, pass 

add t3, x0, t1 
add t4, t1, t0

iter_Loop3: 
bge t3, t4, next

slli t5, t3, 2 
add t5, a0,t5 
lw a2, 0(t5) 

add t6, t3, t0 
slli t6, t6, 2 
add t6, a0, t6 
lw a3, 0(t6) 

add a4,a2, a3 
sub a5,a2,a3 

sw a4,0(t5) 
sw a5,0(t6) 
addi t3, t3, 1 
j iter_Loop3

next: 
add t1, t1, t2 
j iter_Loop2

pass: 
slli t0,t0,1 
j iter_Loop


done: 

ret 

wht_rec: 
addi t0, x0, 1 
beq t0, a1, rec_done 

addi sp,sp,-16 
sw ra, 12(sp) 
sw s0,8(sp) 
sw s1, 4(sp) 
sw s2, 0(sp) 

add s0, x0 ,a0 
srli s1, a1, 1 
add a1, x0, s1 
jal ra, wht_rec

slli t0, s1, 2 
add a0,s0,t0 
add a1, x0, s1 
jal ra, wht_rec
li s2, 0 

rec_Loop: 
bge s2, s1, save 
slli t0, s2, 2 
add t0, s0, t0 
lw t1, 0(t0) 

add t2, s2, s1 
slli t2, t2, 2 
add t2, s0, t2 
lw t3, 0(t2) 

add t4,t1,t3 
sub t5,t1, t3 
 
 sw t4, 0(t0) 
 sw t5, 0 (t2) 
 
 addi s2, s2,1 
 j rec_Loop 
 
 save: 
 lw s2,0(sp) 
 lw s1,4(sp)
 lw s0,8(sp) 
 lw ra, 12(sp) 
 addi sp,sp, 16 

rec_done: 
ret 
