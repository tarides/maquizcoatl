#!/usr/bin/env python3
"""Issue #46, step 7: one timing row (decision C).  A copy of the
catastrophic-analogue series of lab/10-generated-code/run10.py (frozen,
left unedited) and of the cata() ratios of summarise.py, limited to the
pattern (?:a|aa)+(?:b|c) (plans/10-tail-call-dispatch.md, step 7).
Stdlib only, run with -I.

  T46_EXP=<exp> T46_EXP10=<exp10> T46_CPUS=<cpus> T46_TIMED=<cpu> \
    python3 -I run_tail.py build OUT        the four VM binaries
  ... run_tail.py cata OUT [RUNS]           the interleaved series (10 runs)
  ... run_tail.py summary OUT               Markdown tables
  ... run_tail.py slicecheck OUT            the row's pids and their opcodes

Changes from run10.py:
  - CATA_PATTERNS is the one pattern; CATA_FAMILIES and prepare's pid
    numbering (both patterns, ALL_PATTERNS) are unchanged, and the
    bytecode is milestone 2's (<exp10>/out/m2/work/cata/strict/cata.code);
  - VMCOLUMNS are the four builds below, linked with driver/vmtime_slice.c;
    the C references are experiment #10's cref-noopt-switch and
    cref-noopt-threaded binaries (<exp10>/bin), unchanged;
  - output goes to OUT; shuffle (seed = run), 60 s timeout, warm-up-free
    single search per cell, conditions logging and the cap rule are as in
    run10.py.
The VM builds keep the compiler fixed per pair: the driver is always GCC
13.3 at -O3 -DNDEBUG (as milestone 4's vm/m4.sh), and only the VM object's
compiler changes.
"""
import csv
import os
import random
import re
import statistics
import subprocess
import sys
import time

EXP = os.environ["T46_EXP"]
EXP10 = os.environ["T46_EXP10"]
LAB = os.path.join(EXP, "repo", "lab", "10-tail-call-dispatch")
LAB10 = os.path.join(EXP, "repo", "lab", "10-generated-code")
BIN10 = os.path.join(EXP10, "bin")
CATA = os.path.join(EXP10, "out", "m2", "work", "cata")
BUILDSET = ["taskset", "-c", os.environ.get("T46_CPUS", "")]
TIMED = ["taskset", "-c", os.environ.get("T46_TIMED", "")]
COLUMNS = {  # C references: column -> (binary, mode), as run10.py
    "noopt-threaded": ("cref-noopt-threaded", "search"),
    "noopt-switch": ("cref-noopt-switch", "search"),
}
ALL_PATTERNS = ["(a|aa)+(b|c)", "(?:a|aa)+(?:b|c)"]   # prepare's numbering
CATA_PATTERNS = ["(?:a|aa)+(?:b|c)"]
CATA_FAMILIES = [("jq", 2, 256), ("php", 1, 12), ("vscode", 0, 256)]
CATA_LENGTHS = [16 << k for k in range(9)]   # 16 .. 4096
VMCOLUMNS = {  # column -> (VM source, compiler of the VM object)
    "vm-slice-gcc13": ("vm.c", "gcc"),
    "vm-tail-gcc13": ("vm_tail.c", "gcc"),
    "vm-slice-gcc15": ("vm.c", "gcc-15"),
    "vm-tail-gcc15": ("vm_tail.c", "gcc-15"),
}
SELECTED = list(VMCOLUMNS) + list(COLUMNS)
OUT = None


def run(argv, prefix=BUILDSET, timeout=None):
    full = prefix + (["timeout", str(timeout)] if timeout else []) + [str(a) for a in argv]
    return subprocess.run(full, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)


def parse_kv(line):
    return dict(f.split("=", 1) for f in line.split() if "=" in f)


def others_running():
    """Other experiments running on the host, by experiment number only."""
    try:
        ps = subprocess.run(["ps", "-eo", "args"], capture_output=True, text=True).stdout
    except Exception:
        return "?"
    found = set()
    for m in re.finditer(r"exp/(\d\d)-", ps):
        if m.group(1) != "10":
            found.add(int(m.group(1)))
    return ",".join(f"#{n}" for n in sorted(found)) or "none-detected"


def conditions(tag):
    la = open("/proc/loadavg").read().split()[:3]
    cpu = os.environ.get("T46_TIMED", "0")
    try:
        gov = open(f"/sys/devices/system/cpu/cpu{cpu}/cpufreq/scaling_governor").read().strip()
    except OSError:
        gov = "?"
    return {"tag": tag, "time": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            "load1": la[0], "load5": la[1], "load15": la[2], "timed_cpu_governor": gov,
            "others": others_running()}


def log_conditions(d, tag):
    c = conditions(tag)
    path = os.path.join(d, "conditions.csv")
    new = not os.path.exists(path)
    with open(path, "a", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(c))
        if new:
            w.writeheader()
        w.writerow(c)
    print("conditions", c, flush=True)


def build(d):
    """The four VM binaries in OUT/bin (driver: GCC 13.3 -O3 -DNDEBUG)."""
    b = os.path.join(d, "bin")
    os.makedirs(b, exist_ok=True)
    up = os.path.join(EXP10, "repo", "upstream", "src")
    onig = os.path.join(EXP10, "build", "onig-threaded", "libonig.a")
    inc = ["-I" + up, "-I" + os.path.join(LAB10, "vm"), "-I" + os.path.join(LAB, "probe")]
    srcs = {"vm.c": os.path.join(LAB10, "vm", "vm.c"), "vm_tail.c": os.path.join(LAB, "vm", "vm_tail.c")}
    log = []
    for col, (src, cc) in VMCOLUMNS.items():
        obj = os.path.join(b, f"vm-{col}.o")
        r1 = run([cc, "-std=gnu11", "-O3", "-DNDEBUG", "-Wno-unused-parameter"] + inc +
                 ["-c", srcs[src], "-o", obj])
        r2 = run(["gcc", "-O3", "-DNDEBUG"] + inc + ["-o", os.path.join(b, f"vmtime-{col}"),
                 os.path.join(LAB, "driver", "vmtime_slice.c"), obj, onig])
        log.append(f"{col}: {cc} -O3 -DNDEBUG -c {src} (exit {r1.returncode}); link exit {r2.returncode}")
        if r1.returncode or r2.returncode:
            sys.exit(r1.stderr + r2.stderr)
    v = run(["gcc-15", "--version"]).stdout.splitlines()[0]
    log.append(f"gcc-15: {v}; gcc: {run(['gcc', '--version']).stdout.splitlines()[0]}")
    s = run(["sha256sum", srcs["vm.c"], srcs["vm_tail.c"]]).stdout
    log += [l.split()[0] + "  " + os.path.basename(l.split()[1]) for l in s.splitlines()]
    open(os.path.join(d, "build.txt"), "w").write("\n".join(log) + "\n")
    print("\n".join(log))


def cata_strict():
    """(family, syntax, options, pattern) rows whose bytecode is in the
    strict tier, with their pid in prepare's numbering."""
    tier = {}
    for l in list(open(os.path.join(CATA, "cata.coverage.tsv")))[1:]:
        f = l.rstrip("\n").split("\t")
        tier[int(f[0])] = f[4]
    rows, i = [], 0
    for fam, syn, opt in CATA_FAMILIES:
        for p in ALL_PATTERNS:
            if p in CATA_PATTERNS and tier[i] == "strict":
                rows.append((fam, syn, opt, p, i))
            i += 1
    return rows


def cata_cells():
    return [(c, fam, p, n) for c in SELECTED for (fam, _, _, p, _) in cata_strict() for n in CATA_LENGTHS]


def run_cata(col, fam, pat, n):
    _, syn, opt, _, pid = next(r for r in cata_strict() if r[0] == fam and r[3] == pat)
    t0 = time.time()
    if col in VMCOLUMNS:
        code = os.path.join(CATA, "strict", "cata.code")
        argv = [os.path.join(OUT, "bin", f"vmtime-{col}"), "cata", code, pid, n]
    else:
        b, mode = COLUMNS[col]
        argv = [os.path.join(BIN10, b), "cata", syn, opt, pat.encode().hex(), n, mode]
    r = run(argv, prefix=TIMED, timeout=60)
    if r.returncode == 124:
        kv = {"outcome": "cap", "sec": "60"}
    else:
        kv = parse_kv(r.stdout.strip()) if r.returncode == 0 else {}
    return kv, r.returncode, time.time() - t0


def series(kind, runs, cells, fn, keys, extra_cols, prefilter=None):
    d = OUT
    path = os.path.join(d, f"{kind}.csv")
    cols = ["run", "seed", "order"] + extra_cols + ["rc", "wall"] + keys
    new = not os.path.exists(path)
    f = open(path, "a", newline="")
    w = csv.writer(f)
    if new:
        w.writerow(cols)
    log_conditions(d, f"{kind}-start")
    capped = set()
    for r in range(1, runs + 1):
        order = list(cells)
        random.Random(r).shuffle(order)
        for i, cell in enumerate(order):
            if prefilter and not prefilter(cell, capped):
                continue
            kv, rc, wall = fn(*cell)
            if kind == "cata" and kv.get("outcome") == "cap":
                capped.add(cell)
            w.writerow([r, r, i] + list(cell) + [rc, f"{wall:.3f}"] + [kv.get(k, "") for k in keys])
            f.flush()
        log_conditions(d, f"{kind}-run{r}")
    log_conditions(d, f"{kind}-end")
    f.close()


def slicecheck(d):
    """Step 7's slice check: the opcodes of each of the row's pids in
    cata.code; the row needs them all in 0, 1, 2, 3, 9."""
    ops, k = {}, None
    for line in open(os.path.join(CATA, "strict", "cata.code")):
        f = line.split()
        if f and f[0] == "K":
            k = int(f[1]); ops[k] = []
        elif f and f[0] == "O" and k is not None:
            ops[k].append(int(f[1]))
    out = []
    for (fam, syn, opt, pat, pid) in cata_strict():
        o = ops.get(pid, [])
        ok = all(x in (0, 1, 2, 3, 9) for x in o)
        out.append(f"{fam} pid={pid} pattern={pat} opcodes={' '.join(map(str, o))} in_slice={ok}")
    open(os.path.join(d, "slicecheck.txt"), "w").write("\n".join(out) + "\n")
    print("\n".join(out))


def fmt(xs):
    if not xs:
        return "-"
    return f"×{statistics.median(xs):.2f} ({min(xs):.2f}-{max(xs):.2f})"


def summary(d):
    rows = list(csv.DictReader(open(os.path.join(d, "cata.csv"))))
    out = []
    # run10.py's table: seconds, median of runs, and outcomes
    out.append("### Catastrophic analogue (strict tier), seconds (median of runs) and outcome\n")
    out.append("| Family (syntax, options) | n | " + " | ".join(SELECTED) + " |")
    out.append("|---|---:|" + "---|" * len(SELECTED))
    for (fam, syn, opt, pat, _) in cata_strict():
        for n in CATA_LENGTHS:
            cells = []
            for col in SELECTED:
                rs = [r for r in rows if r["column"] == col and r["family"] == fam
                      and r["pattern"] == pat and int(r["len"]) == n]
                xs = [float(r["sec"]) for r in rs if r["sec"]]
                oc = sorted({r["outcome"] for r in rs})
                cells.append(f"{statistics.median(xs):.6f} {'/'.join(oc)}" if xs else "-")
            out.append(f"| {fam} ({syn}, {opt}) | {n} | " + " | ".join(cells) + " |")
    out.append("")
    # summarise.py's cata(): reference time / VM time, run by run, on the
    # cells where both stop at the retry limit; median over families, n
    # and runs, with the min-max
    v, oc = {}, {}
    for r in rows:
        k = (r["column"], r["family"], r["pattern"], r["len"], r["run"])
        if r["sec"]:
            v[k] = float(r["sec"])
        oc[k] = r["outcome"]
    runs = sorted({r["run"] for r in rows}, key=int)
    keys = sorted({(r["family"], r["pattern"], r["len"]) for r in rows})

    def ratio(ref, col):
        xs = []
        for (f, p, n) in keys:
            for r in runs:
                a, b = (ref, f, p, n, r), (col, f, p, n, r)
                if a in v and b in v and oc.get(a) == "limit" and oc.get(b) == "limit":
                    xs.append(v[a] / v[b])
        return xs

    for ref in COLUMNS:
        out.append(f"### Speed ratio to `{ref}` where both stop at the retry limit (median over families, n and runs; min-max)\n")
        out.append("| " + " | ".join(VMCOLUMNS) + " |")
        out.append("|" + "---:|" * len(VMCOLUMNS))
        out.append("| " + " | ".join(fmt(ratio(ref, c)) for c in VMCOLUMNS) + " |")
        out.append("")
    out.append("### Tail calls against `switch`, same compiler: vm.c time / vm_tail.c time (same cells and runs)\n")
    out.append("| GCC 13.3 | GCC 15.2 |")
    out.append("|---:|---:|")
    out.append(f"| {fmt(ratio('vm-slice-gcc13', 'vm-tail-gcc13'))} | {fmt(ratio('vm-slice-gcc15', 'vm-tail-gcc15'))} |")
    out.append("")
    print("\n".join(out))


def main():
    global OUT
    what, OUT = sys.argv[1], sys.argv[2]
    os.makedirs(OUT, exist_ok=True)
    runs = int(sys.argv[3]) if len(sys.argv) > 3 else 10
    if what == "build":
        build(OUT)
    elif what == "cata":
        def pre(cell, capped):
            c, fam, pat, n = cell
            return not any(x[0] == c and x[1] == fam and x[2] == pat and x[3] < n for x in capped)
        series("cata", runs, cata_cells(), run_cata, ["n", "result", "outcome", "sec"],
               ["column", "family", "pattern", "len"], prefilter=pre)
    elif what == "summary":
        summary(OUT)
    elif what == "slicecheck":
        slicecheck(OUT)
    else:
        sys.exit("unknown command")


if __name__ == "__main__":
    main()
