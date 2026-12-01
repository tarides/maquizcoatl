#!/usr/bin/env python3
"""Experiment #10, P4 Pulse route: line counts of VmPulse.fst, split into
executable lines (what extracts to C) and proof annotations, per top-level
item.  Comments are stripped first ((* *) nested, // to end of line).
A line of a Pulse fn body is an annotation when it is part of an
invariant, requires, ensures, with or assert clause, or a call of a
lemma or ghost function (names read from VmRel.fst's lemmas and this
file's ghost fns), or a ghost-reference or A.pts_to_len step.  Every
other non-blank line of a fn body is executable, braces included.
usage: python3 -I count_pulse.py VmPulse.fst VmRel.fst"""
import re, sys

def strip(text):
    out, depth, i = [], 0, 0
    while i < len(text):
        if text.startswith("(*", i): depth += 1; i += 2; continue
        if depth and text.startswith("*)", i): depth -= 1; i += 2; continue
        if not depth and text.startswith("//", i):
            while i < len(text) and text[i] != "\n": i += 1
            continue
        if not depth or text[i] == "\n": out.append(text[i])
        i += 1
    return "".join(out)

src = strip(open(sys.argv[1]).read()).splitlines()
rel = strip(open(sys.argv[2]).read())
lemmas = set(re.findall(r"(?m)^let (?:rec )?(\w+)", rel))
ghosts = set(re.findall(r"(?m)^ghost\s*\nfn (\w+)", "\n".join(src)))
ghost_call = re.compile(r"^\s*(?:let \w+ = )?(%s)\b" % "|".join(sorted(lemmas | ghosts | {"GR.free", "GR.alloc", "A.pts_to_len"}, key=len, reverse=True)).replace(".", r"\."))
items, cur = {}, None
kind = None
mode = None   # annotation clause in progress
for l in src:
    if not l.strip(): continue
    m = re.match(r"^(?:let|fn|ghost|divergent|inline_for_extraction|#push|#pop|module|open|#lang)", l)
    h = re.match(r"^(?:let (?:rec )?|fn )(\w+)", l)
    if h: cur = h.group(1); items.setdefault(cur, [0, 0, l.startswith("fn")])
    if cur is None: continue
    if re.match(r"^(ghost|divergent|inline_for_extraction|#)", l): continue
    s = l.strip()
    it = items[cur]
    if not it[2]: it[0] += 1; continue          # pure definition
    if re.match(r"^(invariant|requires|ensures|returns|preserves|with |assert|decreases)\b", s): mode = "ann"
    elif re.match(r"^\{", s) or re.match(r"^(if|while|match|let|return|[a-z_0-9]+ :=|\w+\.\(|[0-9]+l ->|_ ->|\}|break|unreachable)", s): mode = None
    if mode == "ann" or ghost_call.match(l): it[1] += 1
    else: it[0] += 1
print("item\texecutable\tannotation\tkind")
te = ta = 0
for k, (e, a, f) in items.items():
    print(f"{k}\t{e}\t{a}\t{'fn' if f else 'definition'}")
    if f: te += e; ta += a
print(f"fns total\t{te}\t{ta}")
