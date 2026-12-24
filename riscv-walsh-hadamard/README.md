# RISC-V Walsh–Hadamard transform

I wrote two in-place implementations of the Walsh–Hadamard transform in RISC-V assembly. Both passed power-of-two tests from 1 through 4,096 elements. I used Python to compare how each implementation accesses memory.

**The recursive version made 8,184 extra stack accesses and still had 33% fewer cache misses.** It finishes work on small sections of the array while their data is still in the cache. The iterative version scans the whole array at each stage.

[Assembly](src/wht.asm) · [Instruction analysis](analysis/analyze_wht_traces.py) · [Cache simulator](analysis/cache_part3.py) · [Full report (PDF)](results/wht-report.pdf)

## Cache results

For a 1,024-element input, I compared 25 cache configurations with a fixed capacity of 64 words (256 bytes). The lowest modeled time for both routines came from a two-way cache with 16 words per line and two sets.

| Metric | Iterative | Recursive |
|---|---:|---:|
| Data loads and stores | 20,480 | 28,664 |
| Stack loads and stores | 0 | 8,184 |
| Cache misses | 640 | 428 |
| Miss rate | 3.13% | 1.49% |
| Modeled memory access time | 99,840 | 89,220 |

At two ways, the recursive routine reduced modeled memory access time by **10.6%**. Increasing associativity to four ways left both miss counts unchanged and increased the modeled clock period. These times cover memory accesses only.

## Run the transform

Both routines take the address of a 32-bit integer array in `a0` and a positive power-of-two element count in `a1`. They replace each pair `(x, y)` with `(x + y, x - y)` and write the result into the original array.

Save this example as `demo.asm` next to [wht.asm](src/wht.asm) and assemble the demo in RARS in RV32 mode. Run it once with each routine, resetting the input between runs. For either routine, the first four words at `data` should read `10, -2, -4, 0` in signed decimal.

```asm
.data
data: .word 1, 2, 3, 4

.text
.globl main
main:
    la   a0, data
    li   a1, 4
    jal  ra, wht_iter       # Change to wht_rec for the second run
    li   a7, 10
    ecall

.include "wht.asm"
```

## Analyze the traces

1. For the cache experiment, replace the four-word declaration with `data: .space 4096` and set `a1` to `1024`. The access pattern depends on the array length and addresses. The comparison uses an array at `0x10010000` and an initial stack pointer of `0x7fffeffc`.
2. Use the RARS Instruction/Memory Dump tool to record each transform separately. Start at routine entry and stop when it returns. Save the logs as `iter_log.txt` and `rec_log.txt` in this project directory. Use `I` and `i` records for instruction addresses and machine words, and `L: 0x...` and `S: 0x...` for data addresses.
3. From this directory, run both scripts with Python 3. They use only the standard library.

```sh
python3 analysis/analyze_wht_traces.py iter_log.txt rec_log.txt
python3 analysis/cache_part3.py iter_log.txt rec_log.txt
```

The first script reports the instruction mix, load-use hazards, static branch prediction accuracy and stack traffic. The second writes `cache_results.csv` for all 25 configurations using least recently used (LRU) replacement and write allocation.

**Report correction.** The iterative instruction categories on page 1 add up to 77,883. The printed total is 77,833. A trace limited to the routine omits the caller’s instructions.

[Back to portfolio](../README.md)
