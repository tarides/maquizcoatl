# Experiment #10, milestone 2, run `m2`, entry 1: decision M re-classification

**What.** Decision M (2026-11-28): a triple compiled with
`ONIG_OPTION_FIND_NOT_EMPTY` is out of both tiers, whatever its opcodes,
and is listed. The option changes matching at `OP_END`
(`upstream/src/regexec.c:3291-3294`) without changing the bytecode, and
experiment #9's VM does not model it. This entry re-runs milestone 1's
step 3-5 preparation with the classifier changed accordingly. Milestone
1's entries are unchanged; this one supersedes their coverage figures
for the translated tier of jq.

**Provenance.** Classifier change `2f4280a` (`classify/classify.py`:
`opt & 32`, the value of `ONIG_OPTION_FIND_NOT_EMPTY` at
`upstream/src/oniguruma.h:382`). Bench host, the clone of
`exp/10-generated-code` at `2f4280a`, `run10.py prepare m2` on CPUs
8-11,40-43 (2026-12-01T10:18:39Z-10:18:50Z, load 0.08-0.28, no other
experiment detected). Same five builds and `dumpc` as milestone 1.

**Results.** Raw files: `2026-12-01-exp-10-m2-raw/reclassify/`
(`coverage.md`, the four `*.coverage.tsv`, `conditions.csv`).

- Listed under decision M: jq pids 1 and 41 (syntax 2, options 288 =
  `ONIG_OPTION_CAPTURE_GROUP` + `ONIG_OPTION_FIND_NOT_EMPTY`), 6 calls.
  No other workload has the option.
- jq, translated tier: 14 / 44 triples (31.8%), 128 / 217 calls (59.0%);
  milestone 1 had 16 triples and 134 calls (61.8%).
- jq strict, and every tier of PHP, VS Code and long PHP: unchanged. The
  tier work and bytecode files compare equal to milestone 1's (`cmp`),
  except `translated/jq.work` and `translated/jq.code`.
- Large-subject picks: the strict list is unchanged; the translated list
  is the same patterns in the same ranks, with candidate numbers shifted
  by the two removed candidates (compared on source, rank, family, calls
  and pattern).
- Catastrophic analogues: unchanged.
