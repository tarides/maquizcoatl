# Experiment #10, milestone 1, entry 2: bytecode classification and coverage (run `m1`)

## What

Every (pattern, syntax, options) triple of experiment #1's recorded
calls was compiled by Oniguruma `f95747b` (`onig_new`, `onig-dump`
build), and its printed bytecode was parsed and classified into the
strict tier (experiment #9's opcode subset only) and the translated tier
(subset plus the two push variants, rewritten to `OP_PUSH`; decisions A
and A′). The patterns in each tier were translated to the VM bytecode
format, and the coverage table of plan step 4 was built. The
catastrophic analogues and the large-subject patterns of step 5 were
chosen from the tiers.

## Why

Plan steps 3-5: coverage is a criterion in itself (the share of real
calls the settling experiment's VMs can run), and the tiers' work files
and bytecode are the inputs of every later step (C reference columns,
then the VMs).

## Provenance

- Setup: entry 1 (`2026-11-28-exp-10-m1-provenance.md`).
- Code: `lab/10-generated-code/` at `949ae4d`: `driver/dumpc.c`,
  `classify/classify.py`; experiment #12's `prep.py` and `pick_large.py`
  unchanged. Unit tests: `DUMPC=<dumpc> python3 -I
  classify/test_classify.py`, 8 tests, all pass (workstation, GCC
  15.2.0 Debug dump build; the same tests cover one pattern per subset
  opcode Oniguruma emits, one per push variant, a newline-bearing
  literal, a `str_n` of 8 bytes, a literal holding an entry prefix, a
  named group, and synthetic dumps for `OP_FAIL`, an ambiguous parse, a
  fake header in raw text and a missing list).
- Command: `run10.py prepare m1`, 14:43:02-14:43:14 UTC (12 s), untimed,
  on CPUs 8-11,40-43.
- Opcode subset: `lab/09-representative-proof/FRAGMENT.md` (on `main`),
  instruction table: `OP_STR_*` (`str_1`..`str_5`, `str_n`), `OP_PUSH`,
  `OP_JUMP`, `OP_FAIL`, `OP_MEM_START`, `OP_MEM_START_PUSH`,
  `OP_MEM_END`, `OP_EMPTY_CHECK_START`, `OP_EMPTY_CHECK_END`, `OP_END`.
- Parser (step 3): the dump is read as bytes and anchored on
  `push_mem_start: …` / `code-length: N` (`upstream/src/regexec.c:875-877`).
  Each entry is `"%4d: " name "  " operand "\n"`. Operands with raw bytes
  are delimited by their printed or fixed lengths. `str_n`, which prints
  no length, tries every closing `\n%4d: ` of the next index. A parse
  must cover exactly N entries and end at the dump's end, and every
  header occurrence is tried as the anchor. A dump with more than one
  complete parse is marked out ("ambiguous dump"). In this run no dump
  was ambiguous and none lacked its list.

## Data

### Coverage (step 4)

`coverage.md` (raw); calls are experiment #12's work-file calls (one per
recorded search; for VS Code one per scanner member of each regset scan,
weighted by experiment #1's frequency profile in the last column).

| Workload | Tier | Triples | Calls | Calls weighted by frequency | Most frequent first offending opcodes (by calls) |
|---|---|---:|---:|---:|---|
| jq | strict | 10 / 44 (22.7%) | 62 / 217 (28.6%) | - | `push-or-jump-e1` 72, `cclass` 30, `anychar` 20, `begin-buf` 10, `cclass-not` 6, `word-boundary` 4 |
| jq | translated | 16 / 44 (36.4%) | 134 / 217 (61.8%) | - | `cclass` 30, `anychar` 20, `begin-buf` 10, `cclass-not` 6, `word-boundary` 4, `pop` 4 |
| php | strict | 24 / 186 (12.9%) | 72 / 421 (17.1%) | - | unsupported syntax or encoding 152, `cclass-mix` 60, `cclass` 29, `word` 18, `str_mb3n` 14, `anychar-ml*-peek-next` 12 |
| php | translated | 25 / 186 (13.4%) | 74 / 421 (17.6%) | - | unsupported syntax or encoding 152, `cclass-mix` 60, `cclass` 29, `word` 18, `str_mb3n` 14, `anychar-ml*-peek-next` 12 |
| vscode | strict | 374 / 4,221 (8.9%) | 91,869 / 429,020 (21.4%) | 148,556 / 759,850 (19.6%) | `mark` 136,438, `word-boundary` 75,243, `cclass-mix` 50,566, `begin-line` 34,434, `cclass` 25,494, `str_mb3n` 1,485 |
| vscode | translated | 381 / 4,221 (9.0%) | 92,290 / 429,020 (21.5%) | 148,985 / 759,850 (19.6%) | `mark` 136,476, `word-boundary` 75,243, `cclass-mix` 51,174, `begin-line` 34,434, `cclass` 25,695, `str_mb3n` 1,485 |
| long PHP | strict | 1 / 3 | 10 / 18 (55.6%) | - | `cclass` 5, `cclass-mix` 3 |
| long PHP | translated | 1 / 3 | 10 / 18 (55.6%) | - | `cclass` 5, `cclass-mix` 3 |

Patterns (work-file `P` lines) per tier: jq 10 strict + 6 translated
only, out 28; PHP 24 + 2, out 161; VS Code 374 + 7, out 3,840; long PHP
1 + 0, out 4. Every pattern that is in the translated tier only gets
there through `push-or-jump-e1`; no pattern needs `push-if-peek-next`
alone (patterns that contain it also contain other opcodes outside the
subset). Largest capture count in either tier: 6 (VS Code).

Comparison with earlier subsets on the same calls:

| Workload | Experiment #12's regular subset (pattern level) | Issue #22's experiment #9 fragment (parser port) | Strict tier | Translated tier |
|---|---:|---:|---:|---:|
| jq | 63% | 91 / 217 (41.9%) | 28.6% | 61.8% |
| PHP | 38% | 63 / 421 (15.0%) | 17.1% | 17.6% |
| VS Code (by frequency) | 29% (26%) | 77,067 / 429,020 (18.0%; 16.8%) | 21.4% (19.6%) | 21.5% (19.6%) |
| long PHP | - | 10 / 18 | 10 / 18 | 10 / 18 |

### Catastrophic analogues and large-subject patterns (step 5)

- The six analogue triples, `(a|aa)+(b|c)` and `(?:a|aa)+(?:b|c)` under
  jq's (PERL_NG, options 256), PHP's (RUBY, 12) and VS Code's
  (ONIGURUMA, 256) syntax and options, are all in the strict tier
  (`work/cata/cata.coverage.tsv` in `tiers.tar.xz`).
- Large subjects: `pick_large.py` (unchanged) re-picked the top 16
  patterns per source and tier among the classified ones: 16 for `log`
  and 16 for `src` in each tier, all VS Code patterns
  (`work/{strict,translated}/large.list` in `tiers.tar.xz`). The
  `largeok.<source>` input that `pick_large.py` reads marks every
  candidate "valid". Experiment #12 wrote it from its VM's ASCII and
  anchoring checks; here every candidate is in the tier, the tiers'
  bytecode has no class or anchor opcode, and start positions advance
  by character (entry 3).

## Analysis

- The strict tier's coverage is below experiment #12's pattern-level
  figures, as the plan's risk "Low coverage in the strict tier"
  predicted. The translated tier recovers most of it for jq (28.6% to
  61.8%, through `push-or-jump-e1`) and almost nothing for PHP and VS
  Code, whose out-of-tier calls are dominated by character classes,
  `mark` and line anchors. Oniguruma emits `OP_MARK` for atomic groups
  (`upstream/src/regcomp.c:1792-1818`), conditionals (`:1832-1842`),
  look-behind (`:1980-2163`) and look-ahead (`:2318-2347`).
- Rows are above the plan's 5% threshold for every workload and tier, so
  none is labelled not representative.
- **PHP, 152 calls "unsupported syntax or encoding".** Experiment #12's
  work format (`prep.py`) keeps only the ONIGURUMA, RUBY and PERL_NG
  syntaxes in UTF-8. It codes any other syntax as 9 and any non-UTF-8
  encoding as 8, without the actual syntax or encoding, so these
  triples cannot be compiled here as recorded and count as out. The
  triple count of 186 also collapses distinct syntaxes coded 9. The
  plan uses experiment #12's format, so this follows it; the effect is
  that PHP's coverage is a lower bound.
- **Options that change matching without changing the bytecode.** Two jq
  patterns of the translated tier (pids 1 and 41) carry
  `ONIG_OPTION_FIND_NOT_EMPTY` (options 288 = 256 + 32,
  `upstream/src/oniguruma.h:382`), which `match_at` applies at `OP_END`.
  The tiers are defined by opcodes only (plan step 3), and the C
  columns honour the option (entry 3), but experiment #9's VM has no
  such option. P0's design or T2 will have to exclude or handle these
  two patterns. Recorded here; nothing in milestone 1 depends on it.

## Raw files

`2026-11-28-exp-10-m1-raw/`: `coverage.md`; `tiers.tar.xz` (numeric
owner 0/0): `work/{strict,translated}/{jq,php,vscode,longphp}.{work,code}`,
`cand.work`, `cand.meta`, `largeok.*`, `large.list`, `large.work`,
`work/*.coverage.tsv`, `work/cata/`.
