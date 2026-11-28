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
