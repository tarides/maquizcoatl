# Experiment #10, milestone 4, run `m4`, entry 1: provenance, builds and the timed series

**What.** Plan steps T1-T4 (`plans/10-generated-code.md`, "Timing and
review") for the three finished routes, timed as four VM columns, plus
one optional column:

| Column | Route | Shipped C | Compiler |
|---|---|---|---|
| `vst-gcc` | stack A, VST | `vm/vm_full.c` (sha256 `6f1fe452…`), the file VST proves | GCC 13.3.0, `-O3 -DNDEBUG` |
| `vst-ccomp` | stack A, VST | the same file | CompCert 3.18 (`ccomp -O -DNDEBUG`; its version banner prints 3.17) |
| `pulse-krml` | stack C, Pulse through KaRaMeL | `routes/pulse/gen/krml/Custard.c` (`c2ebe494…`) | GCC, `-O3 -DNDEBUG` |
| `pulse-direct` | stack C, Pulse through F\*'s direct C back end | `routes/pulse/gen/direct/Custard.c` (`9ef1b7ee…`) | GCC, `-O3 -DNDEBUG` |
| `vst-gcc-O2` (optional) | stack A | `vm/vm_full.c` | GCC, `-O2 -DNDEBUG` |

They are timed in one interleaved series with the four C reference
columns of milestone 1: `match-threaded` and `match-switch`
(`onig_match_with_param` at each start position) and `noopt-threaded`
and `noopt-switch` (`onig_search_with_param` on the builds without the
optimiser; decision L makes `noopt-switch` the primary reference).

**Reading of the plan.** T1 says "the stack A column compiles the frozen
`vm.c`". The plan was written before P4a split the full design out of
the pilot slice. `vm/vm.c` is the pilot slice (string operations, push,
jump, fail, end), and VST's finished proof (run `m3`, entry 3) is of
`vm/vm_full.c`, so the stack A columns compile `vm_full.c`. RefinedC's
part of T1 does not apply: RefinedC did not finish (run `m2`, entry 6).

## Provenance

- Branch `exp/10-generated-code` at `295a319`, with this entry's new
  files: `driver/vmtime.c`, `vm/m4.sh`, `summarise.py`,
  `routes/pulse/brittle.sh`, and `run10.py`'s VM columns
  (`E10_COLUMNS`). The lab directory was copied to `<exp>/m4work/` on the
  bench host; the copies' sha256 match the committed files
  (`invocations.tsv`, run `m4`).
- Bench host: AMD EPYC 7502P, Linux 6.8.0-100, Ubuntu 24.04, governor
  `schedutil`. Untimed jobs on the cache complex CPUs 8-11,40-43 (idle
  at the start: load average 0.00-0.47); timed processes on CPU 10, one
  at a time. Nothing else of this experiment ran during the series. The
  T6 reader worked on the workstation, not on the bench host.
- Toolchains: GCC 13.3.0; the `vst` opam switch (CompCert 3.18, Rocq
  9.2.0) for `ccomp` and `clightgen`; F\* 2026.11.15 (`b92b0f87`) with
  its bundled Pulse and KaRaMeL `3384ecaf`, Z3 5.3.0.
- Oniguruma builds and drivers: milestone 1's (`onig-threaded`,
  `onig-switch`, `onig-noopt-threaded`, `onig-noopt-switch`, `cref-*`),
  unchanged.
- Workloads: run `m2`'s work files (decision M applied), copied to
  `out/m4/work/` (`vm/m4.sh prep`), plus the bytecode of the 16
  large-subject patterns of each tier (`<tier>/large.code`, made by
  `dumpc` and `classify.py` from `<tier>/large.work`: 16 of 16 patterns
  have bytecode in each tier). The catastrophic analogues use
  `cata/strict/cata.code` from run `m2`'s `prepare`.
- Limits (decision K): every VM call runs with a retry limit of
  10,000,000; stack capacity the call's recorded `match_stack_limit`
  when non-zero, else 2^20 entries.

## Harness

`driver/vmtime.c` is the VM counterpart of `driver/cref.c`'s `time`,
`scan` and `cata` commands, linked with each VM object. Its outer loop
is `vmcheck_full.c`'s `vm_search` (start positions advance by the
UTF-8 character length, as `search_in_range` does), and its find-all
loop is experiment #12's rule. Its output line has `cref`'s keys, so
`run10.py`'s series and summary take the VM columns unchanged. With
`E10_COLUMNS` unset, `run10.py` runs milestone 1's six C columns as
before.

## T1: builds (`vm/m4.sh build`, 15:23:59Z-15:24:02Z)

- `vm_full.c` and `vm_full.h` pass `sha256sum -c` against the frozen
  digests before compiling.
- Warnings with `-Wall -Wextra`:
  - GCC, `vm_full.c` at `-O3` and `-O2`: `unused parameter 'nstrs'`
    (`vm_full.c:13`). The design passes the pool's length but reads the
    pool only within operands that the precondition bounds.
  - CompCert, `vm_full.c`: `unused variable 'nstrs'`, the same.
    CompCert rejects nothing.
  - Both generated files: none. KaRaMeL's output marks `nstrs`
    `KRML_MAYBE_UNUSED_VAR`, and the direct back end's output casts it
    to `void`.
- Each generated header is included by `routes/pulse/abi_check.c`,
  compiled with `-Werror`: `vm_match` has `vm_full.h`'s twelve
  parameters and both structs its layout (FStar#4932 not triggered).
- Text sizes of the objects: `vst-gcc` 1,110 bytes, `vst-gcc-O2` 1,095,
  `vst-ccomp` 1,100, `pulse-krml` 1,057, `pulse-direct` 1,057.

**Regeneration of the Pulse C** (`vm/m4.sh regen`, 15:24:11Z-15:25:53Z).
In a fresh directory, experiment #9's `Syntax.fst` and `Vm.fst` from
`origin/main` (sha256 `e8597152…`, `e1b0bbdb…`, as in run `m3`),
`vm/fstar/Spec.fst` and `routes/pulse/Vm*.fst` were checked again (Z3
5.3.0, `--admit_smt_queries false`; `VmRel.fst` 22 s, `VmPulse.fst`
75 s) and extracted through both back ends. All four generated files
are byte-identical to the committed `routes/pulse/gen/` (sha256 of the
headers: KaRaMeL `975738ee…`, direct `eb86dcf1…`).

## The timed series (T4)

`out/m4/series.sh`, with `EXP=<exp> E10_CPUS=8-11,40-43 E10_TIMED=10
E10_COLUMNS=match-threaded,match-switch,noopt-threaded,noopt-switch,vst-gcc,vst-ccomp,pulse-krml,pulse-direct,vst-gcc-O2`:

| Series | Window (UTC, 2026-12-02) | Cells, all exit 0 |
|---|---|---:|
| `run10.py short m4 10` | 15:26:04-15:32:54 | 720 |
| `run10.py large m4 10` | 15:32:54-15:40:50 | 5,760 |
| `run10.py cata m4 10` | 15:40:50-15:49:05 | 4,860 |

Protocol as milestone 1: 10 runs, cells in random order per run (seed =
run number), one process per cell under `taskset -c 10` with an untimed
warm-up pass; short cells repeat whole passes for at least 0.5 s, large
cells one scan after the warm-up, catastrophic cells one search under
`timeout 60`. Conditions logged at each start, after every run and at
each end (`conditions.csv`, 36 rows): load1 0.73-2.26 (whole 64-CPU
host), governor `schedutil`, no other experiment detected.

**Reference drift.** The reference columns of this series against
milestone 1's (run `m1`, a different session and, for the tiers, before
decision M): VS Code short subjects, `noopt-switch` 455.3 ns per call
against 455.7, `noopt-threaded` 407.3 against 407.8, `match-threaded`
1,707.5 against 1,677.9 (+1.8%); large subjects, `noopt-threaded`
78.22 MB/s on the log against 78.07. Ratios below are taken within
this series only.

**Ratios.** `summarise.py` computes each ratio run by run, between cells
of the same run: reference time / VM time, so above 1 means the VM is
faster, as in experiment #11's tables. Each route's entry gives its
rows; the complete tables, against all four reference columns, are in
`ratios.md`, and the absolute figures (median, min-max, IQR per cell) in
`summary.md`.

## Raw files

`2026-12-02-exp-10-m4-raw/`:
- `series.sh`, `series*.log`, `conditions.csv`, `short.csv`,
  `large.csv`, `cata.csv`, `summary.md` (`run10.py summary m4`),
  `ratios.md` (`summarise.py`);
- `prep.txt`, `build.txt`, `regen.txt`, `agree.txt`,
  `agree.tar.xz` (every column's `vmcheck` output, numeric owner 0/0),
  `disasm.txt` and `disasm/` (`objdump -d -r` of each object and of its
  `vm_match`), `threaded-probe/` (T3's computed-goto probe);
- T5 and T6 material, described in their entries.
