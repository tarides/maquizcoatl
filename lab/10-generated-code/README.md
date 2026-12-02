# Experiment #10: proved C VM, stack A vs stack C

Plan: `plans/10-generated-code.md`. Issue #8. Results:
`lab/results/*-exp-10-*.md`, index in `lab/notebook.md`.

Milestone 1 (plan steps 1-6, route-free):

- `driver/dumpc.c`: compiles every pattern of a work file on `onig-dump`
  and writes the bytecode dump of each to its own file (step 3).
- `classify/classify.py`: the dump parser (bytes, anchored on
  `code-length`), the strict and translated tiers, the translator to the
  VM bytecode format (documented in its header) and the coverage table
  (steps 3-4); `classify/test_classify.py`: its unit tests
  (`DUMPC=<dumpc> python3 -I test_classify.py`).
- `driver/cref.c`: the C reference columns (step 6):
  `onig_match_with_param` at each start position, `onig_search_with_param`,
  find-all scans, catastrophic analogues, per-call overhead.
- `setup.sh {check|clone|cbuild|tools|subjects}`, `provenance.sh`,
  `run10.py {prepare|agree|short|large|cata|overhead|summary} RUNID`: run on
  the bench host with `EXP=<exp> E10_CPUS=<one L3 complex> E10_TIMED=<one
  core>`; outputs under `<exp>/out/RUNID/`.

Experiment #12's `prep.py` and `pick_large.py` (`lab/12-ffi-vs-native/`)
are used unchanged.

Replay of milestone 1: `setup.sh check; setup.sh clone; setup.sh cbuild;
setup.sh tools; E12=<bench-workdir>/exp/12-ffi-vs-native setup.sh subjects;
provenance.sh; run10.py prepare RUNID; run10.py agree RUNID;
run10.py short RUNID 10; run10.py large RUNID 10; run10.py cata RUNID 10;
run10.py overhead RUNID 10; run10.py summary RUNID`.

Milestone 4 (plan steps T1-T5, run `m4`; T6 is a reader's review, S the
summary):

- `vm/m4.sh {prep|regen|build|agree|disasm}`: the large-subject
  bytecode, the Pulse C re-extracted and compared with `routes/pulse/gen/`,
  the VM objects of every column (T1) with `vmcheck-<col>` and
  `vmtime-<col>`, agreement on both tiers and the probes (T2), and the
  disassembly of `vm_match` (T3). Run from `<exp>` with this directory
  copied to `<exp>/m4work/` and `CPUS=<one L3 complex>`.
- `driver/vmtime.c`: the timed VM columns (`time`, `scan`, `cata`, with
  `cref`'s output keys), linked with one VM object.
- `run10.py`: `E10_COLUMNS` selects the columns of a series, among
  milestone 1's C columns and the VM columns (`VMCOLUMNS`); unset, the
  six C columns run as before.
- `summarise.py OUTDIR`: speed ratios of the VM columns to the C
  reference columns, run by run within one series (T4).
- `routes/pulse/brittle.sh`: experiment #9's brittleness matrix on the
  Pulse proof (T5), one full clean check per (Z3 version, seed).

Replay of milestone 4: `vm/m4.sh prep; vm/m4.sh regen; vm/m4.sh build;
vm/m4.sh agree; vm/m4.sh disasm`; then, with `EXP=<exp>
E10_CPUS=<cpus> E10_TIMED=<one core>
E10_COLUMNS=match-threaded,match-switch,noopt-threaded,noopt-switch,vst-gcc,vst-ccomp,pulse-krml,pulse-direct,vst-gcc-O2`,
`run10.py short m4 10; run10.py large m4 10; run10.py cata m4 10;
run10.py summary m4; summarise.py <exp>/out/m4`; then
`BENCH_WORKDIR=<bench-workdir> flock <exp>/timed.lock
routes/pulse/brittle.sh fstar <z3> <seed> m4` for Z3 5.3.0, 4.15.3,
4.13.3 and seeds `default`, 1-10.
