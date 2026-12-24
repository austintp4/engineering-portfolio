"""EEC 170 Project 3: analyze RARS Instruction/Memory Dump logs.

Usage: python analyze_wht_traces.py iter_log.txt rec_log.txt
Run this yourself on traces collected from your own RARS wht.asm.

Assumes trace records are: I <instruction address>, i <machine code>,
L <data load address>, S <data store address> (hexadecimal).
"""
import re
import sys
from collections import Counter

RECORD = re.compile(r'^\s*([IiLS])\s*[:=,\s]+\s*(?:0x)?([0-9a-fA-F]+)\b')

def signed(v, bits):
    return v - (1 << bits) if v & (1 << (bits - 1)) else v

def decode(word):
    opcode = word & 0x7f
    rd = (word >> 7) & 31
    rs1 = (word >> 15) & 31
    rs2 = (word >> 20) & 31
    reads = set()
    writes = set()
    if opcode == 0x03:  # integer/floating? 0x03 integer loads
        group = 'load'; reads.add(rs1); writes.add(rd)
    elif opcode == 0x23:
        group = 'store'; reads.update((rs1, rs2))
    elif opcode == 0x63:
        group = 'conditional branch'; reads.update((rs1, rs2))
    elif opcode == 0x6f:
        group = 'jump/call'; writes.add(rd)
    elif opcode == 0x67:
        group = 'jump/return'; reads.add(rs1); writes.add(rd)
    elif opcode in (0x13, 0x1b):
        group = 'arithmetic/logic'; reads.add(rs1); writes.add(rd)
    elif opcode in (0x33, 0x3b):
        group = 'arithmetic/logic'; reads.update((rs1, rs2)); writes.add(rd)
    elif opcode in (0x37, 0x17):
        group = 'arithmetic/logic'; writes.add(rd)
    elif opcode == 0x73:
        group = 'system';
        if ((word >> 12) & 7) != 0:
            reads.add(rs1); writes.add(rd)
    elif opcode == 0x0f:
        group = 'fence'
    else:
        group = 'other'
    reads.discard(0); writes.discard(0)
    return dict(op=opcode, rd=rd, rs1=rs1, rs2=rs2,
                reads=reads, writes=writes, group=group)

def read_trace(path):
    instructions = []
    data = []
    pending_pc = None
    with open(path, encoding='utf-8-sig') as file:
        for lineno, line in enumerate(file, 1):
            m = RECORD.match(line)
            if not m:
                continue
            kind, raw = m.groups()
            value = int(raw, 16)
            if kind == 'I':
                if pending_pc is not None:
                    raise ValueError(f'{path}:{lineno}: I record without matching i record')
                pending_pc = value
            elif kind == 'i':
                if pending_pc is None:
                    raise ValueError(f'{path}:{lineno}: i record without I address')
                ins = decode(value)
                instructions.append({'pc': pending_pc, 'word': value, **ins})
                pending_pc = None
            else:
                data.append((kind, value))
    if pending_pc is not None:
        raise ValueError(f'{path}: final I record has no matching i record')
    if not instructions:
        raise ValueError(f'{path}: no I/i records; check RARS log format')
    return instructions, data

def report(path):
    ins, data = read_trace(path)
    counts = Counter(x['group'] for x in ins)
    print(f'\n==== {path} ====')
    print(f'Executed instructions: {len(ins):,}')
    for group, n in counts.most_common():
        print(f'  {group:20s} {n:>9,}  {n/len(ins)*100:6.2f}%')
    print(f'Data loads/stores: {sum(k=="L" for k,_ in data):,} / '
          f'{sum(k=="S" for k,_ in data):,}')

    # RV32 instruction trace: true dependence on the immediately following instruction.
    loads = [i for i in range(len(ins)-1) if ins[i]['op'] == 0x03]
    hazards = sum(ins[i]['rd'] != 0 and ins[i]['rd'] in ins[i+1]['reads'] for i in loads)
    print(f'Load-use hazards: {hazards:,}/{len(loads):,} = '
          f'{100*hazards/len(loads):.2f}%' if loads else 'Load-use hazards: N/A')

    # Backward taken / forward not taken; conditional branches only.
    decisions = []
    for i, cur in enumerate(ins[:-1]):
        if cur['op'] != 0x63:
            continue
        w = cur['word']
        imm = ((w >> 31) << 12) | (((w >> 7) & 1) << 11) | \
              (((w >> 25) & 0x3f) << 5) | (((w >> 8) & 0xf) << 1)
        offset = signed(imm, 13)
        predicted_taken = offset < 0
        actual_taken = ins[i+1]['pc'] != cur['pc'] + 4
        decisions.append(predicted_taken == actual_taken)
    print(f'Static branch prediction: {sum(decisions):,}/{len(decisions):,} = '
          f'{100*sum(decisions)/len(decisions):.2f}%' if decisions else
          'Static branch prediction: N/A')

    # Stack operations are lw/sw whose effective base is sp (x2).
    # The logs contain memory addresses but not instruction/address pairing;
    # direct base-register classification avoids guessing stack-address ranges.
    stack_loads = sum(i['op'] == 0x03 and i['rs1'] == 2 for i in ins)
    stack_stores = sum(i['op'] == 0x23 and i['rs1'] == 2 for i in ins)
    load_count = counts['load']; store_count = counts['store']
    print(f'Stack loads: {stack_loads:,}/{load_count:,} = '
          f'{100*stack_loads/load_count:.2f}%' if load_count else 'Stack loads: N/A')
    print(f'Stack stores: {stack_stores:,}/{store_count:,} = '
          f'{100*stack_stores/store_count:.2f}%' if store_count else 'Stack stores: N/A')
    print(f'Stack share of loads+stores: {stack_loads+stack_stores:,}/'
          f'{load_count+store_count:,} = '
          f'{100*(stack_loads+stack_stores)/(load_count+store_count):.2f}%'
          if load_count+store_count else 'Stack share: N/A')

    # Calls/returns include the tracing entry/exit if the breakpoint bracket includes them.
    calls = sum(i['op'] == 0x6f and i['rd'] == 1 for i in ins)
    returns = sum(i['op'] == 0x67 and i['rd'] == 0 and i['rs1'] == 1 for i in ins)
    print(f'JAL calls (rd=ra): {calls:,}; RET (jalr x0,ra,0): {returns:,}')
    print('Recursion-only count: manually check which call/return and stack '
          'instructions belong to wht_rec, excluding trace-wrapper code.')

    # Descriptive locality measurements on observed data addresses, not a cache simulation.
    # Separating stack from array requires their address ranges in RARS.
    seen = set(); repeated = 0; adjacent = 0
    prev_addr = None
    for _kind, addr in data:
        if addr in seen: repeated += 1
        seen.add(addr)
        if prev_addr is not None and abs(addr - prev_addr) == 4: adjacent += 1
        prev_addr = addr
    print(f'Repeated address accesses (coarse temporal locality): '
          f'{repeated:,}/{len(data):,}')
    print(f'Consecutive accesses to adjacent words (coarse spatial locality): '
          f'{adjacent:,}/{max(len(data)-1,0):,}')
    print('Locality measures above include stack accesses; compare array and '
          'stack separately when writing your explanation.')

if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit('Usage: python analyze_wht_traces.py iter_log.txt rec_log.txt')
    for filename in sys.argv[1:]:
        report(filename)
