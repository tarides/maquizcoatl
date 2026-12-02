#!/usr/bin/env python3
"""Experiment #10: proof-size figures of a Rocq proof file, in experiment
#9's spirit (lab/09-representative-proof/lemmas.py): non-blank,
non-comment lines; lemmas (Lemma/Theorem ... Qed/Defined); and the
automatic share, a lemma whose proof is one tactic sentence.
usage: python3 -I lemmas.py FILE..."""
import re, sys

def strip_comments(s):
    out, depth, i = [], 0, 0
    while i < len(s):
        if s.startswith('(*', i): depth += 1; i += 2; continue
        if depth and s.startswith('*)', i): depth -= 1; i += 2; continue
        if not depth: out.append(s[i])
        i += 1
    return ''.join(out)

for path in sys.argv[1:]:
    src = strip_comments(open(path).read())
    lines = [l for l in src.splitlines() if l.strip()]
    lem = re.findall(r'(?s)\b(?:Lemma|Theorem)\s+(\w+)\b.*?\bProof\.(.*?)\b(?:Qed|Defined)\.', src)
    auto = [n for n, body in lem if len([t for t in re.split(r'\.(?:\s|$)', body.strip()) if t.strip()]) <= 1]
    print(f"{path}\tlines={len(lines)}\tlemmas={len(lem)}\tautomatic={len(auto)}\t{','.join(auto)}")
