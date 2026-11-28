# Experiment #10, milestone 1, entry 3: C reference columns (run `m1`)

## What

The six C reference columns of plan step 6, on every workload of both
tiers (entry 2):

| Column | Build | Driver call |
|---|---|---|
| `match-threaded`, `match-switch` | `onig-threaded`, `onig-switch` | `onig_match_with_param` at each start position |
| `noopt-threaded`, `noopt-switch` | the two builds without the optimiser | `onig_search_with_param` (decision B′) |
| `whole-threaded`, `whole-switch` | the optimising builds | `onig_search_with_param`: "whole search, not comparable" |

The columns were run on four workloads: short subjects, large subjects
(1 MiB, find-all), the catastrophic analogues (strict tier only), and
the per-call overhead of `onig_match_with_param`. An untimed agreement
check compared every column with the others and with experiment #1's
recorded results.

## Why

These columns are the reference that every VM of the settling
experiment is timed against (decision B: ratios only, the switch build
first). Milestone 1 measures them before any proof exists, and checks
that the per-position driver reproduces `onig_search` on the tiers'
calls.

## Provenance

- Setup: entry 1. Code: `lab/10-generated-code/driver/cref.c` and
  `run10.py` at `949ae4d`.
- Limits (step 5, decision K): every call ran with a retry limit of
  10,000,000 in match and 0 in search; the limits recorded for PHP calls
  were not used, and the match stack limit stayed at its default
  (unlimited).
- Per-position driver (`search_by_match` in `cref.c`) mirrors
  `search_in_range`:
  - **Entry check:** a start outside `[str, end]` is a mismatch
    (`upstream/src/regexec.c:5710`).
  - **Direction:** forward iff `range > start` (`:5729`).
  - **Forward:** start positions advance by the encoding's character
    length (`:5919-5924`).
  - **Backward:** positions go down by character heads. In this branch
    upstream also caps each match at start plus one character
    (`:5937-5938`), which `onig_match_with_param` cannot express.

  The tiers' search calls fall into these cases (both tiers):
  - jq: 52 / 118 forward and 10 / 16 with `range == start == end`;
  - PHP: 52 / 54 forward, 17 with `range == start == end`, 2 with
    start beyond the end, and 1 match call;
  - VS Code: 89,906 / 90,325 forward and 1,963 / 1,965 at the end;
  - long PHP: 10 forward.

  No call is a backward search with `start < end`, the only case where
  the cap would matter. At `start == end` the cap is `end` itself, and
  a start beyond the end is rejected by the entry check before any
  position is tried.
- Find-all loop (large subjects): experiment #12's rule
  (`lab/12-ffi-vs-native/bench/cdriver.c:137-141`): after a match
  `[r, fin)`, the next start is `fin` if `fin > r`, else `r` plus one
  character (by `ONIGENC_MBC_ENC_LEN`, where experiment #12's driver
  used its own table).
- Protocol: as experiment #12. Cells run in random order per run (seed =
  run number), 10 runs. Each cell is one process under `taskset -c 10`
  with an untimed warm-up pass. Short cells repeat whole passes for at
  least 0.5 s; large cells do one scan after the warm-up; catastrophic
  cells do one search under `timeout 60`. Conditions were logged at the
  start, after each run and at the end (`conditions.csv`): load1
  0.57-1.33, governor `schedutil`, no other experiment detected.
- Commands and windows (UTC, 2026-11-28), with `EXP=<exp>
  E10_CPUS=8-11,40-43 E10_TIMED=10`:
  - `run10.py agree m1` (untimed, at most 4 jobs on 8-11,40-43), 14:43:14;
  - `run10.py overhead m1 10`, 14:43:24-14:44:05 (41 s);
  - `run10.py short m1 10`, 14:44:05-14:48:41 (276 s);
  - `run10.py large m1 10`, 14:48:41-14:55:00 (379 s);
  - `run10.py cata m1 10`, 14:55:00-14:59:37 (277 s);
  - `run10.py summary m1` for the tables.

  All 4,600 timed cells exited with status 0 (480 short, 3,840 large,
  3,240 catastrophic, 40 overhead).

## Data

### Agreement (untimed, `agree.md`)

Every column gives the same result, region included, as
`whole-threaded` on every call of every workload and tier: 62 / 134 jq,
72 / 74 PHP, 91,869 / 92,290 VS Code and 10 / 10 long PHP calls (strict /
translated). Against experiment #1's recorded results (jq, PHP, long
PHP):
- Every call is equal in the strict tier.
- The translated tier has one difference: PHP call 420,
  `A(B|C+)+D|AC+X` (RUBY, options 12) on `A` + 19 `C`s + `X`. It was
  recorded as -17 under PHP's retry limit of 100,000 and matches
  `[0, 21)` under the uniform 10,000,000. This is one of the PHP limit
  cases decision K lists.

VS Code's recorded results are per regset scan, which a tier's subset of
scanner members cannot reproduce, so VS Code is not compared with them.

### Short subjects, ns per call (median of 10 runs; min-max; IQR as % of the median)

| Tier | Workload | Calls per pass | match-threaded | match-switch | noopt-threaded | noopt-switch | whole-threaded | whole-switch |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| strict | jq | 62 | 220.8 (218.5-223.7; 0.9%) | 241.8 (240.2-244.9; 0.5%) | 150.5 (149.6-153.5; 1.1%) | 149.9 (148.7-152.1; 1.1%) | 121.9 (121.3-124.2; 0.9%) | 135.1 (134.5-136.5; 0.6%) |
| strict | php | 72 | 282.8 (279.8-286.1; 0.7%) | 315.0 (312.3-316.6; 0.6%) | 150.9 (150.0-152.6; 0.6%) | 147.7 (146.5-148.8; 0.5%) | 92.9 (92.3-93.1; 0.5%) | 98.5 (98.2-99.3; 0.2%) |
| strict | vscode | 148,556 | 1,677.9 (1,648.1-1,726.4; 1.9%) | 1,964.9 (1,955.8-1,969.5; 0.5%) | 407.8 (404.9-443.3; 0.8%) | 455.7 (453.0-482.9; 0.4%) | 69.4 (69.0-69.6; 0.5%) | 71.5 (71.1-71.7; 0.4%) |
| strict | long PHP | 10 | 126.5 (126.3-127.7; 0.6%) | 123.5 (122.6-126.4; 0.8%) | 127.4 (126.5-128.8; 0.9%) | 115.7 (113.8-120.1; 2.6%) | 131.0 (130.2-132.0; 0.3%) | 145.2 (144.1-146.0; 0.7%) |
| translated | jq | 134 | 250.1 (247.7-253.6; 1.1%) | 273.2 (272.2-274.7; 0.6%) | 155.5 (154.7-159.2; 1.2%) | 154.1 (152.3-156.9; 1.2%) | 126.9 (126.2-127.8; 0.5%) | 140.1 (139.8-140.6; 0.2%) |
| translated | php | 74 | 215,915.2 (212,063.6-250,439.0; 2.5%) | 382,302.1 (380,300.4-388,712.8; 0.8%) | 215,747.6 (214,542.5-217,987.4; 0.7%) | 386,785.6 (383,098.6-409,589.5; 0.8%) | 212,939.6 (208,633.5-215,619.5; 1.8%) | 366,041.7 (364,314.9-381,115.8; 0.4%) |
| translated | vscode | 148,985 | 1,699.6 (1,655.7-1,740.7; 3.1%) | 1,960.3 (1,948.6-1,979.7; 0.6%) | 407.1 (404.6-410.7; 0.8%) | 452.3 (450.1-456.3; 0.5%) | 69.3 (68.8-69.8; 0.3%) | 71.2 (71.0-71.4; 0.3%) |
| translated | long PHP | 10 | 126.8 (126.3-127.9; 1.1%) | 122.3 (121.4-124.8; 1.3%) | 127.2 (126.6-127.9; 0.8%) | 116.5 (115.7-118.8; 1.4%) | 131.8 (131.4-136.7; 0.9%) | 144.5 (144.1-147.5; 0.6%) |

VS Code's calls per pass are weighted by the frequency profile, as in
experiment #12.

### Large subjects (1 MiB, find-all), MB/s: median over the 16 patterns of each pattern's median of 10 runs (range across patterns)

| Tier | Source | match-threaded | match-switch | noopt-threaded | noopt-switch | whole-threaded | whole-switch |
|---|---|---:|---:|---:|---:|---:|---:|
| strict | log | 9.55 (8.03-9.77) | 8.37 (7.14-8.45) | 78.07 (35.47-78.96) | 72.00 (26.49-73.42) | 659.54 (254.82-1,205.92) | 658.06 (252.67-1,202.34) |
| strict | src | 9.60 (8.03-9.78) | 8.35 (7.12-8.45) | 76.25 (31.00-78.72) | 69.98 (24.43-73.12) | 515.72 (104.32-1,236.34) | 508.00 (96.44-1,231.43) |
| translated | log | 9.56 (8.07-9.71) | 8.36 (7.14-8.44) | 78.16 (35.56-79.08) | 72.09 (26.56-73.39) | 657.48 (254.58-1,207.36) | 660.53 (252.31-1,202.01) |
| translated | src | 9.55 (8.06-9.77) | 8.36 (7.11-8.45) | 76.33 (31.00-78.72) | 70.05 (24.47-73.30) | 514.91 (104.74-1,239.00) | 509.47 (96.37-1,234.19) |

Per-pattern rows (rank, pid, match count, IQR of each cell: at most 8.3%,
most under 2%) are in `summary.md`. Match counts are identical across
the six columns and the ten runs for all 64 (tier, source, pattern)
rows.

### Catastrophic analogues (strict tier), seconds (median of 10 runs)

For all six analogue triples, n = 16 completes with no match in every
column (0.23-0.44 ms). For every n from 32 to 4096, every column stops
at the retry limit (-17) at position 0, in a time independent of n:

| Pattern (all three syntaxes) | match-threaded | match-switch | noopt-threaded | noopt-switch | whole-threaded | whole-switch |
|---|---:|---:|---:|---:|---:|---:|
| `(a\|aa)+(b\|c)` | 0.0710-0.0720 | 0.1155-0.1167 | 0.0709-0.0723 | 0.1229-0.1241 | 0.0708-0.0722 | 0.1157-0.1166 |
| `(?:a\|aa)+(?:b\|c)` | 0.0691-0.0699 | 0.1051-0.1059 | 0.0690-0.0697 | 0.1184-0.1191 | 0.0689-0.0700 | 0.1052-0.1059 |

(Ranges over n = 32..4096 and the three syntax/options pairs; full
table in `summary.md`.)

### Per-call overhead of `onig_match_with_param`, ns (median of 10 runs)

| Build | Empty pattern | k = 6 empty groups failing at the first byte |
|---|---:|---:|
| threaded | 115.8-116.0 | 119.5-119.7 |
| switch | 116.3-116.5 | 144.4-144.7 |

k is the largest capture count of either tier (6, entry 2), so both
tiers run the same patterns here; the two values per cell are the two
tiers' series.

## Analysis

- **The per-position columns are dominated by per-call setup.** One
  `onig_match_with_param` call costs about 116 ns before any matching
  (overhead table), paid at every start position. On large subjects
  that caps the per-position columns near 1 MiB / (1,048,576 × ~0.1 µs)
  ≈ 9.6 MB/s, which is what they measure. `onig_search` without the
  optimiser runs the same `match_at` with one setup and runs 8 times
  faster (76-78 MB/s). That agrees with experiment #12's no-optimiser
  measurement on the same subjects (75-78 MB/s,
  `2026-11-19-exp-12-optimiser-share.md` on `main`). On VS Code's short
  subjects the per-position column is 4.1 times the no-optimiser
  column.

  The plan already treats the per-call setup as a bias and adds the
  no-optimiser columns for it (decision B′, risk "`onig_match` per start
  position"). This run measures the bias: the no-optimiser columns are
  the comparison point closest to a VM that loops over start positions
  inside one call.
- **Switch against threaded:**
  - Per-position columns: the switch build is 10-17% slower on jq, PHP
    and VS Code short subjects, and its throughput is 12-13% lower on large
    subjects (14-15% more time).
  - No-optimiser columns: within 2% on jq and PHP, and 11-12% slower on
    VS Code.
  - Catastrophic analogues (pure backtracking): 52-73% slower.
  - Long PHP: the switch build is 2-9% faster in every column but the
    whole search.
- **One call dominates translated-tier PHP.** Call 420 (above) takes
  about 16 ms of backtracking under the 10,000,000 limit, against about
  under 0.3 µs for each of the other 73 calls, so the translated PHP row measures that
  call. It is also where the switch build is slowest (1.77 times).
- **The optimiser rejects nothing among the analogues.** The whole search
  runs each analogue to the retry limit like the other columns. Issue
  #22 found the optimiser rejecting `(a|aa)*b` and `(aa*)*b` in about
  1 µs: their required `b` never occurs in `a…a!`. Here the optimiser
  picks `STR_FAST` on the exact string `a` (`onig-dump`'s output for
  both analogues: `optimize: STR_FAST`, `exact: [a]`, dmin 0), which
  occurs at position 0, so it cannot reject the subject.

## Raw files

`2026-11-28-exp-10-m1-raw/`: `agree.md`, `agree.tar.xz` (every column's
`agree` output, numeric owner 0/0), `short.csv`, `large.csv`,
`cata.csv`, `overhead.csv`, `conditions.csv`, `summary.md`,
`series-*.log`.
