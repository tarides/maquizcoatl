#!/usr/bin/env python3
"""Checklist item 3: local variable declarations of vm_match, classified.
usage: count_temps.py C_FILE [FST_FILE]
Without FST_FILE (hand-written C): every local is listed; none is generated.
With FST_FILE: the source names are the binders of VmPulse.fst
(`let x`, `let mut x`, parameters of vm_match and normalize). A C local is
  source    when its name is a source binder verbatim (primes excepted: none here);
  renamed   when it is not, but is a source binder with a suffix added by the
            back end (`'` written `_`, or `_N`, `__N`, or a digit appended to
            avoid shadowing); the source binder is given;
  temporary when no source binder corresponds (control-flow flags, ANF
            temporaries, the return slot).
The renamed/temporary split is checked by hand (report, item 3). Known
limit: a back-end rename that collides with another source binder (i1 for
a shadowed `let mut i`, while VmPulse.fst:377 binds i1 too) is printed as
source; the report corrects those by hand."""
import re, sys
c = open(sys.argv[1]).read().split('\n')
decl = re.compile(r'^\s*(?:int32_t|int|bool|uint8_t|vm_op|vm_entry)\s+(\w+)\s*(=|;)')
locs = [(i + 1, m.group(1)) for i, l in enumerate(c) for m in [decl.match(l)] if m]
if len(sys.argv) < 3:
    for ln, n in locs: print(f"{ln}\t{n}\thand-written")
    print(f"total declarations {len(locs)}, generated 0"); sys.exit()
fst = open(sys.argv[2]).read()
src = set(re.findall(r'\blet\s+(?:mut\s+)?(\w+\'?)', fst))
src |= set(re.findall(r'\((\w+)\s*:', fst))   # parameters
src_plain = {s for s in src}
def classify(n):
    if n in src_plain: return 'source', n
    if n.endswith('_') and n[:-1] + "'" in src: return 'renamed', n[:-1] + "'"
    m = re.fullmatch(r'(\w+?)__(\d+)', n)        # x' renamed x__N
    if m and m.group(1) + "'" in src: return 'renamed', m.group(1) + "'"
    m = re.fullmatch(r'(\w+?)_+(\d+)', n)
    if m:
        b = m.group(1)
        if b in src: return 'renamed', b
        if b + "'" in src: return 'renamed', b + "'"
    m = re.fullmatch(r'([a-z]\w*?)\d', n)
    if m and m.group(1) in src: return 'renamed', m.group(1)
    return 'temporary', '-'
counts = {}
for ln, n in locs:
    k, s = classify(n)
    counts[k] = counts.get(k, 0) + 1
    print(f"{ln}\t{n}\t{k}\t{s}")
temps = [n for ln, n in locs if classify(n)[0] == 'temporary']
print(f"total declarations {len(locs)}; " + ', '.join(f'{k} {v}' for k, v in sorted(counts.items()))
      + f"; distinct temporary names {len(set(temps))}: {sorted(set(temps))}")
