# Experiment #10, milestone 4, run `m4`, entry 3: stack C, Pulse through KaRaMeL

**What.** T1-T4 for the Pulse VM (run `m3`, entry 2) extracted through
KaRaMeL: `routes/pulse/gen/krml/Custard.c`, compiled by GCC at `-O3
-DNDEBUG` (column `pulse-krml`). Provenance, harness and protocol: entry
1.

**KaRaMeL bug, now reported.** Run `m3`'s entry 2 says the KaRaMeL
failure it worked around (`ETernary in stmt position`, reproducer
`routes/pulse/probe/Tern.fst`) was "not reported upstream". The
maintainer filed it on 2026-12-02 as
[FStarLang/karamel#812](https://github.com/FStarLang/karamel/issues/812)
(recorded in `docs/UPSTREAM.md` on `main`). The C timed here is the
C with that entry's workaround: the store of `retries` comes after the
pop loop (deviation 1 of that entry).

## T1: build

- The committed C is what the proved source extracts to today: checked
  again and re-extracted in a fresh directory, byte-identical (entry 1).
- `abi_check.c` compiles with `-Werror` against `gen/krml/Custard.h`.
- GCC `-Wall -Wextra`: no warning.

## T2: agreement

As entry 2's table: every call of both tiers and every probe equals
`onig-threaded` (0 differences), and every output is byte-identical to
`vm_full.c`'s, including the probes at stack capacities 1, 2, 4 and 8.
The timed series' match counts and catastrophic outcomes are those of
every other column.

## T3: dispatch

- KaRaMeL emits a `switch (o.opcode)` with ten labels and `default`.
  GCC compiles it to one jump table of 10 entries: a bound check
  (`cmp $0x9`, `ja`) and one `notrack jmp *%r12` (`disasm/pulse-krml.vm_match.s`).
- **Threaded dispatch inside the proof: not expressible.** Pulse has no
  labels or `goto`. KaRaMeL's C ASTs have a plain `Goto` of a label
  (`lib/CStar.ml:28`, `lib/C11.ml:140`), which it introduces itself
  (`lib/AstToCStar.ml:582`), but no label values, and its input AST has
  no `goto` (read on a local KaRaMeL checkout at `e1c169a0`, not on
  `3384ecaf`). The VM can only dispatch through a `match`, which
  KaRaMeL prints as a `switch`.

## T4: timing

Speed ratios from the same runs as the other columns (entry 1; above 1:
the VM is faster), median over the ten runs (min-max). Complete tables:
`ratios.md`.

**Short subjects, strict tier:**

| Workload | ns per call | vs `noopt-switch` | vs `noopt-threaded` | vs `match-switch` | vs `match-threaded` |
|---|---:|---:|---:|---:|---:|
| jq | 29.2 | ×5.13 (5.11-5.24) | ×5.15 | ×8.26 | ×7.58 |
| PHP | 30.1 | ×4.91 (4.87-4.98) | ×5.01 | ×10.46 | ×9.52 |
| VS Code | 281.5 | ×1.61 (1.59-1.63) | ×1.44 | ×6.97 | ×6.06 |
| long PHP | 16.2 | ×7.17 (7.00-7.26) | ×7.86 | ×7.54 | ×7.89 |

Translated tier: jq ×4.08 against `noopt-switch`; PHP ×0.69 (0.69-0.70)
against `noopt-switch` and ×0.39 against `noopt-threaded` (554,563 ns
per call; the call that dominates this row, and why the VM does more
work on it, are in entry 2).

**Large subjects (1 MiB, find-all):**

| Tier, source | MB/s | vs `noopt-switch` | vs `noopt-threaded` | vs `match-switch` | vs `match-threaded` |
|---|---:|---:|---:|---:|---:|
| strict, log | 122.13 (17.14-122.88) | ×1.68 (0.62-1.88) | ×1.56 (0.48-1.74) | ×14.50 | ×12.61 |
| strict, source | 121.77 (17.17-122.80) | ×1.68 (0.66-1.84) | ×1.56 (0.50-1.70) | ×14.50 | ×12.59 |

On 4 of the 32 strict-tier rows the column is slower than
`noopt-switch` (×0.62-0.71): the alternations `<=|>=|<>|<|>` and
`%|\*|/|-|\+` on both sources, at about 17 MB/s where `vst-gcc` reaches
34 MB/s. On 7 of the 32 it is slower than `noopt-threaded` (×0.48-1.00).

**Catastrophic analogues** (every cell of n = 32 to 4096 stops at the
retry limit in every column):

| Pattern | vs `noopt-switch` | vs `noopt-threaded` | vs `match-switch` | vs `match-threaded` |
|---|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | ×0.94 (0.91-0.98) | ×0.55 (0.53-0.58) | ×0.84 | ×0.55 |
| `(a\|aa)+(b\|c)` | ×0.85 (0.83-0.92) | ×0.49 (0.47-0.51) | ×0.80 | ×0.49 |

**Against stack A's GCC column** (time of `pulse-krml` / time of
`vst-gcc`, per cell, medians over runs): short subjects 0.98-1.17 (VS
Code 1.17, jq 1.05, long PHP 0.98); large subjects 0.94-1.99, median
0.95 (5% faster on most patterns, twice as slow on the two alternations
above); catastrophic analogues 1.17-1.22.

## Analysis

- On the jq, PHP and long PHP short subjects the extracted C takes
  within 5% of the hand-written C's time, and 5% less on most large
  subjects; on VS Code's short subjects it takes 17% more.
- Where backtracking dominates (the analogues, the alternation-heavy
  patterns), it is 17-22% slower than `vst-gcc`, and up to twice as
  slow on two patterns. The failure path is where the extracted C
  differs most from `vm_full.c`: the pop loop is a `while (true)` guarded
  by the `_return1` flag and an `ite` temporary, each popped entry is
  read as a whole struct, and the store of `retries` comes after the
  loop (the KaRaMeL workaround). Which of these costs the time was not
  measured: a profile of `pulse-krml` on pattern `<=|>=|<>|<|>` against
  `vst-gcc` would settle it.
