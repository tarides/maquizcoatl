# Experiment #10, milestone 3, run `m3`, entry 1: P4a, the full VM design, checked and frozen

**What.** First step of plan step P4: the full fixed VM design in C,
which both finishing routes prove (VST for stack A, by decision J with
decision N; Pulse for stack C). It extends the pilot slice (`vm/vm.c`,
left frozen) to experiment #9's ten operations. It is checked against
Oniguruma, then frozen before any P4 proof.

**Provenance.** Bench host, CPUs 8-11,40-43 (one idle cache complex,
idle at the start), 2026-12-01T16:19Z-16:28Z. Build: GCC 13.3.0,
`-O3 -DNDEBUG`, against milestone 1's `onig-threaded` (`f95747b`).
`clightgen` and Rocq: the `vst` switch (CompCert 3.18, whose
`clightgen` prints 3.17; Rocq 9.2.0). Inputs: run `m2`'s tier work
files and bytecode (decision M applied) and milestone 1's reference
outputs (`out/m1/agree/<tier>.<fam>.match-threaded`). Script:
`lab/10-generated-code/vm/p4a.sh build|check|probes|clightgen`. Raw:
`2026-12-01-exp-10-m3-raw/p4a/`.

**Files.**
- `vm/vm_full.c`, `vm/vm_full.h`: the full design (DESIGN.md section 6).
- `vm/DESIGN.md` section 6: state, stack entry, the operations against
  #9's `Vm.step`, added preconditions, statement, check, and #9 against
  upstream.
- `driver/vmcheck_full.c`: the sibling of `driver/vmcheck.c` that runs
  every pattern and prints the captures from `regs`. `VM_STACK_CAP`
  overrides the stack capacity.
- `vm/p4a_probes.py`: the probe triples (below).

**Design.** Same interface, return codes, bytecode and `decode` as P0.
The captures live in the caller's `regs` (`-1` for unset) and represent
#9's `mcaps`. The stack entry is `{tag, a, b, c}`:
- tag 0 is `EAlt` (pc, pos);
- tag 1 is `EMemStart` (group, saved start, saved end);
- tag 2 is `EEmptyStart` (id, pos).

Every push writes all four fields. A failure pops to the first tag-0
entry, restoring tag-1 entries and dropping tag-2 ones, as #9's `pop`
does. `EMPTY_END` scans the stack for the innermost tag-2 entry of its
id. `END` unsets each group that lacks a start or an end (#9's
`region`). Preconditions added: group operands in `1..nregs`,
`ncode < INT_MAX`, `2 * nregs <= INT_MAX`. The C subset is the
slice's.

**Result 1: workloads, every case of both tiers.** Result, match span
and every capture, compared whole-line with `onig-threaded`'s
per-position `onig_match_with_param`:

| Tier | jq | PHP | VS Code | long PHP |
|---|---:|---:|---:|---:|
| strict: patterns, calls, equal | 10, 62, 62 | 24, 72, 72 | 374, 91,869, 91,869 | 1, 10, 10 |
| translated: patterns, calls, equal | 14, 128, 128 | 26, 74, 74 | 381, 92,290, 92,290 | 1, 10, 10 |

Total: 184,515 of 184,515 calls equal, 0 differences. There are 1,254
matches with at least one group set in the strict tier and 1,299 in
the translated tier. There is no limit case.

**Result 2: probes.** The workloads contain no `EMPTY_START`,
`EMPTY_END` or `FAIL` and no limit case, so `vm/p4a_probes.py` adds 61
triples on 29 subjects (6,083 calls):
- 13 empty loops and 15 capture shapes, in ONIGURUMA syntax and in
  PERL_NG syntax with `CAPTURE_GROUP`;
- 3 UTF-8 patterns;
- experiment #11's two catastrophic analogues on a^16, a^24 and a^32.

`classify.py` puts 24 in the strict tier and 46 in the translated
tier; 15 are out, with `pop` or `str_mb2-n1`, among them the three
UTF-8 patterns. The 8 patterns with empty checks are all
translated-only.

| Tier | Calls | Equal | Matches with a group set | `-17` |
|---|---:|---:|---:|---:|
| strict | 2,272 | 2,272 | 808 | 2 (both analogues at a^32) |
| translated | 4,538 | 4,538 | 1,254 | 2 |

**Result 3: stack capacity (DESIGN.md section 3, item 3).** The probes
were re-run with capacities 1, 2, 4 and 8. Every result is the
unlimited one or `-15`:

| Tier | Capacity 1 | 2 | 4 | 8 |
|---|---|---|---|---|
| strict | 758 same, 1,514 `-15` | 1,482 / 790 | 1,890 / 382 | 2,116 / 156 |
| translated | 1,138 / 3,400 | 2,462 / 2,076 | 3,482 / 1,056 | 4,148 / 390 |

`cref.c` does not apply the recorded `match_stack_limit`, so `-15` is
not compared with Oniguruma. Decision K treats a limit error on one
side only as a limit difference.

**Result 4: line coverage.** gcov, `-O0`, over results 1 to 3 (with
capacities 1 and 2): 131 of 136 lines of `vm_full.c` are executed. These
paths are among them:
- the empty-iteration skip `pc + 2`, 3,400 times;
- the restore of a saved capture on a pop, 8.8 million times;
- the unsetting of a half-set group at `END`, 2,938 times;
- each of the three `-15` returns;
- the `-17` return.

The five lines not executed are the `FAIL` case (3 lines), `pc` outside
the code, and `EMPTY_END` without an open `EMPTY_START`. Bytecode
emitted in the tiers reaches none of them: `onig_new` does not emit
`OP_FAIL` there, every operation sequence ends with `END`, and empty
checks come in pairs. The proofs still cover them.

**Result 5: VST's front end.** `clightgen -normalize vm_full.c` succeeds,
and the generated `vm_full.v` compiles on the `vst` switch.

**#9 against Oniguruma.** No observed difference.
`DESIGN.md` section 6.6 lists the two places where #9 and upstream's
`match_at` disagree and why compiled code cannot reach them. It also
notes that upstream's Release build skips the next operation after an
empty iteration unconditionally, as #9 does. Nothing goes to
`spec/deviations.md`.

**Frozen** (`effort.tsv`):
- `vm_full.c` sha256 `6f1fe45288f9d42fd93d92c40586c3e0804a9ede302670cdd2456b8d4c29f6e4`;
- `vm_full.h` `0bd094ee7420b70334a7eca22244c85236cc496753b96d9765f421a1f0a7237d`.

**Deviations.**
1. A first version (`vm_full.c` `4c883bc2...`) left field `c` unwritten
   in tag-0 and tag-2 entries. It passed results 1 to 5. It was changed
   before freezing so that every push writes the whole entry, as a
   Pulse record write does and as keeps the VST representation free of
   undefined fields. Results 1 to 5 above are from the frozen file. The
   first gcov run (on the first version) gave 129 of 134 lines with the
   same five unexecuted.
2. The first `clightgen` run failed: the script did not source the
   bench cache's `env.sh`, which selects the opam root holding the
   `vst` switch. It was fixed as `routes/vst/build.sh` does.
3. The RefinedC front end was not run on `vm_full.c`: RefinedC is not
   a finishing route.
