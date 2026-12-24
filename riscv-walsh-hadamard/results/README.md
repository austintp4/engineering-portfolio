# Walsh–Hadamard performance analysis

[Project overview](../README.md) · [Assembly](../src/wht.asm) · [Original report](wht-report.pdf) · [25-design CSV](cache_results.csv)

The two routines perform the same 5,120 butterflies. Their differences come from how they traverse the array, maintain the call stack and use the cache. The experiment uses 1,024 32-bit words, or 4 KiB of input, with a 256-byte data cache. Only one sixteenth of the array fits at once.

## Instruction counts

The original report groups instructions by opcode. The counts below include the instructions at the trace boundaries.

| Instruction class | Iterative | Recursive | Additional instructions with recursion |
|---|---:|---:|---:|
| Arithmetic and logic | 44,061 | 52,215 | 8,154 |
| Loads | 10,240 | 14,332 | 4,092 |
| Stores | 10,240 | 14,332 | 4,092 |
| Conditional branches | 7,187 | 8,190 | 1,003 |
| JAL | 6,153 | 7,166 | 1,013 |
| JALR | 2 | 2,048 | 2,046 |
| **Total** | **77,883** | **98,283** | **20,400** |

**Counting note.** Page 1 of the [original PDF](wht-report.pdf) prints 77,833 for the iterative total. Its six categories sum to 77,883. Counting only the routine bodies gives 77,881 and 98,281. Each original trace includes one additional arithmetic instruction and one additional JALR at the call boundary.

### Why recursion adds stack traffic

Splitting 1,024 elements down to single elements creates 1,024 base cases and 1,023 calls that split again. Only the latter allocate a stack frame. Each frame holds `ra`, `s0`, `s1` and `s2`.

- **Stack stores and loads** — each of the 1,023 frames saves four registers and restores four. That adds 4,092 stores and 4,092 loads. The stack accounts for 8,184 / 28,664 = **28.55%** of recursive data accesses.
- **Calls and returns** — each non-leaf call makes two child calls. Those add 2,046 calls and 2,046 corresponding returns. The assembly also uses `j` for loops, so counting every JAL as a function call would overcount.
- **Stack adjustments** — the routine subtracts 16 from the stack pointer on entry and adds it back on exit, giving 2,046 adjustments.

Together those operations account for 14,322 instructions. The overall difference is 20,400 because the routines also differ in address calculations, loop control and setup. At most ten 16-byte frames are active at once. Sibling calls reuse those locations.

### Load-use hazards and branch prediction

| Trace metric | Iterative | Recursive |
|---|---:|---:|
| Loads consumed by the next instruction | 5,120 / 10,240 | 5,120 / 14,332 |
| Fraction of loads immediately consumed | 50.00% | 35.72% |
| Correct conditional branch predictions | 6,153 / 7,187 | 6,143 / 8,190 |
| Prediction accuracy | 85.61% | 75.01% |
| Mispredictions | 1,034 | 2,047 |

**Load-use dependencies.** Each butterfly loads the second operand immediately before the sum uses it. That happens 5,120 times in each implementation. The percentage falls with recursion because its denominator includes the extra stack loads. Whether a dependency causes a stall depends on the pipeline.

**Branches.** The analyzer predicts backward conditional branches taken and forward ones not taken. In this assembly, the loop exits and base-case tests branch forward. In the recursive routine, 1,024 taken base-case branches plus 1,023 taken combine-loop exits explain all 2,047 mispredictions. Unconditional jumps are excluded from this calculation.

## Cache design experiment

Each simulation starts empty, holds 64 words, fetches a complete line on a load or store miss and evicts the least recently used line within each set. For every line size, the simulator tries powers of two for the number of ways up to full associativity.

These eight configurations come from the report. The [address replay](../analysis/replay_cache.py) reproduces all eight rows and generates the [full 25-row table](cache_results.csv). The mean gives each routine equal weight. Lower times are better.

| Words per line | Ways | Iterative misses | Recursive misses | Iterative time | Recursive time | Mean time |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1 | 14,336 | 10,876 | 622,592 | 485,456 | 554,024 |
| 2 | 2 | 5,120 | 3,070 | 368,640 | 245,616 | 307,128 |
| 4 | 1 | 9,728 | 9,119 | 487,424 | 466,376 | 476,900 |
| 4 | 2 | 2,560 | 1,567 | 215,040 | 155,820 | 185,430 |
| 8 | 2 | 1,280 | 831 | 138,240 | 112,800 | 125,520 |
| 16 | 1 | 8,576 | 8,924 | 637,952 | 671,192 | 654,572 |
| **16** | **2** | **640** | **428** | **99,840** | **89,220** | **94,530** |
| 16 | 4 | 640 | 428 | 106,496 | 95,168 | 100,832 |

### Why two ways matter

A 16-word line holds 64 bytes. The 64-word cache can hold four such lines. In a direct-mapped cache each block has just one possible slot, selected by its block number modulo four.

Consider a butterfly pairing array elements 0 and 64. They are 256 bytes apart, so their block numbers differ by four and they compete for the same slot. The routine loads the left operand, loads the right operand, stores the left result and stores the right result. Each access displaces the block needed next. The two-way design can keep both blocks in the same set.

For iteration, that conflict makes the direct-mapped count easy to reconstruct.

| Butterfly separation in words | Stages | Misses per stage | Total misses |
|---|---:|---:|---:|
| 1, 2, 4, 8, 16, 32 | 6 | 64 | 384 |
| 64, 128, 256, 512 | 4 | 2,048 | 8,192 |
| **All stages** | **10** | | **8,576** |

With two ways, iteration loads each of the 64 array blocks once per stage. Ten passes give **640 misses**. Recursion gets more reuse from data while a small subarray is resident. The replay attributes **368 misses to array accesses and 60 to stack accesses**, using one shared cache for both. That gives **428 misses**, a reduction of 212 / 640 = **33.1%**.

### How 212 fewer misses translate to 10.6% less memory time

The [simulator](../analysis/cache_part3.py) charges one unit per data access plus a penalty on each miss. It multiplies the sum by a clock factor that depends on associativity.

```text
time = (data accesses + misses × (40 + 2 × words per line)) × clock factor
```

For a 16-word line, each miss adds 72 units before clock scaling. A two-way cache has a factor of 1.5.

| Routine | Calculation | Modeled time |
|---|---|---:|
| Iterative | (20,480 + 640 × 72) × 1.5 | 99,840 |
| Recursive | (28,664 + 428 × 72) × 1.5 | 89,220 |

![The recursive routine adds 12,276 units in stack traffic while saving 22,896 units in miss penalties.](memory-time.svg)

The 212 avoided misses save 22,896 units. The 8,184 extra stack accesses cost 12,276 units. The difference is 10,620 units, or **10.6% of the iterative time**. Four ways give the same miss counts at this line size, but the factor rises to 1.6. That raises the mean from 94,530 to 100,832.

## What the experiment establishes

Two ways and 16 words per line minimized modeled memory time among these 25 designs. The result depends on input length, memory alignment, cache capacity and the assumed costs. The model omits instruction fetch, arithmetic execution, branch penalties and pipeline stalls. Measuring total runtime on a processor would require a separate experiment.

[Return to the project](../README.md) · [Portfolio](../../README.md)
