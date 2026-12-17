#!/usr/bin/env python3
"""Issue #48: copy of lab/10-generated-code/summarise.py (frozen, left
unedited).  Changes: this header; VMS is issue #48's four columns; and
pairs(), which adds the same-compiler table: vm_full.c time /
vm_full_tail.c time, run by run, on the same cells (short: per tier and
workload; cata: per pattern, over the cells where both stop at the retry
limit), median with the min-max.

Experiment #10, milestone 4 (T4 and S): speed ratios of the VM columns
to the C reference columns of the same interleaved series (run10.py
short/large/cata with E10_COLUMNS).  Stdlib only, run with -I.

  python3 -I summarise.py OUTDIR > ratios.md

OUTDIR holds run10.py's short.csv, large.csv and cata.csv of one series.

A ratio is a speed ratio: reference time / VM time (> 1: the VM is
faster), as experiment #11's tables (Oniguruma time / engine time).  It
is computed run by run, between cells of the same run of the series
(plan: "ratios are taken within the same interleaved series only"), and
reported as the median over the runs with the min-max over the runs.
  short   per (tier, workload): ns per call of the reference cell / ns
          per call of the VM cell, in the same run;
  large   per (tier, source, pattern): bytes/s of the VM / bytes/s of
          the reference, in the same run; the table gives, per (tier,
          source), the median over the patterns of each pattern's median
          ratio, with the range of those per-pattern medians;
  cata    per (family, pattern, n): seconds of the reference / seconds of
          the VM, in the same run; the table gives, per pattern, the
          median over the three families and every n whose outcome is the
          retry limit in both columns, with the range.
"""
import csv
import os
import statistics
import sys

REFS = ["noopt-switch", "noopt-threaded", "match-switch", "match-threaded"]  # decision L: noopt-switch first
VMS = ["full-gcc13", "full-tail-gcc13", "full-gcc15", "full-tail-gcc15"]
TIERS = ["strict", "translated"]
FAMS = ["jq", "php", "vscode", "longphp"]


def fmt(xs):
    if not xs:
        return "-"
    return f"×{statistics.median(xs):.2f} ({min(xs):.2f}-{max(xs):.2f})"


def load(d, name):
    p = os.path.join(d, name)
    return list(csv.DictReader(open(p))) if os.path.exists(p) else []


def short(d, out):
    rows = load(d, "short.csv")
    if not rows:
        return
    v = {}
    for r in rows:
        if r["rc"] == "0" and r["ns_per_call"]:
            v[(r["column"], r["tier"], r["family"], r["run"])] = float(r["ns_per_call"])
    runs = sorted({r["run"] for r in rows}, key=int)
    cols = [c for c in VMS if any(k[0] == c for k in v)]
    for ref in REFS:
        out.append(f"### Short subjects: speed ratio to `{ref}` (median over runs, min-max)\n")
        out.append("| Tier | Workload | " + " | ".join(cols) + " |")
        out.append("|---|---|" + "---:|" * len(cols))
        for t in TIERS:
            for f in FAMS:
                cells = []
                for c in cols:
                    xs = [v[(ref, t, f, n)] / v[(c, t, f, n)] for n in runs
                          if (ref, t, f, n) in v and (c, t, f, n) in v]
                    cells.append(fmt(xs))
                out.append(f"| {t} | {f} | " + " | ".join(cells) + " |")
        out.append("")
    # absolute VM ns per call, for reference
    out.append("### Short subjects: VM ns per call (median over runs)\n")
    out.append("| Tier | Workload | " + " | ".join(cols + REFS) + " |")
    out.append("|---|---|" + "---:|" * len(cols + REFS))
    for t in TIERS:
        for f in FAMS:
            cells = []
            for c in cols + REFS:
                xs = [v[(c, t, f, n)] for n in runs if (c, t, f, n) in v]
                cells.append(f"{statistics.median(xs):,.1f}" if xs else "-")
            out.append(f"| {t} | {f} | " + " | ".join(cells) + " |")
    out.append("")


def large(d, out):
    rows = load(d, "large.csv")
    if not rows:
        return
    v = {}
    for r in rows:
        if r["rc"] == "0" and r["bytes_per_sec"]:
            v[(r["column"], r["tier"], r["source"], r["pid"], r["run"])] = float(r["bytes_per_sec"])
    runs = sorted({r["run"] for r in rows}, key=int)
    pats = sorted({(r["tier"], r["source"], r["pid"]) for r in rows})
    cols = [c for c in VMS if any(k[0] == c for k in v)]
    for ref in REFS:
        out.append(f"### Large subjects (1 MiB, find-all): speed ratio to `{ref}`, median over the patterns of each pattern's median ratio (range of the per-pattern medians)\n")
        out.append("| Tier | Source | " + " | ".join(cols) + " |")
        out.append("|---|---|" + "---:|" * len(cols))
        for t in TIERS:
            for s in ["log", "src"]:
                cells = []
                for c in cols:
                    per = []
                    for (tt, ss, pid) in pats:
                        if (tt, ss) != (t, s):
                            continue
                        xs = [v[(c, t, s, pid, n)] / v[(ref, t, s, pid, n)] for n in runs
                              if (c, t, s, pid, n) in v and (ref, t, s, pid, n) in v]
                        if xs:
                            per.append(statistics.median(xs))
                    cells.append(f"×{statistics.median(per):.2f} ({min(per):.2f}-{max(per):.2f})" if per else "-")
                out.append(f"| {t} | {s} | " + " | ".join(cells) + " |")
        out.append("")
    out.append("### Large subjects: MB/s, median over the patterns of each pattern's median (range)\n")
    out.append("| Tier | Source | " + " | ".join(cols + REFS) + " |")
    out.append("|---|---|" + "---:|" * len(cols + REFS))
    for t in TIERS:
        for s in ["log", "src"]:
            cells = []
            for c in cols + REFS:
                per = []
                for (tt, ss, pid) in pats:
                    if (tt, ss) != (t, s):
                        continue
                    xs = [v[(c, t, s, pid, n)] / 1e6 for n in runs if (c, t, s, pid, n) in v]
                    if xs:
                        per.append(statistics.median(xs))
                cells.append(f"{statistics.median(per):,.2f} ({min(per):,.2f}-{max(per):,.2f})" if per else "-")
            out.append(f"| {t} | {s} | " + " | ".join(cells) + " |")
    out.append("")
    # match counts: equal across every column, every run
    bad = []
    for (t, s, pid) in pats:
        ms = {(r["matches"], r["err"]) for r in rows
              if (r["tier"], r["source"], r["pid"]) == (t, s, pid) and r["rc"] == "0"}
        if len(ms) != 1:
            bad.append(f"{t}/{s}/{pid}: {sorted(ms)}")
    out.append(f"Match counts and errors equal across every column and run for "
               f"{len(pats) - len(bad)} of {len(pats)} (tier, source, pattern) rows" +
               (": differing " + "; ".join(bad) if bad else "") + ".\n")


def cata(d, out):
    rows = load(d, "cata.csv")
    if not rows:
        return
    v, oc = {}, {}
    for r in rows:
        k = (r["column"], r["family"], r["pattern"], r["len"], r["run"])
        if r["sec"]:
            v[k] = float(r["sec"])
        oc[k] = r["outcome"]
    runs = sorted({r["run"] for r in rows}, key=int)
    keys = sorted({(r["family"], r["pattern"], r["len"]) for r in rows})
    cols = [c for c in VMS if any(k[0] == c for k in v)]
    outcomes = {}
    for k in oc:
        outcomes.setdefault((k[0], k[2], k[3]), set()).add(oc[k])
    out.append("### Catastrophic analogues (strict tier): outcomes per column (all families and runs)\n")
    out.append("| Pattern | n | " + " | ".join(cols + REFS) + " |")
    out.append("|---|---:|" + "---|" * len(cols + REFS))
    for pat in sorted({k[1] for k in keys}):
        for n in sorted({k[2] for k in keys}, key=int):
            cells = ["/".join(sorted(outcomes.get((c, pat, n), {"-"}))) for c in cols + REFS]
            out.append(f"| `{pat.replace('|', chr(92) + '|')}` | {n} | " + " | ".join(cells) + " |")
    out.append("")
    for ref in REFS:
        out.append(f"### Catastrophic analogues: speed ratio to `{ref}` on the cells where both stop at the retry limit (median over families, n and runs; min-max)\n")
        out.append("| Pattern | " + " | ".join(cols) + " |")
        out.append("|---|" + "---:|" * len(cols))
        for pat in sorted({k[1] for k in keys}):
            cells = []
            for c in cols:
                xs = []
                for (f, p, n) in keys:
                    if p != pat:
                        continue
                    for r in runs:
                        a, b = (ref, f, p, n, r), (c, f, p, n, r)
                        if a in v and b in v and oc.get(a) == "limit" and oc.get(b) == "limit":
                            xs.append(v[a] / v[b])
                cells.append(fmt(xs))
            out.append(f"| `{pat.replace('|', chr(92) + '|')}` | " + " | ".join(cells) + " |")
        out.append("")


def pairs(d, out):
    """vm_full.c time / vm_full_tail.c time, same compiler, same cells."""
    out.append("### Tail calls against `switch` on the full VM, same compiler: vm_full.c time / vm_full_tail.c time (> 1: tail calls faster)\n")
    out.append("| Series | Cells | GCC 13.3 | GCC 15.2 |")
    out.append("|---|---|---:|---:|")
    rows = load(d, "short.csv")
    if rows:
        v = {(r["column"], r["tier"], r["family"], r["run"]): float(r["ns_per_call"])
             for r in rows if r["rc"] == "0" and r["ns_per_call"]}
        for t in TIERS:
            for fam in FAMS:
                cells = []
                for sw, tl in (("full-gcc13", "full-tail-gcc13"), ("full-gcc15", "full-tail-gcc15")):
                    xs = [v[(sw, t, fam, r)] / v[(tl, t, fam, r)] for (c, tt, f, r) in v
                          if c == sw and tt == t and f == fam and (tl, t, fam, r) in v]
                    cells.append(fmt(xs))
                out.append(f"| short | {t} {fam} | " + " | ".join(cells) + " |")
    rows = load(d, "cata.csv")
    if rows:
        v, oc = {}, {}
        for r in rows:
            k = (r["column"], r["family"], r["pattern"], r["len"], r["run"])
            if r["sec"]:
                v[k] = float(r["sec"])
            oc[k] = r["outcome"]
        for pat in sorted({r["pattern"] for r in rows}):
            cells = []
            for sw, tl in (("full-gcc13", "full-tail-gcc13"), ("full-gcc15", "full-tail-gcc15")):
                xs = []
                for k in v:
                    if k[0] == sw and k[2] == pat:
                        k2 = (tl,) + k[1:]
                        if k2 in v and oc.get(k) == "limit" and oc.get(k2) == "limit":
                            xs.append(v[k] / v[k2])
                cells.append(fmt(xs))
            out.append(f"| cata | `{pat.replace('|', chr(92) + '|')}` (limit cells) | " + " | ".join(cells) + " |")
    out.append("")


def main():
    d = sys.argv[1]
    out = []
    short(d, out)
    large(d, out)
    cata(d, out)
    pairs(d, out)
    print("\n".join(out))


if __name__ == "__main__":
    main()
