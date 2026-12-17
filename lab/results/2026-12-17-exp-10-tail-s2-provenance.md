# Experiment #10 follow-up (issue #46), entry 6: provenance of stage 2

**What.** Run conditions of stage 2, run `s2`, of issue #46
(`plans/10-tail-call-dispatch.md`, steps 5-7): `vm_tail.c`, its agreement
with `vm.c`, the compiler matrix on it, its VST proof and the timing row.

**Why.** Entries 7-9 refer here.

## Provenance (all entries of run `s2`)

- **Code.**
  - Branch `exp/10-tail-call-dispatch`, draft PR #47; plan at `9308863`.
  - `vm/vm_tail.c`: frozen at sha256 `9ee1adb5…8ebb` (10:01Z) before any proof, and never changed.
  - Unchanged from experiment #10: `vm.h` (`bd26ccb3…9742`), `vm.c` (`50c1f3cc…a9`), `Spec.v` and `VmFacts.v`.
  - Scripts:
    - `slice.sh` at `3cce57f` (agreement, matrix);
    - `driver/vmtime_slice.c` and `run_tail.py` at `42f5d5e` (timing);
    - `build_tail.sh` at `42f5d5e` (clean check);
    - `vst/check.sh` at `f3ca12e` and later (development checks).
- **Machine and toolchains.** As in stage 1 (entry 1): the bench host, GCC 13.3.0 and 15.2.0, Clang 23.1.5 (`--gcc-install-dir` pinned to GCC 13's directory), CompCert 3.18, VST 2.17, Rocq 9.2.0, emcc 7.0.0.
- **CPUs.** Builds, agreement and the matrix ran on `taskset -c 8-11,40-43`. The timing series also ran on that idle complex, timed on CPU 10 with the `schedutil` governor. The clean proof check ran at the same time on CPUs 16-19,48-51 (entry 9).
- **Experiment #10's data, used in place on the bench host:**
  - the pilot's agreement inputs, `out/m2/work/strict/<fam>.{work,code}`;
  - the pilot's outputs, `out/m2/vmcheck/<fam>.{vm,ref,cids}`;
  - milestone 2's `out/m2/work/cata/` (`cata.code`, `cata.coverage.tsv`);
  - the reference binaries `bin/cref-noopt-{switch,threaded}`;
  - the `onig-threaded` build's `libonig.a`.

## Timeline (UTC)

| Time | Step |
|---|---|
| 09:59:05 | stage 2 starts (cap 6 h, decision D) |
| 10:01:36-10:01:50 | step 5, agreement (first run: the reference was compared unfiltered, see entry 7) |
| 10:02:10-10:02:24 | step 3 on `vm_tail.c` (matrix) |
| 10:06:10-11:15 | step 6, proof development: the five handlers |
| 11:15-13:11 | `body_vm_match`: three full checks never ended (below) |
| 13:12-13:22:40 | bisection of `body_vm_match`, the fix, full check (274 s) |
| 13:28:03 | step 6, clean check and negative control (entry 9) |
| 13:28:13-13:30:19 | step 7, timing series (entry 8) |

**The lost time.** About 1 hour 40 minutes of the cap went to three checks of `verif_vm_tail.v` that never finished. Each was started at 11:15, 11:28 or 13:11. The cause was one `entailer!` in `body_vm_match` that does not terminate in practice (entry 9).

- The first was moved to the background by the session's 10-minute command limit.
- The second was started with `nohup` over SSH.
- The third was started in `tmux`.

The session missed this for two reasons. It looked for the compiler process as `rocq compile`, while it runs as `rocqworker`, so it concluded wrongly that the first two runs had died. It then waited on a completion marker without checking that the process was still running. The maintainer's status request at 13:11 led to finding all three processes still running; they were killed at 13:12.

None of the three runs left a row in `invocations.tsv`, because `check.sh` writes its row only when the compiler returns. They are listed in `effort.tsv`.
