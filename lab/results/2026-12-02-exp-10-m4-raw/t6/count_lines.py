#!/usr/bin/env python3
"""Checklist item 4: physical lines, blank lines, comment-only lines and
non-blank non-comment lines (NBNC) of C files; function definitions.
A line is NBNC when it still has a non-space character after /* */ and //
comments are removed (string literals are kept as they are: no file here
has comment markers inside a string). Function definitions: a line at
column 0 matching an identifier followed by '(' whose definition reaches
a '{' before a ';' (prototypes excluded).
usage: count_lines.py FILE..."""
import re, sys
for path in sys.argv[1:]:
    text = open(path).read()
    stripped = re.sub(r'/\*.*?\*/', lambda m: '\n' * m.group(0).count('\n'), text, flags=re.S)
    stripped = re.sub(r'//[^\n]*', '', stripped)
    raw = text.split('\n'); st = stripped.split('\n')
    if raw and raw[-1] == '': raw.pop(); st = st[:len(raw)]
    blank = sum(1 for l in raw if not l.strip())
    nbnc = sum(1 for l in st if l.strip())
    comment_only = len(raw) - blank - nbnc
    funcs = []
    for m in re.finditer(r'^(?:[A-Za-z_][\w\s\*]*?\b)?([A-Za-z_]\w*)\s*\(', stripped, re.M):
        rest = stripped[m.end():]
        i_brace, i_semi = rest.find('{'), rest.find(';')
        name = m.group(1)
        if name in ('if', 'while', 'switch', 'for', 'return', 'sizeof', '_Static_assert'): continue
        if i_brace != -1 and (i_semi == -1 or i_brace < i_semi) and m.group(0)[0] not in ' \t':
            funcs.append(name)
    name = path.split('10-generated-code/')[-1]
    print(f"{name}\tphysical={len(raw)}\tblank={blank}\tcomment_only={comment_only}\tNBNC={nbnc}\tfunctions={','.join(funcs) or '-'}")
