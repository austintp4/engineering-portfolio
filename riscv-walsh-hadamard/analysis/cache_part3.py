"""EEC 170 Project 3, cache-design experiment.

Usage (run this yourself):
    py cache_part3.py iter_log.txt rec_log.txt

Inputs are RARS Instruction/Memory Dump logs. Only L and S records are used.
Cache: 64 data words total; LRU; write-allocate; whole-line fill on
both load and store misses. Outputs a comparison CSV and console tables.
"""

import csv
import sys
from collections import OrderedDict
from pathlib import Path

CAPACITY_WORDS = 64
LINE_SIZES = (1, 2, 4, 8, 16)


def get_data_accesses(filename):
    accesses = []
    with open(filename, encoding="utf-8") as f:
        for line_number, line in enumerate(f, 1):
            part = line.strip().split(":", 1)
            if len(part) != 2 or part[0] not in ("L", "S"):
                continue
            try:
                address = int(part[1].strip(), 0)
            except ValueError as exc:
                raise ValueError(f"Bad address in {filename}:{line_number}: {line.strip()}") from exc
            accesses.append(address)
    if not accesses:
        raise ValueError(f"No L/S data accesses found in {filename}")
    return accesses


def clock_factor(ways):
    # 1-way=1.0, 2-way=1.5, 4-way=1.6, 8-way=1.7, etc.
    if ways == 1:
        return 1.0
    return 1.5 + 0.1 * (ways.bit_length() - 2)


def simulate(accesses, line_words, ways):
    number_of_lines = CAPACITY_WORDS // line_words
    if number_of_lines % ways:
        raise ValueError("Associativity must divide number of cache lines")
    number_of_sets = number_of_lines // ways
    # OrderedDict keeps oldest (LRU) line at the beginning.
    sets = [OrderedDict() for _ in range(number_of_sets)]
    hits = misses = 0
    for address in accesses:
        # Each word is 4 bytes, so divide by 4*line_words.
        block = address // (4 * line_words)
        set_index = block % number_of_sets
        tag = block // number_of_sets
        contents = sets[set_index]
        if tag in contents:
            hits += 1
            contents.move_to_end(tag)   # most recently used
        else:
            misses += 1
            if len(contents) == ways:
                contents.popitem(last=False)  # evict LRU
            contents[tag] = None        # read whole line, including store misses
    accesses_count = len(accesses)
    factor = clock_factor(ways)
    time = (accesses_count + misses * (40 + 2 * line_words)) * factor
    return {"accesses": accesses_count, "hits": hits, "misses": misses,
            "miss_rate": 100 * misses / accesses_count,
            "factor": factor, "time": time}


def all_designs(iter_accesses, rec_accesses):
    results = []
    for line_words in LINE_SIZES:
        lines = CAPACITY_WORDS // line_words
        ways = 1
        while ways <= lines:
            it = simulate(iter_accesses, line_words, ways)
            rec = simulate(rec_accesses, line_words, ways)
            # Equal frequency: the arithmetic mean of execution times.
            results.append({
                "line_words": line_words, "ways": ways,
                "sets": lines // ways, "clock_factor": it["factor"],
                "iter_accesses": it["accesses"], "iter_hits": it["hits"],
                "iter_misses": it["misses"], "iter_miss_pct": it["miss_rate"],
                "iter_time": it["time"],
                "rec_accesses": rec["accesses"], "rec_hits": rec["hits"],
                "rec_misses": rec["misses"], "rec_miss_pct": rec["miss_rate"],
                "rec_time": rec["time"],
                "equal_time": (it["time"] + rec["time"]) / 2,
            })
            ways *= 2
    return results


def describe(row):
    style = "direct-mapped" if row["ways"] == 1 else f'{row["ways"]}-way'
    return f'{row["line_words"]}-word line, {style} ({row["sets"]} sets)'


def print_table(rows):
    print(f'{"L":>3} {"Ways":>5} {"Sets":>5} {"Iter misses":>12} {"Rec misses":>11} '
          f'{"Iter time":>13} {"Rec time":>13} {"Equal mean":>13}')
    for r in rows:
        print(f'{r["line_words"]:>3} {r["ways"]:>5} {r["sets"]:>5} '
              f'{r["iter_misses"]:>12,} {r["rec_misses"]:>11,} '
              f'{r["iter_time"]:>13,.1f} {r["rec_time"]:>13,.1f} '
              f'{r["equal_time"]:>13,.1f}')


def main():
    if len(sys.argv) != 3:
        print('Usage: py cache_part3.py iter_log.txt rec_log.txt')
        return 1
    it_path, rec_path = sys.argv[1:]
    iter_accesses = get_data_accesses(it_path)
    rec_accesses = get_data_accesses(rec_path)
    rows = all_designs(iter_accesses, rec_accesses)
    print(f'Iterative data accesses: {len(iter_accesses):,}')
    print(f'Recursive data accesses: {len(rec_accesses):,}')
    print('\nALL 64-WORD CACHE DESIGNS (lower time is better)')
    print_table(rows)
    for name, key in (("ITERATIVE", "iter_time"),
                      ("RECURSIVE", "rec_time"),
                      ("EQUAL USE", "equal_time")):
        best = min(rows, key=lambda r: r[key])
        print(f'\nBEST FOR {name}: {describe(best)}')
        print(f'  iter misses={best["iter_misses"]:,}, '
              f'rec misses={best["rec_misses"]:,}, '
              f'iter time={best["iter_time"]:,.1f}, '
              f'rec time={best["rec_time"]:,.1f}, '
              f'equal mean time={best["equal_time"]:,.1f}')
    output = Path("cache_results.csv")
    with output.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)
    print(f'\nSaved all results to {output.resolve()}')
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
