# Experiment #10, milestone 2, run `m2`, entry 4: P2 VST pilot

**What.** Plan step P2, first pilot: VST proves the pilot slice (the
frozen `vm/vm.c`) against `vm_post_slice` (`vm/rocq/Spec.v`;
`vm/DESIGN.md` section 4). Cap 6 hours of session wall-clock
(decision I).

**Provenance.** Bench host, `vst` switch (VST 2.17, CompCert 3.18 whose
`clightgen` prints 3.17, Rocq 9.2.0); proof development and checks on
CPUs 8-11,40-43; experiment #9's `Syntax.v` and `Vm.v` from `main`.
Files (commit `068e5d9`): `routes/vst/VmFacts.v` (pure facts about
experiment #9's VM), `routes/vst/verif_vm.v` (the funspec and
`body_vm_match`), `routes/vst/build.sh` (clean check), `routes/vst/TRUSTED`.
Raw: `2026-12-01-exp-10-m2-raw/vst-pilot/` (`build.log`,
`assumptions.txt`).

**Result: closed.**

| Measure | Figure |
|---|---|
| Session wall-clock | 2026-12-01T10:30:01Z-12:19:51Z, 1:49:50 (see deviation 1) |
| Statement | `body_vm_match : semax_body Vprog Gprog f_vm_match vm_match_spec`, postcondition `vm_post_slice ... r` |
| `Print Assumptions body_vm_match` | VST's six standard axioms only (`ClassicalDedekindReals.sig_not_dec`, `sig_forall_dec`, `prop_ext`, `functional_extensionality_dep`, `Classical_Prop.classic`, `Ensembles.Extensionality_Ensembles`) |
| Proof escape scan | none (`admit`, `Admitted`, `Axiom`, `Parameter`, `Hypothesis`) |
| Clean check | `verif_vm.v` 79.1 s, `VmFacts.v` 5.5 s, `clightgen` 0.05 s |
| Proof lines (non-blank, non-comment; `vm/lemmas.py`) | 653: `VmFacts.v` 267, `verif_vm.v` 386 |
| Lemmas, automatic (one tactic sentence) | 34, 4 (`stk_of_nil`, `pop_stk_of_nil`, `nth_nat_of`, `vm_run`) |
| Check invocations | `VmFacts.v` 11 (7 failing); `verif_vm.v` about 65, all but the last failing or compiled with admitted placeholders (deviation 2) |
| Trusted lines (experiment #5's convention) | 7: the representation of the C data (`t_op`, `t_entry`, `op_rep`, `entry_rep`, `byte_vals`), plus `clightgen` as toolchain |
| `switch` | proved as written (`forward_if Post`); four impossible case goals per switch pruned by one tactic |
| `vm.c` changes | none |

**Where the time went.**
- VST's `EX` in a loop invariant needs `%assert`.
- The `switch` yields one goal per case, even for a known opcode; the
  impossible ones are pruned.
- `forward_if` orders its goals differently for `if (e) break;` and for
  `if (e) { ...; break; }`.
- VST's loads produce `@Znth val Vundef`, while lemmas stated with
  `Znth` get `Inhabitant_val`. Rewrites failed silently until the
  equations were stated with `Vundef`.
- `list_solve` does not see through struct pairs, so two lemmas about
  the middle of a list were added.
- `simpl` unfolded `maxdepth` and the postcondition.

**Deviations.**
1. **About 35 minutes of the 1:49:50 were lost to a hung remote command.**
   A compile was moved to the background and hung (2026-12-01T11:10Z-11:45Z,
   no compiler running on the host) until it was stopped. Without it the
   session took about 1:15. Decision J's outcome is computed both ways
   in entry 5. The session ends at the end of the clean check
   (`routes/vst/build.sh`, 85 s), the convention entry 5 applies too.
2. **The `verif_vm.v` invocation count is reconstructed.** Per-invocation
   records with source digests were not logged during the VST pilot.
   The count of about 65 was reconstructed afterwards from the session
   transcript, one per compile request, so it is approximate (the
   failing/placeholder split is not exact). Only the final clean check
   is in `invocations.tsv` with its digest. The RefinedC pilot logs
   every invocation with its digest.
3. **Order bias.** VST ran first. The RefinedC pilot reuses
   `routes/vst/VmFacts.v`, so its own proof-line figures exclude those
   267 lines.
