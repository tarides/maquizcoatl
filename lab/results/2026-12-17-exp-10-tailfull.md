# Experiment #10 follow-up (issue #48): tail-call dispatch on the full VM, timing only

**What.** Experiment #10's full VM (`lab/10-generated-code/vm/vm_full.c`, ten operations, unedited) against a tail-call rewrite of it (`lab/10-tail-full/vm_full_tail.c`), timed with milestone 4's `short` and `cata` series. There is no proof. Issue #48 records the maintainer's choice of a light record: no plan file and no Fable reviews.

**Why.** Issue #46 timed tail calls on the five-operation slice only, where GCC compiles the `switch` as a branch tree and the handlers reloaded `code` and `ncode` from a context on each dispatch. Its recommendation on issue #44 rested partly on that row. This measures the case tail calls target:

- `vm_full.c`'s `switch` is one jump table, a single `notrack jmp *%rbx` in `vm_match` with GCC 13.3 and 15.2 (`disasm.txt`);
- the handlers take `code` and `ncode` as arguments.

## Provenance

- **Code.** Branch `exp/10-tail-full`.
  - `vm_full_tail.c` sha256 `f974b0ed…8981`.
  - `vm_full.c` `6f1fe452…f6e4` and `vm_full.h` `0bd094ee…237d`, as frozen in milestone 3.
  - `tail.h` `fd308ef1…03bf` (issue #46).
  - Experiment #10's drivers, unedited: `vmcheck_full.c` and `vmtime.c` (`build.txt`).
- **Toolchains and machine.** The bench host as in issue #46 (entry 1): GCC 13.3.0 and 15.2.0, every VM object at `-O3 -DNDEBUG`, the drivers always GCC 13.3 `-O3 -DNDEBUG` (as milestone 4's `vm/m4.sh build`). CPUs 8-11,40-43, timed on CPU 10 (`schedutil`).
- **`vm_full_tail.c`:**
  - one handler per operation, each ending with the bounds check and `TAIL_RETURN vm_full_handlers[op](…)` through a non-`const` table;
  - handler arguments `(ctx, code, ncode, pc, pos, sp)`, the six integer-register arguments of x86-64;
  - `retries`, changed only on failure, lives in the context;
  - `vm_match`'s first dispatch is a plain call;
  - each of the nine dispatching handlers has one indirect jump and no call, with both compilers (`disasm.txt`).
- **Inputs:** milestone 4's (`<bench-workdir>/exp/10-generated-code/out/m4/work`, linked as `out/t48/work`) and milestone 3's probes and references (`out/m3/`).
- **Runs:**
  - build and agreement 14:34:05-14:34:11Z;
  - `short` 14:34:46-14:39:12Z (480 cells);
  - `cata` 14:39:12-14:44:20Z (3,240 cells);
  - every cell rc 0.
  - The load average was 1.1-3.4 during the `short` series, from a process of another user outside the timed complex. `others` was `none-detected` throughout (`t48/conditions.csv`).

## Agreement (milestone 4's T2, `full.sh agree`)

All four builds (`vm_full.c` and `vm_full_tail.c`, each with GCC 13.3 and 15.2) give 72 of 72 checks:

- both tiers;
- jq, php, vscode, long PHP and P4a's probes, plus the probes at stack capacities 1, 2, 4 and 8;
- each equal to milestone 3's `vm_full.c` output, with 0 lines differing from `onig-threaded` (`agree.txt`).

## Timing

**Same compiler,** `vm_full.c` time / `vm_full_tail.c` time (> 1: tail calls faster), run by run on the same cells; median with the min-max (`t48/ratios.md`, `summarise_full.py`):

| Series | Cells | GCC 13.3 | GCC 15.2 |
|---|---|---:|---:|
| short | strict jq | ×0.96 (0.95-0.99) | ×0.95 (0.94-0.96) |
| short | strict php | ×0.86 (0.85-0.86) | ×0.84 (0.84-0.86) |
| short | strict vscode | ×0.86 (0.86-1.02) | ×0.92 (0.78-0.92) |
| short | strict long PHP | ×0.93 (0.92-0.94) | ×0.93 (0.92-0.94) |
| short | translated jq | ×0.99 (0.98-0.99) | ×0.97 (0.96-0.98) |
| short | translated php | ×1.18 (1.18-1.21) | ×1.19 (1.18-1.20) |
| short | translated vscode | ×0.86 (0.85-1.02) | ×0.92 (0.91-0.93) |
| short | translated long PHP | ×0.93 (0.92-0.94) | ×0.93 (0.91-0.93) |
| cata | `(?:a\|aa)+(?:b\|c)`, retry-limit cells | ×1.07 (1.04-1.11) | ×1.14 (1.13-1.17) |
| cata | `(a\|aa)+(b\|c)`, retry-limit cells | ×1.20 (1.17-1.24) | ×1.26 (1.23-1.34) |

**Against Oniguruma without the optimiser,** catastrophic analogues (reference time / VM time, cells where both stop at the retry limit):

| Pattern | Reference | `vm_full.c` GCC 13.3 | tail GCC 13.3 | `vm_full.c` GCC 15.2 | tail GCC 15.2 |
|---|---|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | `noopt-threaded` | ×0.66 | ×0.71 | ×0.64 | ×0.74 |
| `(a\|aa)+(b\|c)` | `noopt-threaded` | ×0.58 | ×0.70 | ×0.57 | ×0.72 |
| `(?:a\|aa)+(?:b\|c)` | `noopt-switch` | ×1.13 | ×1.21 | ×1.10 | ×1.26 |
| `(a\|aa)+(b\|c)` | `noopt-switch` | ×1.00 | ×1.21 | ×0.99 | ×1.25 |

The `switch` columns reproduce milestone 4's VST/GCC figures on the same patterns (×0.66 and ×0.58 of `noopt-threaded`, `2026-12-02-exp-10-m4-raw/ratios.md`).

## Reading

- **On backtracking, tail calls are faster on the full VM.** They are 7-26 % faster than the jump-table `switch`, most with `musttail` (GCC 15) and on the capturing pattern. They close part of the gap to Oniguruma's threaded build: from ×0.57-0.66 to ×0.70-0.74, which closes 15-35 % of that gap. That is 15 % (GCC 13.3) and 28 % (GCC 15.2) on the non-capturing pattern, and 29 % and 35 % on the capturing one, computed as (tail − `switch`) / (1 − `switch`) on the medians. This is the effect issue #44 expected, and issue #46's slice could not show it, because there the `switch` was a branch tree.
- **On the short subjects, tail calls are mostly slower:** ×0.84-0.99 on seven of the eight tier and workload cells. The exception is translated-tier PHP, at ×1.18-1.19.
  - Short calls spend proportionally more time in `vm_match`'s set-up and in the first plain call, and the tail-call handlers pay a function prologue the `switch` loop does not.
  - **Not measured:** which of these, if any, explains the difference.
- **Scope.** One machine, two compilers, milestone 4's workloads; the 1 MiB series was not run (issue #48, scope).

Raw output: `2026-12-17-exp-10-tailfull-raw/`:

- `build.txt`, `agree.txt`, `disasm.txt` and `disasm/`;
- `series.log`;
- `t48/` (`short.csv`, `cata.csv`, `conditions.csv`, `summary.md`, `ratios.md`).
