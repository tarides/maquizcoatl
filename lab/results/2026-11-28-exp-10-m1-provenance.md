# Experiment #10, milestone 1, entry 1: provenance (run `m1`)

## What

Bench-host setup for milestone 1 of experiment #10 (plan
`plans/10-generated-code.md` at `4dea283`, steps 1-2): a clone of this
branch, the five out-of-tree Oniguruma builds with their dispatch
checks and `test_utf8`, the C drivers, and experiment #12's two 1 MiB
subjects. Entries 2 (coverage) and 3 (C reference columns) use this
setup.

## Why

Plan step 2 needs two timing builds per dispatch style, with and without
the optimiser (decision B′), and a Debug build that prints the compiled
bytecode for the classifier (step 3). The timing protocol (decision D)
needs one idle cache complex and one timed core, recorded.

## Provenance

- Branch `exp/10-generated-code` at `949ae4d` (code of milestone 1:
  `lab/10-generated-code/`); `main` at `cdb0c14`, read for experiment
  #11's dispatch probe; `upstream/` at `f95747b`.
- Bench host: AMD EPYC 7502P (64 CPUs online), Ubuntu 24.04.5 LTS, Linux
  6.8.0-100-generic. GCC 13.3.0 (Ubuntu 13.3.0-6ubuntu2~24.04.1), CMake
  3.28.3, Python 3.12.3. No opam switch is used.
- Cache complex: CPUs 8-11,40-43 (`/sys/devices/system/cpu/cpu8/cache/index3/shared_cpu_list`
  reads `8-11,40-43`), chosen at 14:41 UTC on 2026-11-28 when every
  complex was below 0.1% busy over 3 s and no other experiment was
  running. Untimed jobs: `taskset -c 8-11,40-43`, at most 4 in
  parallel. Timed processes: `taskset -c 10`, governor `schedutil`.
- Disk: 40 GB free before and after (floor 20 GB, `setup.sh check`).
- Commands, from `<exp>` = `<bench-workdir>/exp/10-generated-code`, with
  `EXP=<exp> E10_CPUS=8-11,40-43 E10_TIMED=10`:

  ```
  git clone --recurse-submodules -b exp/10-generated-code https://github.com/tarides/maquizcoatl.git <exp>/repo
  setup.sh check; setup.sh clone; setup.sh cbuild; setup.sh tools
  E12=<bench-workdir>/exp/12-ffi-vs-native setup.sh subjects
  provenance.sh
  ```

  Wall clock 14:42:19-14:42:51 UTC (32 s).

## Builds (plan step 2)

Static, out of tree, experiment #11's recipe (`CMAKE_BUILD_TYPE=Release`,
which is `-O3 -DNDEBUG`), identical flags apart from these macros:

| Build | Macros | Dispatch probe (experiment #11's `dispatch_probe.c`) | `test_utf8` |
|---|---|---|---|
| `onig-threaded` | none | `USE_DIRECT_THREADED_CODE` defined: direct-threaded | 1554 / 0 / 0 |
| `onig-switch` | `-DONIG_DISABLE_DIRECT_THREADING` | undefined: switch | 1554 / 0 / 0 |
| `onig-noopt-threaded` | `-DONIG_DONT_OPTIMIZE` | defined: direct-threaded | 1554 / 0 / 0 |
| `onig-noopt-switch` | both | undefined: switch | 1554 / 0 / 0 |
| `onig-dump` (Debug) | `-DONIG_DEBUG_COMPILE` | (classification only) | 1554 / 0 / 0 |

Object hashes (sha256, first 12 hex digits):

| Build | `regexec.c.o` | `regcomp.c.o` |
|---|---|---|
| `onig-threaded` | `3afcff457c27` | `556a02f6a9f4` |
| `onig-switch` | `2e758094206d` | `7d277552e4bd` |
| `onig-noopt-threaded` | `3afcff457c27` | `e211b26fd5f4` |
| `onig-noopt-switch` | `2e758094206d` | `285d6c5497fc` |
| `onig-dump` | `3ff429360930` | `4e5d6831e0f4` |

`regexec.c.o` differs between the threaded and switch builds, with and
without the optimiser, as step 2 requires. `-DONIG_DONT_OPTIMIZE` leaves
`regexec.c.o` byte-identical and changes `regcomp.c.o`: the macro selects
the search strategy at compile time (`upstream/src/regint.h:39`), and the
search loop itself is the same code. Full hashes are in the raw files.

## Drivers and subjects

- `cref-{threaded,switch,noopt-threaded,noopt-switch}`: `driver/cref.c`
  compiled with `-O3 -DNDEBUG -Wall` against each timing build's
  `libonig.a`; `dumpc`: `driver/dumpc.c`, `-O2 -Wall`, against
  `onig-dump`. sha256: `cref-threaded` `bf5914e30760…`,
  `cref-switch` `b98cf96aade1…`, `cref-noopt-threaded` `586b8fe243b0…`,
  `cref-noopt-switch` `d210328e2774…`, `dumpc` `d93e0c5f4289…`.
- Subjects (plan step 5): experiment #12's `src-1m` (1,048,516 bytes,
  sha256 `3cf852ad6f86…64910`, not ASCII-only) and `log-1m` (1,048,533
  bytes, `37929e1f821f…fc59be`), copied from experiment #12's bench
  directory; both match the sizes and sha256 recorded in
  `lab/results/2026-11-19-exp-12-provenance.md` (on `main`).

## Raw files

`2026-11-28-exp-10-m1-raw/`: `setup-*.log`, `provenance.txt`,
`regcomp-hashes.txt`.
