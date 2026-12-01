#!/usr/bin/env python3
"""Experiment #10, steps 3-4: bytecode classifier, translator and coverage.

  python3 -I classify.py classify WORKDIR FAM...   (after driver/dumpc)
  python3 -I classify.py coverage WORKDIR FAM... > coverage.md

Input, per family FAM: WORKDIR/FAM.all.work (experiment #12's prep.py)
and WORKDIR/dump/FAM/{status.tsv,<pid>.dump} (driver/dumpc on onig-dump).

Output, per tier T in (strict, translated):
  WORKDIR/T/FAM.work   experiment #12's work format, restricted to the
                       patterns in tier T (P, S and C lines)
  WORKDIR/T/FAM.code   the VM bytecode of those patterns (format below)
and WORKDIR/FAM.coverage.tsv: pid syntax options ncaptures tier reason.

Tiers (plan step 3, decisions A and A'):
  strict      every opcode is in experiment #9's subset
              (lab/09-representative-proof/FRAGMENT.md, instruction table)
  translated  every opcode is in the subset or is one of the two push
              variants, rewritten to OP_PUSH with the same target
  out         anything else; the first offending opcode is the reason
A pattern in the strict tier is also in the translated tier. A triple
compiled with ONIG_OPTION_FIND_NOT_EMPTY is out of both tiers (decision M).

VM bytecode (.code), one block per pattern:
  K pid nops ngroups
  O opcode a b          (nops lines, indexed like reg->ops)
  T hexpool             (string pool, '-' when empty)
opcodes (experiment #9's instructions, FRAGMENT.md section 2):
  0 IStr a=offset b=length   1 IPush a=target   2 IJump a=target
  3 IFail                    4 IMemStart a=k    5 IMemStartPush a=k
  6 IMemEnd a=k              7 IEmptyStart a=id 8 IEmptyEnd a=id
  9 IEnd
Targets are absolute operation indices, as p_rel_addr prints them
(upstream/src/regexec.c:471-487).
"""
import os
import re
import sys
from collections import Counter, defaultdict

# ------------------------------------------------------------------ parser
# Dump layout (upstream/src/regexec.c:869-890, print_compiled_byte_code
# :510-860): after any amount of raw text (PATTERN:, OPTIONS:, optimize
# info with raw exact bytes, name table), the list is
#   "push_mem_start: 0x%x, push_mem_end: 0x%x\n" "code-length: %d\n"
#   N times: "%4d: " name "  " operand "\n"
#   "\n"
# and nothing follows. Operands that contain raw bytes: str_1..str_5
# (1..5 bytes), str_n (no length printed), str_mb2-n1/n2/n3 (2/4/3),
# str_mb2-n / str_mb3n ("len:%d " then 2*len / 3*len bytes), str_mbn
# ("mblen:%d len:%d " then mblen*len bytes), push-or-jump-e1 and
# push-if-peek-next (address, " c:", 1 byte), anychar*-peek-next and
# anychar-ml*-peek-next (1 byte). Every other operand is ASCII without a
# newline.

OPNAMES = {
    "finish", "end", "str_1", "str_2", "str_3", "str_4", "str_5", "str_n",
    "str_mb2-n1", "str_mb2-n2", "str_mb2-n3", "str_mb2-n", "str_mb3n", "str_mbn",
    "cclass", "cclass-mb", "cclass-mix", "cclass-not", "cclass-mb-not",
    "cclass-mix-not", "anychar", "anychar-ml", "anychar*", "anychar-ml*",
    "anychar*-peek-next", "anychar-ml*-peek-next", "word", "word-ascii",
    "not-word", "not-word-ascii", "word-boundary", "not-word-boundary",
    "word-begin", "word-end", "text-segment-boundary", "begin-buf", "end-buf",
    "begin-line", "end-line", "semi-end-buf", "check-position", "backref1",
    "backref2", "backref-n", "backref-n-ic", "backref_multi", "backref_multi-ic",
    "backref_with_level", "backref_with_level-c", "backref_check",
    "backref_check_with_level", "mem-start-push", "mem-start", "mem-end-push",
    "mem-end-push-rec", "mem-end", "mem-end-rec", "fail", "jump", "push",
    "push-super", "pop", "pop-to-mark", "push-or-jump-e1", "push-if-peek-next",
    "repeat", "repeat-ng", "repeat-inc", "repeat-inc-ng", "empty-check-start",
    "empty-check-end", "empty-check-end-memst", "empty-check-end-memst-push",
    "move", "step-back-start", "step-back-next", "cut-to-mark", "mark",
    "save-val", "update-var", "call", "return", "callout-contents", "callout-name",
}
FIXED_RAW = {"str_1": 1, "str_2": 2, "str_3": 3, "str_4": 4, "str_5": 5,
             "str_mb2-n1": 2, "str_mb2-n2": 4, "str_mb2-n3": 3,
             "anychar*-peek-next": 1, "anychar-ml*-peek-next": 1}
ADDR = rb" ?\+?(-?\d+) =>  ?(\d+)"  # p_rel_addr: "%s%s%d => %s%d", spaces when < 10
HEADER = re.compile(rb"(?:^|\n)push_mem_start: 0x[0-9a-f]+, push_mem_end: 0x[0-9a-f]+\ncode-length: (\d+)\n")


class Ambiguous(Exception):
    pass


class NoList(Exception):
    pass


def _prefix(k):
    return b"%4d: " % k


def _operand_ends(data, name, p):
    """Possible (operand, end) pairs for an operand starting at p; end is
    the index of the newline that closes the entry."""
    if name in FIXED_RAW:
        q = p + FIXED_RAW[name]
        return [(data[p:q], q)] if q <= len(data) else []
    if name in ("str_mb2-n", "str_mb3n"):
        m = re.compile(rb"len:(\d+) ").match(data, p)
        if not m:
            return []
        q = m.end() + int(m.group(1)) * (2 if name == "str_mb2-n" else 3)
        return [(data[p:q], q)] if q <= len(data) else []
    if name == "str_mbn":
        m = re.compile(rb"mblen:(\d+) len:(\d+) ").match(data, p)
        if not m:
            return []
        q = m.end() + int(m.group(1)) * int(m.group(2))
        return [(data[p:q], q)] if q <= len(data) else []
    if name in ("push-or-jump-e1", "push-if-peek-next"):
        m = re.compile(ADDR + rb" c:").match(data, p)
        if not m or m.end() + 1 > len(data):
            return []
        q = m.end() + 1
        return [(data[p:q], q)]
    if name == "str_n":
        return None  # variable: handled by the caller
    q = data.find(b"\n", p)
    return [(data[p:q], q)] if q >= 0 else []


def _candidates(data, k, p, n):
    """(name, operand, next position) for every way entry k can start at p."""
    pre = _prefix(k)
    if not data.startswith(pre, p):
        return
    q = p + len(pre)
    sp = data.find(b"  ", q)
    if sp < 0:
        return
    name = data[q:sp].decode("latin-1")
    if name not in OPNAMES:
        return
    o = sp + 2
    cands = _operand_ends(data, name, o)
    if cands is None:  # str_n: try every closing position
        nxt = (b"\n" + _prefix(k + 1)) if k + 1 < n else None
        cands = []
        s = o + 1  # a str_n operand has at least one byte
        while True:
            if nxt is not None:
                j = data.find(nxt, s)
                if j < 0:
                    break
                cands.append((data[o:j], j))
                s = j + 1
            else:
                if data.endswith(b"\n\n") and len(data) - 2 >= s:
                    cands.append((data[o:len(data) - 2], len(data) - 2))
                break
    for operand, end in cands:
        if data[end:end + 1] == b"\n":
            yield name, operand, end + 1


def _parse_list(data, p, n, limit=2):
    """All parses (up to `limit`) of n entries starting at p and ending
    exactly at the end of data (iterative depth-first search: bytecode
    can be longer than Python's recursion limit)."""
    if n == 0:
        return [[]] if data[p:] == b"\n" else []
    results, acc = [], []
    frames = [_candidates(data, 0, p, n)]
    while frames and len(results) < limit:
        k = len(frames) - 1
        try:
            name, operand, q = next(frames[-1])
        except StopIteration:
            frames.pop()
            if acc:
                acc.pop()
            continue
        acc.append((name, operand))
        if k + 1 == n:
            if data[q:] == b"\n":
                results.append(list(acc))
            acc.pop()
        else:
            frames.append(_candidates(data, k + 1, q, n))
    return results


def parse_dump(data):
    """The unique list of (name, operand) of a dump, or raises Ambiguous /
    NoList. Every header line is tried as the anchor."""
    found = []
    for m in HEADER.finditer(data):
        found.extend(_parse_list(data, m.end(), int(m.group(1))))
        if len(found) > 1:
            raise Ambiguous("more than one parse")
    if not found:
        raise NoList("no complete bytecode list")
    return found[0]


# -------------------------------------------------------------- translator
SUBSET = {"str_1", "str_2", "str_3", "str_4", "str_5", "str_n", "push", "jump",
          "fail", "mem-start", "mem-start-push", "mem-end", "empty-check-start",
          "empty-check-end", "end"}
PUSH_VARIANTS = {"push-or-jump-e1", "push-if-peek-next"}
FIND_NOT_EMPTY = 32  # ONIG_OPTION_FIND_NOT_EMPTY, upstream/src/oniguruma.h:382
OPC = {"IStr": 0, "IPush": 1, "IJump": 2, "IFail": 3, "IMemStart": 4,
       "IMemStartPush": 5, "IMemEnd": 6, "IEmptyStart": 7, "IEmptyEnd": 8, "IEnd": 9}


def _num(operand, key):
    m = re.fullmatch(key.encode() + rb":(\d+)", operand)
    if not m:
        raise ValueError(f"bad operand {operand!r}")
    return int(m.group(1))


def _addr(operand):
    m = re.match(ADDR, operand)
    if not m:
        raise ValueError(f"bad address {operand!r}")
    return int(m.group(2))


def translate(entries, tier):
    """(instructions, None) or (None, first offending opcode)."""
    allowed = SUBSET | (PUSH_VARIANTS if tier == "translated" else set())
    for name, _ in entries:
        if name not in allowed:
            return None, name
    out = []
    for name, operand in entries:
        if name.startswith("str_"):
            out.append(("IStr", operand))
        elif name in ("push",) or name in PUSH_VARIANTS:
            out.append(("IPush", _addr(operand)))
        elif name == "jump":
            out.append(("IJump", _addr(operand)))
        elif name == "fail":
            out.append(("IFail",))
        elif name == "end":
            out.append(("IEnd",))
        elif name == "mem-start":
            out.append(("IMemStart", _num(operand, "mem")))
        elif name == "mem-start-push":
            out.append(("IMemStartPush", _num(operand, "mem")))
        elif name == "mem-end":
            out.append(("IMemEnd", _num(operand, "mem")))
        elif name == "empty-check-start":
            out.append(("IEmptyStart", _num(operand, "id")))
        elif name == "empty-check-end":
            out.append(("IEmptyEnd", _num(operand, "id")))
    return out, None


def encode(pid, instrs, ngroups):
    pool = bytearray()
    lines = [f"K {pid} {len(instrs)} {ngroups}"]
    for ins in instrs:
        op = OPC[ins[0]]
        if ins[0] == "IStr":
            lines.append(f"O {op} {len(pool)} {len(ins[1])}")
            pool += ins[1]
        elif len(ins) == 2:
            lines.append(f"O {op} {ins[1]} 0")
        else:
            lines.append(f"O {op} 0 0")
    lines.append("T " + (pool.hex() or "-"))
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------- classify
def read_status(path):
    st = {}
    for l in open(path):
        pid, syn, opt, err, ncap = l.split()
        st[int(pid)] = (int(syn), int(opt), err, int(ncap))
    return st


def classify_family(wd, fam):
    st = read_status(os.path.join(wd, "dump", fam, "status.tsv"))
    tiers = {}   # pid -> ({tier: instructions or None}, ncaptures)
    cov = open(os.path.join(wd, f"{fam}.coverage.tsv"), "w")
    cov.write("pid\tsyntax\toptions\tncaptures\ttier\tstrict_reason\ttranslated_reason\n")
    for pid in sorted(st):
        syn, opt, err, ncap = st[pid]
        res = {"strict": None, "translated": None}
        why = {"strict": "", "translated": ""}
        if err == "unsupported":
            why = dict.fromkeys(why, "unsupported syntax or encoding")
        elif opt & FIND_NOT_EMPTY:
            # decision M: the option changes matching at OP_END without
            # changing the bytecode, and experiment #9's VM does not model it
            why = dict.fromkeys(why, "ONIG_OPTION_FIND_NOT_EMPTY (decision M)")
        elif err != "0":
            why = dict.fromkeys(why, f"compile error {err}")
        else:
            with open(os.path.join(wd, "dump", fam, f"{pid}.dump"), "rb") as f:
                data = f.read()
            try:
                entries = parse_dump(data)
                for t in ("strict", "translated"):
                    res[t], off = translate(entries, t)
                    why[t] = off or ""
            except Ambiguous:
                why = dict.fromkeys(why, "ambiguous dump")
            except NoList:
                why = dict.fromkeys(why, "no bytecode list")
        tier = "strict" if res["strict"] is not None else (
            "translated" if res["translated"] is not None else "out")
        cov.write(f"{pid}\t{syn}\t{opt}\t{ncap}\t{tier}\t{why['strict']}\t{why['translated']}\n")
        tiers[pid] = (res, ncap)
    cov.close()
    # restricted work files and bytecode
    lines = open(os.path.join(wd, f"{fam}.all.work")).read().splitlines()
    for t in ("strict", "translated"):
        d = os.path.join(wd, t)
        os.makedirs(d, exist_ok=True)
        keep = {pid for pid, (res, _) in tiers.items() if res[t] is not None}
        sids = set()
        cl = []
        for l in lines:
            if l.startswith("C "):
                f = l.split()
                if int(f[2]) in keep:
                    cl.append(l)
                    sids.add(int(f[3]))
        with open(os.path.join(d, f"{fam}.work"), "w") as w:
            for l in lines:
                if l.startswith("P ") and int(l.split()[1]) in keep:
                    w.write(l + "\n")
            for l in lines:
                if l.startswith("S ") and int(l.split()[1]) in sids:
                    w.write(l + "\n")
            for l in cl:
                w.write(l + "\n")
        with open(os.path.join(d, f"{fam}.code"), "w") as w:
            for pid in sorted(keep):
                res, ncap = tiers[pid]
                w.write(encode(pid, res[t], ncap))


# ---------------------------------------------------------------- coverage
def read_work(path):
    P, C = {}, []
    for l in open(path):
        f = l.split()
        if f[0] == "P":
            P[int(f[1])] = (int(f[2]), int(f[3]), f[6] if len(f) > 6 else "")
        elif f[0] == "C":
            C.append((int(f[2]), int(f[8])))
    return P, C


def coverage(wd, fams):
    out = []
    out.append("| Workload | Tier | Triples | Calls | Calls weighted by frequency | Most frequent first offending opcodes (by calls) |")
    out.append("|---|---|---:|---:|---:|---|")
    for fam in fams:
        P, C = read_work(os.path.join(wd, f"{fam}.all.work"))
        tier, why = {}, {}
        for l in list(open(os.path.join(wd, f"{fam}.coverage.tsv")))[1:]:
            pid, syn, opt, ncap, t, rs, rt = l.rstrip("\n").split("\t")
            tier[int(pid)] = t
            why[int(pid)] = {"strict": rs, "translated": rt}
        triple = {pid: P[pid] for pid in P}
        alltrip = set(triple.values())
        for t in ("strict", "translated"):
            ok = lambda pid: tier[pid] == "strict" or (t == "translated" and tier[pid] == "translated")
            trip_in = {triple[p] for p in P if ok(p)}
            calls = len(C)
            calls_in = sum(1 for pid, w in C if ok(pid))
            wsum = sum(w for _, w in C)
            win = sum(w for pid, w in C if ok(pid))
            off = Counter(why[pid][t] for pid, w in C if not ok(pid))
            top = ", ".join(f"`{k}` {v}" for k, v in off.most_common(6))
            weighted = f"{win:,} / {wsum:,} ({100 * win / wsum:.1f}%)" if fam == "vscode" else "-"
            out.append(f"| {fam} | {t} | {len(trip_in):,} / {len(alltrip):,} ({100 * len(trip_in) / max(1, len(alltrip)):.1f}%) "
                       f"| {calls_in:,} / {calls:,} ({100 * calls_in / max(1, calls):.1f}%) | {weighted} | {top} |")
    return "\n".join(out)


def main():
    cmd, wd, fams = sys.argv[1], sys.argv[2], sys.argv[3:]
    if cmd == "classify":
        for fam in fams:
            classify_family(wd, fam)
    elif cmd == "coverage":
        print(coverage(wd, fams))
    else:
        sys.exit("usage: classify.py {classify|coverage} WORKDIR FAM...")


if __name__ == "__main__":
    main()
