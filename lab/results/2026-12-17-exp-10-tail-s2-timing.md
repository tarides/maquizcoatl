# Experiment #10 follow-up (issue #46), entry 8: one timing row (decision C)

**What.** Plan step 7: `(?:a|aa)+(?:b|c)` with experiment #10's catastrophic-analogue protocol (`run_tail.py`, a copy of `run10.py`'s series):

- jq, php and vscode, at n = 16…4096;
- six columns, 10 interleaved runs (shuffle seeded by the run), CPU 10 of an idle core complex.

The four VM columns differ only in the VM object; the driver, `vmtime_slice.c`, is GCC 13.3 `-O3 -DNDEBUG` in all four.

| Column | VM | Compiler of the VM object |
|---|---|---|
| `vm-slice-gcc13` | `vm.c` (`switch`) | GCC 13.3.0 `-O3 -DNDEBUG` |
| `vm-tail-gcc13` | `vm_tail.c` | GCC 13.3.0, plain return (no `musttail`; sibling calls at `-O3`) |
| `vm-slice-gcc15` | `vm.c` | GCC 15.2.0 |
| `vm-tail-gcc15` | `vm_tail.c` | GCC 15.2.0, `musttail` |
| `noopt-threaded`, `noopt-switch` | Oniguruma without the optimiser, as in milestone 4 | (experiment #10's builds) |

The GCC 13.3 `vm_tail.c` timing counts, because entry 7's disassembly check passed for that build.

**Why.** Decision C: proof cost alone does not say whether tail calls are worth having.

## Result

- **Runs.** 13:28:13-13:30:19Z, 1,620 cells.
- **Outcomes.** Every cell ran (rc 0). n = 16 ends in `nomatch` in every column; from n = 32 on, every column stops at the retry limit.
- **Conditions.** No other experiment was detected. The load average rose from 0.68 to 1.84 during the series, from the clean proof check running at the same time on another core complex (CPUs 16-19,48-51).

Speed ratios (reference time / VM time, run by run, over the cells where both stop at the retry limit; median over families, n and runs; min-max):

| Against | `vm-slice-gcc13` | `vm-tail-gcc13` | `vm-slice-gcc15` | `vm-tail-gcc15` |
|---|---:|---:|---:|---:|
| `noopt-threaded` | ×1.12 (1.08-1.16) | ×0.71 (0.67-0.74) | ×1.11 (1.05-1.14) | ×0.74 (0.71-0.76) |
| `noopt-switch` | ×1.92 (1.85-2.03) | ×1.22 (1.16-1.27) | ×1.91 (1.80-2.00) | ×1.28 (1.21-1.34) |

**Tail calls against `switch`, same compiler** (`vm.c` time / `vm_tail.c` time, same cells and runs): GCC 13.3 ×0.64 (0.59-0.67), GCC 15.2 ×0.67 (0.64-0.71).

On this pattern, the tail-call VM is about 1.5 times slower than the `switch` VM it rewrites, with either compiler. With `musttail` it still beats Oniguruma's switch build without the optimiser (×1.28), but no longer its threaded one (×0.74).

**Medians at n = 4096** (vscode; the other families are within 1 %): `vm.c` 0.0618 s (GCC 13.3), 0.0622 s (GCC 15.2); `vm_tail.c` 0.0970 s and 0.0929 s; `noopt-threaded` 0.0693 s; `noopt-switch` 0.1191 s.

## Reading

- **The slice's `switch` VM already beats Oniguruma's threaded build** on this pattern (×1.11-1.12). Milestone 4's ×0.49-0.66 for pure backtracking was measured on the full VM, `vm_full.c`, which has all ten operations and capture handling. On the slice there is no dispatch gap left to recover.
- **What a dispatch costs in each VM.** GCC 15's `h_jump` (in `bin/` on the bench host) reloads two context fields (`c->code`, `c->ncode`) on every dispatch. It also loads the opcode and the table entry from memory (the table is a writable global), before `jmp *%rax`.
  - GCC also inlined `h_fail`'s pop loop into `h_jump`.
  - `vm.c`'s loop keeps `code` and `ncode` in registers.
  - **Not measured:** that the ×0.64-0.67 comes from these loads and the five-argument handler calls. Settling it needs a variant of `vm_tail.c` that passes `code` and `ncode` as arguments, or performance counters, and neither is in this plan.
- **Scope.** This is one pattern on one machine (plan, step 7). It shows that the expected benefit does not appear on the slice's backtracking. It does not show what the full VM, with ten operations and the branch-prediction effect the change targets, would do.

Raw output: `2026-12-17-exp-10-tail-s2-raw/timing/` (`cata.csv`, `conditions.csv`, `summary.md`, `build.txt`, `series.log`).
