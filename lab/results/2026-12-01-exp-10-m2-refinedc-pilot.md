# Experiment #10, milestone 2, run `m2`, entry 5: P2 RefinedC pilot, and decision J computed both ways

**What.** Plan step P2, second pilot: RefinedC proves the pilot slice
(the frozen `vm/vm.c`) against `vm_post_slice` (`vm/rocq/Spec.v`;
`vm/DESIGN.md` section 4). Cap 6 hours of session wall-clock
(decision I). Then decision J (plan step P3) computed with and without
the VST pilot's stall, as the coordinator asked.

**Provenance.** Bench host, `refinedc` switch (RefinedC `d0575839`,
whose `refinedc --version` prints `d057583-dirty`; Rocq 9.1.0); checks
on CPUs 8-11,40-43; experiment #9's `Syntax.v` and `Vm.v` from `main`.
Files: `routes/refinedc/vm_rc.c` (`vm.c` plus `rc::` annotations and an
inlined prelude), `routes/refinedc/vm_rc.h` (`vm.h` plus the struct
refinements), `routes/refinedc/RcFacts.v` (pure lemmas, reusing
`routes/vst/VmFacts.v`), `routes/refinedc/build.sh` (clean check),
`routes/refinedc/TRUSTED`. Every check invocation is in
`lab/10-generated-code/invocations.tsv` with its source digest. Raw:
`2026-12-01-exp-10-m2-raw/rc-pilot/` (`build.log`, `assumptions.txt`).

**Result: closed.**

| Measure | Figure |
|---|---|
| Session wall-clock | 1:23:39 (5019 s): session 1 2026-12-01T12:21:02Z-12:24:52Z (0:03:50), session 2 12:25:28Z-13:45:17Z (1:19:49); the pause between them (a coordinator interruption) is not counted |
| Statement | `type_vm_match` (RefinedC's generated typing lemma) for the `rc::` specification of `vm_match`, whose postcondition is `vm_post ... (region n [])`, that is `vm_post_slice` |
| `Print Assumptions type_vm_match` | closed under the global context (no axiom) |
| Proof escape scan | none (`rc::trust_me`, `rc::manual_proof`, `admit`, `Admitted`, `Axiom`, `Parameter`) |
| Clean check (`build.sh`) | `refinedc check` 787.3 s; `vm_rc.c` and `vm_rc.h` are `vm.c` and `vm.h` plus annotations (whitespace aside), `vm.c` sha256 checked |
| Check invocations | 31 logged, 22 failing: `refinedc check` 6 (5 failing), clean check 2 (1 failing, a build-script error), Rocq compiles 23 (16 failing; 19 of them test files reproducing side conditions, about 10 s each) |
| Proof lines (non-blank, non-comment; `vm/lemmas.py`) | 472: `RcFacts.v` 323, the prelude of `vm_rc.c` 110, the `rc::` attributes of `vm_rc.c` 39 (14 attributes; specification and loop invariants). Not counted: `VmFacts.v`'s 267 lines, reused from the VST pilot |
| Lemmas, automatic (one tactic sentence) | 39, 6 (`RcFacts.v` 32 with 1; prelude 7 with 5), plus 9 Lithium simplification instances in the prelude, each with its proof |
| Trusted lines (experiment #5's convention) | 7: the refinement types of `vm_op` and `vm_entry` (`vm_rc.h:13-16`, `20-22`) |
| `switch` | proved as written (RefinedC's `switch` rule), no case pruning written |
| `vm.c` changes | none |

**Specification against the VST pilot's.** The preconditions are those
of `vm_match_spec` (`routes/vst/verif_vm.v`), including
`length code`, `length pool`, `length subj` and `lim` at most
`max_int`; the integer ranges VST states with `op_ok` come from the
`int<i32>` field types. The stack is returned as an owned array of
`stack_cap` entries holding some list `lr` of entries followed by
uninitialised ones, where VST returns `data_at_` (any contents): both
give the caller the whole array back without promising its contents.

**Where the time went.**
- An inner loop invariant cannot name the outer loop's existentials;
  the inner loop re-quantifies all of them.
- Lithium does not instantiate an existential from a goal like
  `length l + 1 = length x`. Three of the five failing checks were stuck
  on such evars: the stack length after a pop, after a push, and the
  stack returned at the `return -1` paths. Each was solved by a
  `SimplAndUnsafe` instance in the prelude (with its proof), plus list
  lemmas about `list_subequiv`, which RefinedC makes opaque.
- 47, then 18 side conditions were left to `rc::tactics`; one tactic
  (`vm_solve`) closes them with the goal-directed lemmas of `RcFacts.v`.
  It was debugged on Rocq test files that reproduce the side conditions
  (seconds per compile, against 13 minutes per `refinedc check`). Three
  traps: `lia` treats `length` over the alias `operation` and over
  `Z * Z * Z` as different atoms; RefinedC states `x < y` as
  `(x ?= y) = Lt`, which `lia` does not read and `apply ... in`
  converts back to itself; `Lt` is shadowed in Ltac patterns.
- Each `refinedc check` of this one function took 13 minutes. The VST
  pilot's checks took 80 s.

**Deviations.**
1. **The session end includes the clean check**, as in the VST pilot
   (its session also ended at the end of its clean check, then 85 s).
   Here the last development check passed at 13:31:17Z, and the clean
   check, with one failed run of the new build script (a project
   directory name Rocq rejects), ended at 13:45:17Z (14:00 later). Without the clean check
   the session would be 1:09:40 (4179 s).
2. **Some invocation rows have no digest.** For four test-file compiles
   (2 of the prelude, 2 minimal `lia` tests) and one reproduction run,
   the input was overwritten before its digest was taken; their rows
   give the time window and the error instead. Every `refinedc check` and
   `RcFacts.v` compile has its digest.
3. **Order bias**, as recorded in the VST entry: this pilot reuses
   `VmFacts.v` and ran second.

**Decision J, computed both ways (not applied).** The rule: less total
session wall-clock wins; within 10%, fewer failed checks, then fewer
trusted lines. "Within 10%" is read as: the larger time is at most 1.1
times the smaller.

| | VST | RefinedC | Ratio | Outcome |
|---|---:|---:|---:|---|
| Stall counted | 6590 s (1:49:50) | 5019 s (1:23:39) | 1.31 | RefinedC, on time |
| Stall excluded | about 4490 s (1:14:50) | 5019 s | 1.12 | VST, on time |

The two computations pick different tools, so P3 stopped here, as the
coordinator asked. Both outcomes are close to their bounds:
- With the stall excluded, VST wins by 529 s; the 10% band is 449 s. A
  stall of 33:47 or less (it was about 35 minutes, 11:10Z-11:45Z, from
  the transcript) would put the pair within 10%, and the tie-break on
  failed checks (VST about 71 of about 77, RefinedC 22 of 31) would
  pick RefinedC.
- Ending the RefinedC session at its last development check
  (deviation 1) gives 4179 s, and RefinedC wins both ways.
- Trusted lines are equal (7 and 7).
