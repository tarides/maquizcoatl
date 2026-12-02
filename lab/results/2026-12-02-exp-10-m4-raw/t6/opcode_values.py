#!/usr/bin/env python3
"""Ordinal value of upstream OP_* names in enum OpCode (regint.h).
usage: opcode_values.py REGINT_H"""
import re, sys
src = open(sys.argv[1]).read()
body = src[src.index('enum OpCode {'):]
body = body[:body.index('};')]
names, v = {}, -1
for m in re.finditer(r'^\s*(OP_\w+)\s*(?:=\s*(\d+))?\s*,?', body, re.M):
    v = int(m.group(2)) if m.group(2) else v + 1
    names[m.group(1)] = v
for n in ['OP_FINISH','OP_END','OP_STR_1','OP_STR_N','OP_PUSH','OP_JUMP','OP_FAIL',
          'OP_MEM_START','OP_MEM_START_PUSH','OP_MEM_END','OP_EMPTY_CHECK_START','OP_EMPTY_CHECK_END']:
    print(n, names.get(n))
