#!/usr/bin/env python3
"""Issue #48: copy of lab/10-generated-code/run10.py (frozen, left
unedited) for the full-VM tail-call columns.  Changes, and nothing else:
this header; VMCOLUMNS maps the four columns of issue #48 to binaries in
T48_BIN; out_dir writes under T48_OUT (whose RUNID/work is a symlink to
experiment #10's out/m4/work, milestone 4's inputs).  EXP stays
experiment #10's directory, for the C reference binaries.

Experiment #10, milestone 1 (plan steps 3-6) on the bench host.
Adapted from experiment #12's run.py (lab/12-ffi-vs-native/run.py).
Stdlib only, run with -I.

  EXP=<exp> E10_CPUS=<cpus> E10_TIMED=<cpu> python3 -I run10.py prepare RUNID
  ... run10.py agree RUNID
  ... run10.py short RUNID [RUNS]      short subjects, both tiers
  ... run10.py large RUNID [RUNS]      1 MiB subjects, both tiers
  ... run10.py cata RUNID [RUNS]       catastrophic analogues, strict tier
  ... run10.py overhead RUNID [RUNS]   per-call cost of onig_match_with_param
  ... run10.py summary RUNID           tables (stdout, Markdown)

Milestone 4 (T4) adds the VM columns, timed by driver/vmtime.c linked
with each VM object (vm/m4.sh build).  E10_COLUMNS (comma-separated)
selects the columns of a series and of its summary; without it, the
six C columns of milestone 1 run, as before.  The VM columns read the
bytecode next to each work file (<tier>/<fam>.code, <tier>/large.code
made by vm/m4.sh largecode, cata/strict/cata.code).

Untimed jobs run under taskset -c E10_CPUS (one idle L3 complex, at most
4 in parallel); timed processes run one at a time under taskset -c
E10_TIMED (one core of that complex), each cell with an untimed warm-up
pass. Output goes to <exp>/out/RUNID/ and never contains absolute paths
or host names.

C reference columns (plan step 6, decisions B and B'):
  match-threaded, match-switch   onig_match_with_param at each start
                                 position, onig-threaded / onig-switch
  noopt-threaded, noopt-switch   onig_search_with_param on the builds
                                 without the optimiser
  whole-threaded, whole-switch   onig_search_with_param on the optimising
                                 builds: "whole search, not comparable"
"""
import csv
import os
import random
import re
import statistics
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

EXP = os.environ["EXP"]
BIN = os.path.join(EXP, "bin")
REPO = os.path.join(EXP, "repo")
LAB = os.path.join(REPO, "lab", "10-generated-code")
LAB12 = os.path.join(REPO, "lab", "12-ffi-vs-native")
DATA = os.path.join(REPO, "experiments", "01-pattern-inventory", "workloads", "data")
SUBJ = os.path.join(EXP, "subjects")
BUILDSET = ["taskset", "-c", os.environ.get("E10_CPUS", "")]
TIMED = ["taskset", "-c", os.environ.get("E10_TIMED", "")]
FAMILIES = ["jq", "php", "vscode", "longphp"]
TIERS = ["strict", "translated"]
COLUMNS = {  # column -> (binary, mode)
    "match-threaded": ("cref-threaded", "match"),
    "match-switch": ("cref-switch", "match"),
    "noopt-threaded": ("cref-noopt-threaded", "search"),
    "noopt-switch": ("cref-noopt-switch", "search"),
    "whole-threaded": ("cref-threaded", "search"),
    "whole-switch": ("cref-switch", "search"),
}
# catastrophic analogues (plan step 5), one per family's syntax and
# options as experiment #11's worst.sh (jq PERL_NG 256, php RUBY 12,
# vscode ONIGURUMA 256); strict tier only
CATA_PATTERNS = ["(a|aa)+(b|c)", "(?:a|aa)+(?:b|c)"]
CATA_FAMILIES = [("jq", 2, 256), ("php", 1, 12), ("vscode", 0, 256)]
CATA_LENGTHS = [16 << k for k in range(9)]   # 16 .. 4096
NPAT = 16
# milestone 4: the VM columns (binary built by vm/m4.sh build)
T48_BIN = os.environ["T48_BIN"]
VMCOLUMNS = {  # issue #48: absolute paths, so os.path.join(BIN, ...) keeps them
    "full-gcc13": os.path.join(T48_BIN, "vmtime-full-gcc13"),            # vm_full.c, GCC 13.3
    "full-tail-gcc13": os.path.join(T48_BIN, "vmtime-full-tail-gcc13"),  # vm_full_tail.c, GCC 13.3
    "full-gcc15": os.path.join(T48_BIN, "vmtime-full-gcc15"),            # vm_full.c, GCC 15.2
    "full-tail-gcc15": os.path.join(T48_BIN, "vmtime-full-tail-gcc15"),  # vm_full_tail.c, GCC 15.2, musttail
}
SELECTED = [c for c in os.environ.get("E10_COLUMNS", ",".join(COLUMNS)).split(",") if c]
for _c in SELECTED:
    assert _c in COLUMNS or _c in VMCOLUMNS, f"unknown column {_c}"


def out_dir(runid):
    d = os.path.join(os.environ["T48_OUT"], runid)
    os.makedirs(d, exist_ok=True)
    return d


def run(argv, prefix=BUILDSET, timeout=None, stdout=None):
    full = prefix + (["timeout", str(timeout)] if timeout else []) + [str(a) for a in argv]
    return subprocess.run(full, stdout=stdout or subprocess.PIPE, stderr=subprocess.PIPE, text=True)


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
    cpu = os.environ.get("E10_TIMED", "0")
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


# ---------------------------------------------------------------- prepare

def prepare(d):
    wd = os.path.join(d, "work")
    os.makedirs(wd, exist_ok=True)
    py = ["python3", "-I"]
    r = run(py + [os.path.join(LAB12, "prep.py"), DATA, wd])
    assert r.returncode == 0, r.stderr
    for fam in FAMILIES:
        dd = os.path.join(wd, "dump", fam)
        os.makedirs(dd, exist_ok=True)
        r = run([os.path.join(BIN, "dumpc"), f"{wd}/{fam}.all.work", dd])
        assert r.returncode == 0, r.stderr
    cl = os.path.join(LAB, "classify", "classify.py")
    r = run(py + [cl, "classify", wd] + FAMILIES)
    assert r.returncode == 0, r.stderr
    with open(os.path.join(d, "coverage.md"), "w") as f:
        r = run(py + [cl, "coverage", wd] + FAMILIES, stdout=f)
    assert r.returncode == 0, r.stderr
    # catastrophic analogues: classify them like any pattern
    cw = os.path.join(wd, "cata")
    os.makedirs(os.path.join(cw, "dump", "cata"), exist_ok=True)
    with open(os.path.join(cw, "cata.all.work"), "w") as f:
        i = 0
        for fam, syn, opt in CATA_FAMILIES:
            for p in CATA_PATTERNS:
                f.write(f"P {i} {syn} {opt} 10000000 0 {p.encode().hex()}\n")
                i += 1
    r = run([os.path.join(BIN, "dumpc"), f"{cw}/cata.all.work", os.path.join(cw, "dump", "cata")])
    assert r.returncode == 0, r.stderr
    r = run(py + [cl, "classify", cw, "cata"])
    assert r.returncode == 0, r.stderr
    # large-subject patterns, per tier (pick_large.py unchanged): every
    # candidate is classified in the tier, so largeok marks it "valid";
    # no pattern of either tier can be anchored (begin-buf and begin-line
    # are outside both tiers)
    for t in TIERS:
        td = os.path.join(wd, t)
        r = run(py + [os.path.join(LAB12, "pick_large.py"), "cand", td])
        assert r.returncode == 0, r.stderr
        gids = [l.split()[0] for l in open(os.path.join(td, "cand.meta"))]
        for src in ["log", "src"]:
            with open(os.path.join(td, f"largeok.{src}"), "w") as f:
                for g in gids:
                    f.write(f"{g} valid\n")
        r = run(py + [os.path.join(LAB12, "pick_large.py"), "pick", td, str(NPAT)])
        assert r.returncode == 0, r.stderr
    print("prepared", d)


# ---------------------------------------------------------------- agree

def ccmd(col, sub, *args):
    b, mode = COLUMNS[col]
    argv = [os.path.join(BIN, b), sub] + [str(a) for a in args]
    # mode goes where each subcommand expects it
    if sub == "agree":
        argv.append(mode)
    elif sub == "time":
        argv.insert(3, mode)
    return argv


def agree(d):
    wd = os.path.join(d, "work")
    ag = os.path.join(d, "agree")
    os.makedirs(ag, exist_ok=True)
    jobs = [(t, fam, col) for t in TIERS for fam in FAMILIES for col in COLUMNS]

    def one(j):
        t, fam, col = j
        with open(os.path.join(ag, f"{t}.{fam}.{col}"), "w") as f:
            r = run(ccmd(col, "agree", f"{wd}/{t}/{fam}.work"), stdout=f)
        return r.returncode
    with ThreadPoolExecutor(4) as ex:
        rcs = list(ex.map(one, jobs))
    assert all(rc == 0 for rc in rcs), rcs
    lines = ["| Tier | Workload | Calls | Columns equal to whole-threaded | Search result vs experiment #1 expected |",
             "|---|---|---:|---|---|"]
    for t in TIERS:
        for fam in FAMILIES:
            ref = open(os.path.join(ag, f"{t}.{fam}.whole-threaded")).read().splitlines()
            eq = []
            for col in COLUMNS:
                other = open(os.path.join(ag, f"{t}.{fam}.{col}")).read().splitlines()
                diff = sum(1 for a, b in zip(ref, other) if a != b) + abs(len(ref) - len(other))
                eq.append(f"{col} {'=' if diff == 0 else f'{diff} differ'}")
            exp = expected_diff(wd, fam, ref)
            lines.append(f"| {t} | {fam} | {len(ref):,} | {'; '.join(eq)} | {exp} |")
    with open(os.path.join(d, "agree.md"), "w") as f:
        f.write("\n".join(lines) + "\n")
    print("\n".join(lines))


def expected_diff(wd, fam, ref):
    """Compare the search column with experiment #1's recorded result
    (jq, PHP, long PHP: result and match span; VS Code's recorded results
    are per regset scan, which a tier's subset of scanner members cannot
    reproduce: not compared)."""
    if fam == "vscode":
        return "not compared (regset scans)"
    exp = {}
    for l in open(os.path.join(wd, f"{fam}.expected.tsv")):
        cid, res, b, e = l.split("\t")
        exp[cid] = (int(res), int(b), int(e))
    bad = []
    for l in ref:
        f = l.split()
        cid, r = f[0], int(f[1])
        b, e = (int(f[3]), int(f[4])) if r >= 0 else (-1, -1)
        er, eb, ee = exp[cid]
        if r != er or (r >= 0 and (b, e) != (eb, ee)):
            bad.append(f"cid {cid}: C {r} [{b},{e}) recorded {er} [{eb},{ee})")
    return "all equal" if not bad else f"{len(bad)} differ: " + "; ".join(bad)


# ---------------------------------------------------------------- cells

EXP_OUT = None


def short_cells():
    return [(c, t, f) for c in SELECTED for t in TIERS for f in FAMILIES]


def run_short(col, tier, fam, minsec=0.5):
    wd = os.path.join(EXP_OUT, "work", tier)
    t0 = time.time()
    if col in VMCOLUMNS:
        argv = [os.path.join(BIN, VMCOLUMNS[col]), "time", f"{wd}/{fam}.work", f"{wd}/{fam}.code", minsec]
    else:
        argv = ccmd(col, "time", f"{wd}/{fam}.work", minsec)
    r = run(argv, prefix=TIMED, timeout=300)
    kv = parse_kv(r.stdout.strip()) if r.returncode == 0 else {}
    return kv, r.returncode, time.time() - t0


def large_rows():
    rows = []
    for t in TIERS:
        for l in list(open(os.path.join(EXP_OUT, "work", t, "large.list")))[1:]:
            src, rank, pid, fam, calls, hx = l.split()
            rows.append((t, src, int(pid), int(rank)))
    return rows


def large_cells():
    return [(c, t, src, pid) for c in SELECTED for (t, src, pid, _) in large_rows()]


def run_large(col, tier, src, pid, minsec=0.0):
    wd = os.path.join(EXP_OUT, "work", tier)
    t0 = time.time()
    if col in VMCOLUMNS:
        argv = [os.path.join(BIN, VMCOLUMNS[col]), "scan", os.path.join(SUBJ, f"{src}-1m"),
                f"{wd}/large.work", f"{wd}/large.code", pid, minsec]
    else:
        b, mode = COLUMNS[col]
        argv = [os.path.join(BIN, b), "scan", os.path.join(SUBJ, f"{src}-1m"), f"{wd}/large.work",
                pid, mode, minsec]
    r = run(argv, prefix=TIMED, timeout=300)
    kv = parse_kv(r.stdout.strip()) if r.returncode == 0 else {}
    return kv, r.returncode, time.time() - t0


def cata_strict():
    """(family, syntax, options, pattern) rows whose bytecode is in the
    strict tier."""
    cw = os.path.join(EXP_OUT, "work", "cata")
    tier = {}
    for l in list(open(os.path.join(cw, "cata.coverage.tsv")))[1:]:
        f = l.rstrip("\n").split("\t")
        tier[int(f[0])] = f[4]
    rows, i = [], 0
    for fam, syn, opt in CATA_FAMILIES:
        for p in CATA_PATTERNS:
            if tier[i] == "strict":
                rows.append((fam, syn, opt, p))
            i += 1
    return rows


def cata_cells():
    return [(c, fam, p, n) for c in SELECTED for (fam, _, _, p) in cata_strict() for n in CATA_LENGTHS]


def run_cata(col, fam, pat, n):
    _, syn, opt, _ = next(r for r in cata_strict() if r[0] == fam and r[3] == pat)
    t0 = time.time()
    if col in VMCOLUMNS:
        # the analogue's pid in cata.all.work (prepare's numbering)
        pid = [(f, p) for f, _, _ in CATA_FAMILIES for p in CATA_PATTERNS].index((fam, pat))
        code = os.path.join(EXP_OUT, "work", "cata", "strict", "cata.code")
        argv = [os.path.join(BIN, VMCOLUMNS[col]), "cata", code, pid, n]
    else:
        b, mode = COLUMNS[col]
        argv = [os.path.join(BIN, b), "cata", syn, opt, pat.encode().hex(), n, mode]
    r = run(argv, prefix=TIMED, timeout=60)
    if r.returncode == 124:
        kv = {"outcome": "cap", "sec": "60"}
    else:
        kv = parse_kv(r.stdout.strip()) if r.returncode == 0 else {}
    return kv, r.returncode, time.time() - t0


def max_groups(tier):
    k = 0
    for fam in FAMILIES:
        for l in list(open(os.path.join(EXP_OUT, "work", f"{fam}.coverage.tsv")))[1:]:
            f = l.rstrip("\n").split("\t")
            if f[4] == "strict" or (tier == "translated" and f[4] == "translated"):
                k = max(k, int(f[3]))
    return k


def overhead_cells():
    return [(b, t) for b in ("threaded", "switch") for t in TIERS]


def run_overhead(build, tier):
    t0 = time.time()
    r = run([os.path.join(BIN, f"cref-{build}"), "overhead", max_groups(tier), 0.5],
            prefix=TIMED, timeout=60)
    kv = {}
    for line in r.stdout.splitlines():
        x = parse_kv(line)
        kv[f"{x['pattern']}_ns"] = x["ns_per_call"]
        kv[f"{x['pattern']}_groups"] = x["groups"]
    return kv, r.returncode, time.time() - t0


def series(kind, runs, cells, fn, keys, extra_cols, prefilter=None):
    d = EXP_OUT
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


# ---------------------------------------------------------------- summary

def q(xs, p):
    xs = sorted(xs)
    if len(xs) == 1:
        return xs[0]
    k = (len(xs) - 1) * p
    lo = int(k)
    return xs[lo] + (xs[min(lo + 1, len(xs) - 1)] - xs[lo]) * (k - lo)


def summary(d):
    out = []
    p = os.path.join(d, "short.csv")
    if os.path.exists(p):
        rows = list(csv.DictReader(open(p)))
        out.append("### Short subjects, ns per call (median of runs; min-max; IQR as % of median)\n")
        out.append("| Tier | Workload | Calls per pass | " + " | ".join(SELECTED) + " |")
        out.append("|---|---|---:|" + "---:|" * len(SELECTED))
        for t in TIERS:
            for fam in FAMILIES:
                cells, cpp = [], ""
                for col in SELECTED:
                    xs = [float(r["ns_per_call"]) for r in rows if r["column"] == col and r["tier"] == t
                          and r["family"] == fam and r["rc"] == "0" and r["ns_per_call"]]
                    cpp = next((r["calls_per_pass"] for r in rows if r["tier"] == t and r["family"] == fam), cpp)
                    if not xs:
                        cells.append("-")
                        continue
                    m = statistics.median(xs)
                    iqr = (q(xs, .75) - q(xs, .25)) / m * 100 if m else 0
                    cells.append(f"{m:,.1f} ({min(xs):,.1f}-{max(xs):,.1f}; {iqr:.1f}%) n={len(xs)}")
                out.append(f"| {t} | {fam} | {int(cpp):,} | " + " | ".join(cells) + " |")
        out.append("")
    p = os.path.join(d, "large.csv")
    if os.path.exists(p):
        rows = list(csv.DictReader(open(p)))
        out.append("### Large subjects (1 MiB), MB/s (median of runs; IQR as % of median); matches\n")
        out.append("| Tier | Source | Rank | pid | Matches | " + " | ".join(SELECTED) + " |")
        out.append("|---|---|---:|---:|---:|" + "---:|" * len(SELECTED))
        for (t, src, pid, rank) in large_rows():
            cells, mt = [], set()
            for col in SELECTED:
                rs = [r for r in rows if r["column"] == col and r["tier"] == t and r["source"] == src
                      and int(r["pid"]) == pid and r["rc"] == "0" and r["bytes_per_sec"]]
                xs = [float(r["bytes_per_sec"]) / 1e6 for r in rs]
                mt |= {(r["matches"], r["err"]) for r in rs}
                if not xs:
                    cells.append("-")
                    continue
                m = statistics.median(xs)
                iqr = (q(xs, .75) - q(xs, .25)) / m * 100 if m else 0
                cells.append(f"{m:,.2f} ({iqr:.1f}%)")
            mts = ", ".join(f"{a}" + (f" err {b}" if b != "0" else "") for a, b in sorted(mt))
            out.append(f"| {t} | {src} | {rank} | {pid} | {mts} | " + " | ".join(cells) + " |")
        out.append("")
    p = os.path.join(d, "cata.csv")
    if os.path.exists(p):
        rows = list(csv.DictReader(open(p)))
        out.append("### Catastrophic analogues (strict tier), seconds (median of runs) and outcome\n")
        out.append("| Family syntax | Pattern | n | " + " | ".join(SELECTED) + " |")
        out.append("|---|---|---:|" + "---|" * len(SELECTED))
        for (fam, syn, opt, pat) in cata_strict():
            for n in CATA_LENGTHS:
                cells = []
                for col in SELECTED:
                    rs = [r for r in rows if r["column"] == col and r["family"] == fam
                          and r["pattern"] == pat and int(r["len"]) == n]
                    xs = [float(r["sec"]) for r in rs if r["sec"]]
                    oc = sorted({r["outcome"] for r in rs})
                    cells.append(f"{statistics.median(xs):.6f} {'/'.join(oc)}" if xs else "-")
                out.append(f"| {fam} ({syn}, {opt}) | `{pat}` | {n} | ".replace(pat, pat.replace("|", "\\|")) + " | ".join(cells) + " |")
        out.append("")
    p = os.path.join(d, "overhead.csv")
    if os.path.exists(p):
        rows = list(csv.DictReader(open(p)))
        out.append("### Per-call overhead of onig_match_with_param, ns (median of runs)\n")
        out.append("| Build | Tier | Empty pattern | k empty groups failing at the first byte | k |")
        out.append("|---|---|---:|---:|---:|")
        for b, t in overhead_cells():
            rs = [r for r in rows if r["build"] == b and r["tier"] == t and r["rc"] == "0"]
            e = statistics.median(float(r["empty_ns"]) for r in rs)
            g = statistics.median(float(r["groups-fail_ns"]) for r in rs)
            out.append(f"| {b} | {t} | {e:.1f} | {g:.1f} | {rs[0]['groups-fail_groups']} |")
        out.append("")
    print("\n".join(out))


def main():
    global EXP_OUT
    what, runid = sys.argv[1], sys.argv[2]
    EXP_OUT = out_dir(runid)
    runs = int(sys.argv[3]) if len(sys.argv) > 3 else 10
    if what == "prepare":
        log_conditions(EXP_OUT, "prepare-start")
        prepare(EXP_OUT)
        log_conditions(EXP_OUT, "prepare-end")
    elif what == "agree":
        agree(EXP_OUT)
    elif what == "short":
        series("short", runs, short_cells(), run_short,
               ["cases", "skipped", "calls_per_pass", "passes", "sec", "ns_per_call"],
               ["column", "tier", "family"])
    elif what == "large":
        series("large", runs, large_cells(), run_large,
               ["bytes", "matches", "err", "scans", "sec_per_scan", "bytes_per_sec"],
               ["column", "tier", "source", "pid"])
    elif what == "cata":
        def pre(cell, capped):
            c, fam, pat, n = cell
            return not any(x[0] == c and x[1] == fam and x[2] == pat and x[3] < n for x in capped)
        series("cata", runs, cata_cells(), run_cata, ["n", "result", "outcome", "sec"],
               ["column", "family", "pattern", "len"], prefilter=pre)
    elif what == "overhead":
        series("overhead", runs, overhead_cells(), run_overhead,
               ["empty_ns", "empty_groups", "groups-fail_ns", "groups-fail_groups"], ["build", "tier"])
    elif what == "summary":
        summary(EXP_OUT)
    else:
        sys.exit("unknown command")


if __name__ == "__main__":
    main()
