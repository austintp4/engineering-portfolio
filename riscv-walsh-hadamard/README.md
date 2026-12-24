# RISC-V Walsh–Hadamard transform

I implemented the same transform two ways in RISC-V assembly and used Python to compare their memory access patterns. Both routines passed power-of-two tests from 1 through 4,096 elements.

**For 1,024 elements, recursion executed 26.2% more instructions but incurred 33.1% fewer cache misses** in the best cache configuration. The order in which the routines revisit data explains the difference.

[Assembly](src/wht.asm) · [Detailed results](results/README.md) · [All 25 cache designs](results/cache_results.csv) · [Original report](results/wht-report.pdf)

## What the transform does

The Walsh–Hadamard transform represents a signal as sums and differences of its samples. Its basic operation, called a butterfly, reads two values and replaces them with their sum and difference. For example, a pair of 3 and 7 becomes 10 and −4.

| Step | Pairs of array indices | Array after the step |
|---|---|---|
| Input | — | `[1, 2, 3, 4]` |
| Combine adjacent values | (0, 1) and (2, 3) | `[3, -1, 7, -1]` |
| Combine the halves | (0, 2) and (1, 3) | `[10, -2, -4, 0]` |

Both routines update the input array in place. With 1,024 elements, each does 10 stages of 512 butterflies, or 5,120 butterflies. Each butterfly loads two words and stores two words. That gives both versions exactly 20,480 array accesses.

- **Iterative** — `wht_iter` processes the entire array at each stage. The distance between paired elements doubles from 1 to 2, 4 and eventually 512 words.
- **Recursive** — `wht_rec` transforms the left half, then the right half, then combines them. It finishes several stages within a small region before moving on. This increases the chance that a recently used word is still in the cache.

## Results

I compared 25 configurations of a 64-word data cache. A **two-way cache with 16 words per line** gave the lowest modeled memory access time for each routine. That design holds four lines in two sets.

| Metric at 1,024 elements | Iterative | Recursive |
|---|---:|---:|
| Executed instructions, including the trace wrapper | 77,883 | 98,283 |
| Array loads and stores | 20,480 | 20,480 |
| Stack loads and stores | 0 | 8,184 |
| Total data accesses | 20,480 | 28,664 |
| Cache hits | 19,840 | 28,236 |
| Cache misses | 640 | 428 |
| Miss rate | 3.125% | 1.493% |
| Modeled memory access time | 99,840 | 89,220 |

![Stacked bars comparing array access cost, stack access cost and miss penalties. The total drops from 99,840 to 89,220 model units.](results/memory-time.svg)

The replay separates the 428 recursive misses into **368 array misses and 60 stack misses**. Compared with the iterative version, recursion avoided 272 array misses. After accounting for the stack, it saved 212 misses overall. The resulting **10.6% reduction in modeled memory access time** covers data accesses only. A full CPU comparison would also need instruction execution and pipeline costs.

The result depends on the cache. With 16-word lines and direct mapping, recursion incurred **8,924 misses** versus **8,576** for iteration. Allowing two lines to share a set changed which routine came out ahead.

[See why direct mapping struggled, how branch prediction changed and how the timing model works](results/README.md)

## Reproduce the results

### Replay the cache experiment with Python

From this project directory, run the following command with Python 3. The scripts use only the standard library.

```sh
python3 analysis/replay_cache.py
```

The [replay](analysis/replay_cache.py) reconstructs the load and store addresses in assembly order and passes them to the [original cache simulator](analysis/cache_part3.py). It prints all 25 configurations and the array and stack miss counts for the best one. Use `python3 analysis/replay_cache.py --csv > replay.csv` to save a fresh table. This replay works without RARS or the original logs.

### Run the assembly in RARS

Open [demo.asm](src/demo.asm) in RV32 mode with [wht.asm](src/wht.asm) in the same directory. Assemble the demo, run it and inspect the first four data words as signed integers. Expect `10, -2, -4, 0`. Change the call from `wht_iter` to `wht_rec`, then reassemble to restore the original input before rerunning.

Both routines expect the array address in `a0` and a positive power-of-two count in `a1`. The code uses 32-bit integer arithmetic, so large sums can overflow.

### Analyze your own RARS traces

1. In the demo, replace the four-word declaration with `samples: .space 4096` and set `a1` to `1024`. The cache replay uses array address `0x10010000` and initial stack pointer `0x7fffeffc`. The sample values do not affect the sequence of addresses.
2. Use the RARS Instruction/Memory Dump tool to capture each routine from entry through return. Keep the same trace boundaries for both runs. Save the logs as `iter_log.txt` and `rec_log.txt` in this directory. The [instruction analyzer](analysis/analyze_wht_traces.py) pairs `I` instruction addresses with `i` machine words. The cache script reads data records such as `L: 0x10010000` and `S: 0x10010004`.
3. Run both commands below. The first reports instruction mix, dependencies, branch prediction and stack traffic. The second writes `cache_results.csv` in the current directory.

```sh
python3 analysis/analyze_wht_traces.py iter_log.txt rec_log.txt
python3 analysis/cache_part3.py iter_log.txt rec_log.txt
```

The [results notes](results/README.md#instruction-counts) explain the two-instruction trace boundary difference and a typo in the original report.

[Back to portfolio](../README.md)
