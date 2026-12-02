# Experiment #10, milestone 4, run `m4`, entry 5: T5, brittleness of the Pulse VM's proof

**What.** Plan step T5: experiment #9's SMT brittleness matrix on the
Pulse VM's proof (stack C). Each cell is one full clean check of the six
modules (`Syntax`, `Vm`, `Spec`, `VmTypes`, `VmRel`, `VmPulse`) with one
Z3 version and one seed: Z3 5.3.0 (the version the proof was written
with), 4.15.3 and 4.13.3, each with F\*'s default seed and `--z3seed` 1
to 10, rlimits, fuel and ifuel as written. VST's proof has no SMT
solver, so T5 applies to Pulse only.

**Script.** `routes/pulse/brittle.sh`, adapted from experiment #9's
`lab/09-representative-proof/brittle.sh` (on `main`), `fstar` case only.
The differences are the module list, the source locations (experiment
#9's `Syntax.fst` and `Vm.fst` from `origin/main`, `vm/fstar/Spec.fst`,
`routes/pulse/Vm*.fst`), the default pinned CPUs and the output
directory; the options (`--z3version V [--z3seed N]
--admit_smt_queries false --query_stats`), the pinning, `time -v`, the
16 GB memory cap, the 30-minute timeout per module and the failing-item
extraction are experiment #9's. Driver: `out/m4/brittle-all.sh`, one
check at a time under `flock <exp>/timed.lock`.

**Provenance.** Bench host, CPUs 8-11,40-43, 2026-12-02
15:49:33Z-16:42:48Z, after the timed series (entry 1) had ended; nothing
else of this experiment ran. F\* 2026.11.15 (`b92b0f87`) with its
bundled Pulse and Z3 binaries. Before each check: load1 0.73-3.64 (whole
host), busy share of the pinned CPUs 0.0-0.4%. The six sources'
concatenated sha256 is `a25a1d0a…` in every cell (`VmPulse.fst`
`31fb904d…`, as proved in run `m3`).

## Result

**33 of 33 full clean checks pass**, each with all 6 modules verified,
1,250 queries and 0 failed query attempts (no query needed F\*'s
fuel/ifuel retry). In every cell, the Z3 that F\* started reports the
requested version.

| Z3 | Cells passing | Failed attempts | Wall per check, s (min / median / max) | `VmPulse.fst`, s (median) | `VmRel.fst`, s (median) |
|---|---:|---:|---|---:|---:|
| 5.3.0 | 11 / 11 | 0 | 94.5 / 99.5 / 101.2 | 75.2 | 22.3 |
| 4.15.3 | 11 / 11 | 0 | 98.2 / 101.5 / 104.7 | 77.7 | 22.2 |
| 4.13.3 | 11 / 11 | 0 | 83.5 / 85.0 / 87.0 | 64.8 | 18.3 |

Queries per module, the same in every cell: `VmPulse` 650, `VmRel` 514,
`Syntax` 36, `Vm` 35, `Spec` 13, `VmTypes` 2.

**Against experiment #9.** Experiment #9's F\* proof (its compiler
correctness proof, nine modules) passed 32 of 33 cells of the same
matrix: Z3 4.15.3 with seed 4 failed one query at
`ProofSim.case_star_null` on its rlimit (notebook, experiment #9 run
13). The Pulse VM's proof passes all 33 with no failed attempt.

## Raw files

`2026-12-02-exp-10-m4-raw/brittle/`: `checks.tsv` (one row per cell),
`modules.tsv` (one row per cell and module), `version-and-log.txt`
(`fstar.exe --version` and the driver's log), `cells.tar.xz` (each
cell's per-module checker output and `time -v`, numeric owner 0/0; the
work directory is replaced by `<bench-workdir>`).
