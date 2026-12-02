#!/usr/bin/env python3
"""Checklist item 5: sample lines of vm_match.
usage: sample_lines.py FILE SIG_LINE
SIG_LINE is the first line of vm_match's definition (its return type).
The closing brace is the first line after SIG_LINE that is exactly '}'.
n = close - sig + 1; lines sig + k*floor(n/5), k = 1..5."""
import sys
path, sig = sys.argv[1], int(sys.argv[2])
lines = open(path).read().split('\n')
close = next(i for i in range(sig, len(lines) + 1) if lines[i - 1] == '}')
n = close - sig + 1
step = n // 5
print(f"{path.split('10-generated-code/')[-1]}: signature {sig}, close {close}, n={n}, step={step}")
for k in range(1, 6):
    ln = sig + k * step
    print(f"  k={k} offset={k*step} line={ln}: {lines[ln-1]!r}")
