#!/usr/bin/env python3
"""Experiment #10, P4a: probe triples for the full VM design's paths that
the workloads do not reach (vm/DESIGN.md 6.5).  The tiers of experiment
#1's workloads contain no EMPTY_START/EMPTY_END and no limit case, so the
agreement check on them says nothing about those paths.  This writes a
work file in experiment #12's format (P S C lines) for family `probe`:

  empty checks   non-capturing loops whose body can match empty (the
                 compiler emits OP_EMPTY_CHECK_START/END; a capture inside
                 gives the _MEMST variant, out of both tiers)
  captures       groups set in a failed branch, restored by backtracking,
                 kept across iterations, unset
  limits         experiment #11's catastrophic analogues on a^n, which hit
                 the 10,000,000 retry limit from n = 32 (milestone 1)
  multibyte      search steps over UTF-8 characters

Every pattern runs on every subject as a forward search from 0, a
forward search from 1, a backward search from the end, and a match at 0
(cref.c's kinds 0 and 1); the catastrophic patterns only as a forward
search.  Patterns are compiled by dumpc and classified like any other;
those outside both tiers are reported by classify.py and not run.
Stdlib only, run with -I.

  python3 -I p4a_probes.py OUTDIR   -> OUTDIR/probe.all.work
"""
import os
import sys

ONIGURUMA, PERL_NG = 0, 2
CAPTURE_GROUP = 256

EMPTY = [
    "(?:a?)*b", "(?:a*)*b", "(?:a|)*b", "(?:|a)*b", "(?:a?)+b",
    "((?:a?)*)b", "(?:a?b?)*c", "(?:(?:a?)*x)*y", "(?:a?)*?b",
    "(?:a??)*b", "x(?:a?)*", "(?:a?)*", "(?:b?a?)*(c)",
]
CAPTURES = [
    "(a)|b", "(?:(a)|b)*", "(a|ab)(c|bcd)(d*)", "(a*)(b)?",
    "(?:(a)|(b))+", "((a)|b)+", "(a)(?:x|(b))", "(?:(a)b|ac)",
    "(a)b|(a)c", "x(a+)y|x(a+)z", "(a)*", "(a)*b", "(?:(a)(b)|(a)c)+d",
    "(ab|a)(bc|c)", "((a)(b))?c",
]
MULTIBYTE = ["é(a)", "(é|a)+b", "(?:é?)*a"]
SUBJECTS = [
    "", "a", "b", "ab", "aab", "aaab", "c", "abc", "abcd", "aabb",
    "xay", "xaay xaaz", "ac", "bab", "abab", "aaaa", "xxaxxyy", "aaabbc",
    "abacad", "ééa", "aéb", "xy", "xaxy", "bcbc", "acd", "abbcd",
]
CATA = ["(a|aa)+(b|c)", "(?:a|aa)+(?:b|c)"]
CATA_N = [16, 24, 32]


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    pats = []                                   # (syntax, options, pattern, cata)
    for p in EMPTY + CAPTURES + MULTIBYTE:
        pats.append((ONIGURUMA, 0, p, False))
    for p in EMPTY + CAPTURES:
        pats.append((PERL_NG, CAPTURE_GROUP, p, False))
    for p in CATA:
        pats.append((ONIGURUMA, 0, p, True))
    subj = list(SUBJECTS) + ["a" * n for n in CATA_N]
    lines, cid = [], 0
    for pid, (syn, opt, p, _) in enumerate(pats):
        lines.append(f"P {pid} {syn} {opt} 10000000 0 {p.encode().hex()}")
    for sid, s in enumerate(subj):
        lines.append(f"S {sid} {s.encode().hex()}")
    for pid, (_, _, _, cata) in enumerate(pats):
        sids = range(len(SUBJECTS), len(subj)) if cata else range(len(SUBJECTS))
        for sid in sids:
            n = len(subj[sid].encode())
            calls = [(0, 0, n)] if cata else [(0, 0, n), (0, 1, n), (0, n, 0), (1, 0, n)]
            for kind, start, rng in calls:
                if start > n:
                    continue
                lines.append(f"C {cid} {pid} {sid} {kind} {start} {rng} 0 1")
                cid += 1
    with open(os.path.join(out, "probe.all.work"), "w") as f:
        f.write("\n".join(lines) + "\n")
    print(f"patterns={len(pats)} subjects={len(subj)} calls={cid}")


main()
