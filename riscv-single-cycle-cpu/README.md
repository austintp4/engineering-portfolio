# Single-cycle RISC-V CPU

Planned build · Verilog · RV32I subset

Build a 32-bit datapath with a program counter, register file, ALU and control decoder. Start with ADDI and ADD before adding memory and branches.

## First bench test

Run ADDI x1,x0,7 then ADD x2,x1,x1. Check that x2 holds 14 and writes to x0 have no effect.

## Suggested file layout

- `rtl/`
- `testbench/`
- `programs/`

[Back to portfolio](../README.md)
