# Experiment #10 follow-up (issue #46), entry 4: VST proof of the probe (question 3)

**What.** Plan step 4: the probe proved in VST 2.17 against a pure interpreter, `run_spec`. The proof covers:

- both handlers, which call each other through the table;
- the entry function `run`, with its local `struct ctx`;
- `main`, with the table taken from the program's initial data;
- `prog_correct : semax_prog prog tt Vprog Gprog`.

It is checked cleanly by `lab/10-tail-call-dispatch/build.sh`, followed by a negative control.

**Why.** Question 3 of issue #46: can VST prove handlers that call each other through a table of function pointers, including the table's initialisation?

## Result

**Answer to question 3: yes.** `prog_correct` holds for the whole program, with only VST's six standard axioms. `main`'s precondition is `main_pre`, so the table's contents come from the initial data, not from an assumption.

| Measure | Value |
|---|---|
| Clean check (`build.sh`, 09:38:05Z) | `clightgen` 50 ms, `probe.v` 1.0 s, `ProbeSpec.v` 0.8 s, `verif_probe.v` 46.0 s, `Print Assumptions` 10.8 s |
| `Print Assumptions prog_correct` | `ClassicalDedekindReals.sig_not_dec`, `sig_forall_dec`, `prop_ext`, `functional_extensionality_dep`, `Classical_Prop.classic`, `Ensembles.Extensionality_Ensembles` |
| Negative control (`STEP` to `pc + 2`) | `verif_probe.v` fails in `body_h_step`, at the load of `code[pc]`, whose index can no longer be shown in range |
| Proof lines (`lab/10-generated-code/vm/lemmas.py`) | 305: `ProbeSpec.v` 62 (8 lemmas), `verif_probe.v` 243 (9 lemmas) |
| Development | 09:12:57-09:34:28Z (21:31 of session wall-clock); 38 check invocations, 26 failing. 19 of the 38 were on scratch copies that print goals (`invocations.tsv`) |
| Trusted lines | the `musttail` `#define` in `probe/tail.h` (entry 2) |

## How the proof is built

- **Specifications.**
  - `h_step` and `h_jump` share one specification, instantiated with the opcode each handles: the handler returns `run_spec code pc acc fuel` and leaves memory unchanged.
  - The precondition holds `wf code` (opcodes 0 or 1, arguments that fit an `int`, jump targets in range, no `STEP` in the last slot) and the table as `data_at Ews (tarray (tptr t_handler) 2) [gv _h_step; gv _h_jump] (gv _handlers)`.
- **The table.** It holds no `func_ptr` facts, which would make the specification refer to itself. Each body loads `f = handlers[op]`, splits on the opcode, and obtains the callee's `func_ptr` from `Gprog` with `make_func_ptr`. Mutual recursion is then ordinary `forward_call`, and no induction is needed: VST proves partial correctness.
- **`main`.** `main_pre` gives the table as two pieces: a `data_at` of the first entry and a `mapsto` at offset 8. The lemma `table_init` assembles them, following VST's `progs64/verif_object.v` with `split2_data_at_Tarray_app` and `data_at_singleton_array_eq` for the array, as plan step 4.5 says.
- **Fuel.** The lemma `run_main` shows that 100,000,000 units of fuel give 50,000,000, without unfolding a unary 10^8: induction on k over `2 * k`, then `Z2Nat.inj_mul`.

**What the proof needed that the plan did not foresee** (each is commented in `verif_probe.v`):

1. **`function_pointers` before `start_function`.** The handlers' and `run`'s only call goes through a pointer, so `start_function` took each for a leaf function and dropped Delta's function specifications, which `make_func_ptr` then could not find. The Fable plan review had stated that this would not happen, because "every function here calls"; a call through a pointer does not count.
2. **`isptr (gv _h_step)` and `isptr (gv _h_jump)`** are in the preconditions of the handlers and `run`. The table load's type check needs them, and `main` establishes them from `func_ptr` (`func_ptr'_isptr`), so nothing is left assumed.
3. **`forget (gv _h_step)` and `forget (gv _h_jump)`** in the table load's side goal. There, `entailer!` rejects global names that are functions ("not mentioned in your type-context").
4. **`func_ptr'_emp`** (`floyd/forward.v:48`) drops the callee's `func_ptr'` from the frame before the return.
5. **`#[export] Existing Instance NullExtension.Espec`**, so that `semax_prog prog tt …` type-checks.

## Limits

- **Two handlers sharing one simple specification flatter the proof** (plan, "Risks"). Stage 2 measures the cost on the five-operation slice.
- **The proof is about Clight,** where the handlers' calls are ordinary calls. Stack depth is entry 3's business.

Raw output: `2026-12-17-exp-10-tail-s1-raw/vst/`:

- `build.log`, `axioms.txt`, `frozen.txt` and `negative.log`;
- `invocations.part`, the development checks, also copied into `lab/10-tail-call-dispatch/invocations.tsv`.
