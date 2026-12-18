# RISC-V Walsh–Hadamard transform

Completed coursework · Summary only · RISC-V assembly · RARS

I implemented iterative and recursive transforms. Both passed the supplied power-of-two tests from 1 through 4096. In one cache experiment the recursive version had 248 misses versus 640 for the iterative version, a 61% reduction.

## Reproduction checklist

Repeat both runs with identical inputs and cache settings. Record line size, capacity and associativity alongside the miss counts.

## Suggested file layout

- `src/*.asm`
- `results/`

[Back to portfolio](../README.md)
