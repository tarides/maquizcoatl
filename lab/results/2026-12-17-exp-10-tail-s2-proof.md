# Experiment #10 follow-up (issue #46), entry 9: VST proof of vm_tail.c and its cost (question 4)

**What.** Plan step 6: `vm/vm_tail.c` proved in VST 2.17 against the pilot's postcondition, `vm_post_slice` (`lab/10-generated-code/vm/rocq/Spec.v`), reusing the pilot's `VmFacts.v` unchanged (`vst/verif_vm_tail.v`). The clean check and the negative controls are run by `build_tail.sh`. The cost is recorded in experiment #10's units and compared with the `switch` pilot.

**Why.** Question 4 of issue #46: what the same VM slice costs to prove in this shape.

## Result

**All six functions are proved.** The five handlers (`h_str`, `h_push`, `h_jump`, `h_fail`, `h_end`) call each other through the table, and `vm_match` builds the context and makes the first dispatch. VST's six standard axioms are the only assumptions of all six body lemmas.

- **No whole-program theorem.** `vm_tail.c` has no `main`, so there is no `semax_prog`. The six `semax_body` lemmas are proved against `Gprog`, as the pilot proved its one body. Stage 1 showed the whole-program form on the probe (entry 4).

### How the proof is built

- **One specification for all handlers,** instantiated with the opcode each serves.
  - **Precondition:**
    - `env_ok`: the pilot's `vm_match` precondition;
    - `at_state`: the pilot's loop invariant at step `j` (state, retries, stack contents, bounds);
    - `kind_ok`: the opcode at `pc`, or for `h_fail`, that the current step fails;
    - the table, and its entries' pointer facts.
  - **Postcondition:** `vm_post_slice` of the result.
  - **The record.** The twelve constants of a match are bundled in a record `vmenv`, because 23 `WITH` binders exceed VST's notation (about 20).
- **Pure lemmas:**
  - `at_state_step`: a non-failing step keeps the invariant at `S j`;
  - `at_state_pop`: `h_fail`'s pop keeps it with one more retry;
  - `dispatch_kind`: an opcode in the code is 0, 1, 2, 3 or 9, each with its handler's `kind_ok`;
  - `fail_out_of_code`: a `pc` past the code fails.

  With these, each handler's proof is the matching case of the pilot's loop body, followed by a dispatch.
- **The dispatch.** It is the stage 1 pattern, with five targets:
  1. load the opcode and the table entry;
  2. split on the opcode;
  3. `make_func_ptr`, then `forward_call`;
  4. `func_ptr'_emp` to drop the callee's `func_ptr'`.

  A `pc` past the code calls `h_fail` directly.
- **`VmFacts.v` is reused unchanged.** Three helper lemmas of the pilot's `verif_vm.v` (`bytes_Znth`, `upd_mid_map`, `Znth_mid_map`) are copied, because `verif_vm.v` is tied to `vm.c`'s Clight program.

### What the proof needed beyond the plan

1. **`function_pointers` before `start_function`** in every function, as in stage 1.
2. **The `vmenv` record,** because of the `WITH` limit.
3. **`push_map`.** A `replace` written with `list (val * val)` silently did nothing against the stack's `list (reptype t_entry)`, so a lemma at the right type is used instead.
4. **`table_entry_ptr`:** the table entry is a pointer, by conversion.
5. **A hand-written end of `vm_match` after each call.**
   - After the call, the remaining goal is a simple entailment: release the local context and cancel the rest. `entailer!` on it did not finish in 20 minutes, and three full checks ran for up to 2 hours before being found (entry 6).
   - Bisection with `Timeout` located it: the same `entailer!` timed out at 120 s even with the record's projections replaced first.
   - The tactic `finish_m` proves the entailment instead: `andp_right`, the pure part from the callee's postcondition, `data_at_data_at_` for the context, then `cancel`.
   - Why `entailer!` diverges there was not investigated.

## Cost, against the `switch` pilot

| Unit | Pilot, `switch` (`verif_vm.v`, entry m2) | Stage 2, tail calls (`verif_vm_tail.v`) |
|---|---|---|
| Proof lines (`vm/lemmas.py`; `VmFacts.v`, 267, reused by both) | 386 | 696 (19 lemmas, 0 automatic) |
| Clean check | 79.1 s | 273.1 s (`build_tail.sh` at `2714876`, 13:37:19Z; the first clean check, at `42f5d5e`, 273.7 s); `Print Assumptions` of the six lemmas 47.0 s |
| Longest single lemma | 79.1 s (`body_vm_match`, the whole slice) | 74.0 s (`body_h_str`) |
| Check time per lemma (`rocq compile -time`, 270.9 s in all) | — | `h_end` 4.6 s, `h_jump` 28.7 s, `h_push` 45.5 s, `h_fail` 60.0 s, `h_str` 74.0 s, `vm_match` 45.3 s, other 12.8 s |
| Check invocations | `VmFacts.v` 11 (7 failing); `verif_vm.v` about 65 | 47 logged, 35 failing (16 on scratch copies printing goals), plus the three runs that never ended |
| Session wall-clock | 1:49:50, of which about 35 min were lost to a hung command, and which includes writing `VmFacts.v` | 3:16:30 from the first check (10:06:10Z) to the last full check (13:22:40Z), of which about 1:40 were lost (entry 6): about 1:36 of work |
| Trusted lines (experiment #5's convention) | 7 (`t_op`, `t_entry`, `op_rep`, `entry_rep`, `byte_vals`) | 19 (see below) |
| Assumptions | VST's six axioms | VST's six axioms, for each of the six lemmas |

**Trusted lines (19).** Seven of them are the stage 1 kind:

- 10: `t_op`, `t_entry`, `t_ctx`, `t_handler`, `op_rep`, `entry_rep` and `byte_vals` (`verif_vm_tail.v:23-33`);
- 3: `ctx_val`, the context;
- 1: the `musttail` `#define` in `probe/tail.h`;
- `clightgen` counts as toolchain.

The other 5 are new: `table_vals` and `table`, which say what the dispatch table holds. With no `main` in `vm_tail.c`, the table's contents are `vm_match`'s precondition, together with `handlers_ptr`, rather than proved from the initial data as in stage 1. A production VM would discharge them as stage 1's `main` did.

**Comparison caveats** (plan, step 6):

- the pilot's wall-clock includes writing `VmFacts.v`, and this proof reused it;
- this proof came second, after the pilot and stage 1, both of which favour it;
- the 1:40 lost to the runaway checks is not proof work, but it is session wall-clock and counts against the cap.

**Reading.** On the five-operation slice, the tail-call shape costs about 1.8 times the proof lines and 3.5 times the clean-check time of the `switch` shape, plus the dispatch boilerplate, repeated in four handlers and `vm_match`. The work does split into handler lemmas of 5-74 s each, where the full `switch` proof is a single 611 s lemma (`2026-12-02-exp-10-m3-vst-full.md`). That split is what step 6 expected to matter for the production VM; it comes at a higher total.

## Negative controls

Two mutants of `vm_tail.c` must fail the same proof (`build_tail.sh`, `negative.log`):

- **retry** (`h_fail` tests `retries > lim`): fails, at `verif_vm_tail.v:422`. With `>`, the retry branch is unreachable (`rt < lim` gives `rt + 1 <= lim`), `entailer!` closes it by contradiction, and the next tactic finds no goal. The flawed case, `rt + 1 = lim`, would surface later, where `at_state_pop` needs `rt + 1 < lim`.
- **push** (`h_push` stores `pos + 1` as the alternative's position): fails, at `verif_vm_tail.v:535`. The mutated store raises its own side goal (no overflow in `pos + 1`) where the script expects the stack's new contents, so the `rewrite` finds nothing.

**What the controls show.** Both fail at the first point where the script meets the changed code, not at the obligation that the change breaks. That is weaker evidence than stage 1's control, which failed at a bound that cannot be proved (entry 5). Both mutants are wrong, and the proof does reject them, but these failures alone do not show that the specification is what rejects them.

Raw output: `2026-12-17-exp-10-tail-s2-raw/vst/` (`build.log`, `axioms.txt`, `frozen.txt`, `negative.log`), `vst-42f5d5e/` (the first clean check, with only the retry control), `lemma-times.txt`, and `invocations.part`.
