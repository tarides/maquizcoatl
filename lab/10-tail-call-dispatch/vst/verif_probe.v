(* Issue #46, stage 1: VST proof of the probe (probe/probe.c, frozen,
   sha256 4e0efc10...6c31), translated by clightgen -normalize
   (plans/10-tail-call-dispatch.md, step 4).

   Both handlers share one specification, instantiated with the opcode
   they handle.  The table is described by the values it holds,
   gv _h_step and gv _h_jump, not by func_ptr facts, which would make the
   handler specification refer to itself; each body obtains the callee's
   func_ptr from Gprog with make_func_ptr.

   What the proof needed beyond the plan:
   - function_pointers before start_function in every function whose
     only call goes through a pointer: otherwise start_function takes it
     for a leaf function and drops the specifications make_func_ptr needs;
   - isptr (gv _h_step) and isptr (gv _h_jump) in the preconditions, which
     main establishes from func_ptr; the table load needs them;
   - forget (gv _h_step), (gv _h_jump) in the table load's side goals,
     where entailer! rejects global names that are functions;
   - func_ptr'_emp, to drop the callee's func_ptr after the call;
   - table_init, which assembles the table's data_at from the two pieces
     main_pre gives for its Init_addrof initialiser. *)
Require Import VST.floyd.proofauto.
From S Require Import ProbeSpec.
Require Import S.probe.
#[export] Existing Instance NullExtension.Espec.
#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
Definition Vprog : varspecs. mk_varspecs prog. Defined.
Local Open Scope Z.

Definition t_op := Tstruct _op noattr.
Definition t_ctx := Tstruct _ctx noattr.
Definition t_handler :=
  Tfunction (tptr t_ctx :: tint :: tuint :: tint :: nil) tuint cc_default.

Definition op_rep (o : operation) : reptype t_op :=
  (Vint (Int.repr (fst o)), Vint (Int.repr (snd o))).

Definition table (gv : globals) : mpred :=
  data_at Ews (tarray (tptr t_handler) 2) [gv _h_step; gv _h_jump] (gv _handlers).

Definition handler_spec (id : ident) (opc : Z) : ident * funspec :=
 DECLARE id
  WITH gv : globals, shc : share, c : val, shk : share, k : val,
       code : list operation, pc : Z, acc : Z, fuel : Z
  PRE [ tptr t_ctx, tint, tuint, tint ]
    PROP (readable_share shc; readable_share shk; wf code;
          0 <= pc < Zlength code; fst (Znth pc code) = opc;
          0 <= fuel <= Int.max_signed;
          isptr (gv _h_step); isptr (gv _h_jump))
    PARAMS (c; Vint (Int.repr pc); Vint (Int.repr acc); Vint (Int.repr fuel))
    GLOBALS (gv)
    SEP (data_at shc t_ctx (k, Vint (Int.repr (Zlength code))) c;
         data_at shk (tarray t_op (Zlength code)) (map op_rep code) k;
         table gv)
  POST [ tuint ]
    PROP ()
    RETURN (Vint (Int.repr (run_spec code pc acc (Z.to_nat fuel))))
    SEP (data_at shc t_ctx (k, Vint (Int.repr (Zlength code))) c;
         data_at shk (tarray t_op (Zlength code)) (map op_rep code) k;
         table gv).

(* Unfolded, so that the tactics that compute over Gprog see each name. *)
Definition h_step_spec := Eval unfold handler_spec in handler_spec _h_step 0.
Definition h_jump_spec := Eval unfold handler_spec in handler_spec _h_jump 1.

Definition run_fn_spec :=
 DECLARE _run
  WITH gv : globals, shk : share, k : val, code : list operation, fuel : Z
  PRE [ tptr t_op, tint, tint ]
    PROP (readable_share shk; wf code; 0 <= fuel <= Int.max_signed;
          isptr (gv _h_step); isptr (gv _h_jump))
    PARAMS (k; Vint (Int.repr (Zlength code)); Vint (Int.repr fuel))
    GLOBALS (gv)
    SEP (data_at shk (tarray t_op (Zlength code)) (map op_rep code) k; table gv)
  POST [ tuint ]
    PROP ()
    RETURN (Vint (Int.repr (run_spec code 0 0 (Z.to_nat fuel))))
    SEP (data_at shk (tarray t_op (Zlength code)) (map op_rep code) k; table gv).

Definition main_spec :=
 DECLARE _main
  WITH gv : globals
  PRE [] main_pre prog tt gv
  POST [ tint ] PROP () RETURN (Vint (Int.repr 0)) SEP (TT).

Definition Gprog : funspecs := [h_step_spec; h_jump_spec; run_fn_spec; main_spec].

(* The dispatch: the opcode read from code[pc] selects the table entry,
   and that entry's specification is the one of the handler for it. *)
Lemma opcode_cases : forall code pc, wf code -> 0 <= pc < Zlength code ->
  fst (Znth pc code) = 0 \/ fst (Znth pc code) = 1.
Proof. intros. destruct (wf_op code pc) as [_ [H1 | [H1 _]]]; auto. Qed.

(* The fields of code[i], as VST's loads present them. *)
Lemma op_rep_snd : forall code i, 0 <= i < Zlength code ->
  (let (_, y) := Znth i (map op_rep code) in y) = Vint (Int.repr (snd (Znth i code))).
Proof. intros. rewrite Znth_map by lia. reflexivity. Qed.

Lemma op_rep_fst : forall code i, 0 <= i < Zlength code ->
  (let (x, _) := Znth i (map op_rep code) in x) = Vint (Int.repr (fst (Znth i code))).
Proof. intros. rewrite Znth_map by lia. reflexivity. Qed.

Lemma body_h_step : semax_body Vprog Gprog f_h_step h_step_spec.
Proof.
  (* The only call goes through a pointer, so start_function would take
     h_step for a leaf function and drop Delta's specifications, which
     make_func_ptr needs. *)
  function_pointers.
  start_function.
  rename H into Hwf, H0 into Hpc, H1 into Hopc, H2 into Hfuel, H3 into Hps, H4 into Hpj.
  destruct (wf_op code pc Hwf Hpc) as [Ha _].
  assert (Hlen : 1 <= Zlength code <= Int.max_signed) by apply Hwf.
  forward_if.
  { forward. }
  forward.
  forward.
  forward.
  { entailer!. rewrite op_rep_snd by lia. simpl. auto. }
  rewrite op_rep_snd by lia.
  forward.
  forward.
  assert (Hn := wf_step_next code pc Hwf Hpc Hopc).
  forward.
  { entailer!. rewrite op_rep_fst by lia. simpl. auto. }
  rewrite op_rep_fst by lia.
  destruct (wf_op code (pc + 1) Hwf Hn) as [_ Hop].
  unfold table.
  forward.
  { forget (gv _h_step) as p0. forget (gv _h_jump) as p1.
    entailer!. destruct Hop as [Ho | [Ho _]]; rewrite Ho;
    [change (Znth 0 [p0; p1]) with p0 | change (Znth 1 [p0; p1]) with p1];
    apply isptr_is_pointer_or_null; auto. }
  fold (table gv).
  destruct (opcode_cases code (pc + 1) Hwf Hn) as [Ho | Ho]; rewrite Ho.
  - replace (Znth 0 [gv _h_step; gv _h_jump]) with (gv _h_step) by reflexivity.
    make_func_ptr _h_step.
    forward_call (gv, shc, c, shk, k, code, pc + 1, acc + snd (Znth pc code), fuel - 1).
    forward.
    sep_apply func_ptr'_emp.
    entailer!.
    rewrite (Z2Nat_pred fuel) by lia. rewrite run_spec_S.
    destruct (Z.eq_dec (fst (Znth pc code)) 0); [reflexivity | contradiction].
  - replace (Znth 1 [gv _h_step; gv _h_jump]) with (gv _h_jump) by reflexivity.
    make_func_ptr _h_jump.
    forward_call (gv, shc, c, shk, k, code, pc + 1, acc + snd (Znth pc code), fuel - 1).
    forward.
    sep_apply func_ptr'_emp.
    entailer!.
    rewrite (Z2Nat_pred fuel) by lia. rewrite run_spec_S.
    destruct (Z.eq_dec (fst (Znth pc code)) 0); [reflexivity | contradiction].
Qed.

Lemma body_h_jump : semax_body Vprog Gprog f_h_jump h_jump_spec.
Proof.
  function_pointers.
  start_function.
  rename H into Hwf, H0 into Hpc, H1 into Hopc, H2 into Hfuel, H3 into Hps, H4 into Hpj.
  destruct (wf_op code pc Hwf Hpc) as [Ha Hk].
  assert (Hlen : 1 <= Zlength code <= Int.max_signed) by apply Hwf.
  destruct Hk as [Hk | [_ Ht]]; [exfalso; lia |].
  forward_if.
  { forward. }
  forward.
  forward.
  forward.
  { entailer!. rewrite op_rep_snd by lia. simpl. auto. }
  rewrite op_rep_snd by lia.
  set (t := snd (Znth pc code)) in *.
  forward.
  { entailer!. rewrite op_rep_fst by lia. simpl. auto. }
  rewrite op_rep_fst by lia.
  destruct (wf_op code t Hwf Ht) as [_ Hop].
  unfold table.
  forward.
  { forget (gv _h_step) as p0. forget (gv _h_jump) as p1.
    entailer!. destruct Hop as [Ho | [Ho _]]; rewrite Ho;
    [change (Znth 0 [p0; p1]) with p0 | change (Znth 1 [p0; p1]) with p1];
    apply isptr_is_pointer_or_null; auto. }
  fold (table gv).
  destruct (opcode_cases code t Hwf Ht) as [Ho | Ho]; rewrite Ho.
  - replace (Znth 0 [gv _h_step; gv _h_jump]) with (gv _h_step) by reflexivity.
    make_func_ptr _h_step.
    forward_call (gv, shc, c, shk, k, code, t, acc, fuel - 1).
    forward.
    sep_apply func_ptr'_emp.
    entailer!.
    rewrite (Z2Nat_pred fuel) by lia. rewrite run_spec_S.
    destruct (Z.eq_dec (fst (Znth pc code)) 0); [lia | reflexivity].
  - replace (Znth 1 [gv _h_step; gv _h_jump]) with (gv _h_jump) by reflexivity.
    make_func_ptr _h_jump.
    forward_call (gv, shc, c, shk, k, code, t, acc, fuel - 1).
    forward.
    sep_apply func_ptr'_emp.
    entailer!.
    rewrite (Z2Nat_pred fuel) by lia. rewrite run_spec_S.
    destruct (Z.eq_dec (fst (Znth pc code)) 0); [lia | reflexivity].
Qed.

Lemma body_run : semax_body Vprog Gprog f_run run_fn_spec.
Proof.
  function_pointers.
  start_function.
  rename H into Hwf, H0 into Hfuel, H1 into Hps, H2 into Hpj.
  assert (Hlen : 1 <= Zlength code <= Int.max_signed) by apply Hwf.
  assert (H0r : 0 <= 0 < Zlength code) by lia.
  forward.
  forward.
  forward.
  { entailer!. rewrite op_rep_fst by lia. simpl. auto. }
  rewrite op_rep_fst by lia.
  destruct (wf_op code 0 Hwf H0r) as [_ Hop].
  unfold table.
  forward.
  { forget (gv _h_step) as p0. forget (gv _h_jump) as p1.
    entailer!. destruct Hop as [Ho | [Ho _]]; rewrite Ho;
    [change (Znth 0 [p0; p1]) with p0 | change (Znth 1 [p0; p1]) with p1];
    apply isptr_is_pointer_or_null; auto. }
  fold (table gv).
  destruct (opcode_cases code 0 Hwf H0r) as [Ho | Ho]; rewrite Ho.
  - replace (Znth 0 [gv _h_step; gv _h_jump]) with (gv _h_step) by reflexivity.
    make_func_ptr _h_step.
    forward_call (gv, Tsh, v_c, shk, k, code, 0, 0, fuel).
    forward.
    sep_apply func_ptr'_emp.
    entailer!.
  - replace (Znth 1 [gv _h_step; gv _h_jump]) with (gv _h_jump) by reflexivity.
    make_func_ptr _h_jump.
    forward_call (gv, Tsh, v_c, shk, k, code, 0, 0, fuel).
    forward.
    sep_apply func_ptr'_emp.
    entailer!.
Qed.

Lemma table_init : forall gv,
  headptr (gv _handlers) -> isptr (gv _h_step) -> isptr (gv _h_jump) ->
  data_at Ews (tptr t_handler) (offset_val 0 (gv _h_step)) (gv _handlers) *
  mapsto Ews (tptr t_handler) (offset_val 8 (gv _handlers)) (offset_val 0 (gv _h_jump))
  |-- table gv.
Proof.
  intros gv Hh Hs Hj.
  rewrite !isptr_offset_val_zero by auto.
  assert (Hfc : field_compatible (tarray (tptr t_handler) 2) [] (gv _handlers)).
  { apply headptr_field_compatible; auto; try reflexivity; try (simpl; rep_lia).
    apply align_compatible_rec_Tarray. intros i Hi.
    eapply align_compatible_rec_by_value; [reflexivity |].
    simpl. unfold Archi.align_int64. simpl. exists i. lia. }
  unfold table.
  change [gv _h_step; gv _h_jump] with ([gv _h_step] ++ [gv _h_jump]).
  rewrite (split2_data_at_Tarray_app 1 2) by reflexivity.
  rewrite (data_at_singleton_array_eq Ews (tptr t_handler) (gv _h_step) [gv _h_step] (gv _handlers) eq_refl).
  replace (2 - 1) with 1 by lia.
  rewrite (data_at_singleton_array_eq Ews (tptr t_handler) (gv _h_jump) [gv _h_jump] _ eq_refl).
  rewrite field_address0_offset by auto with field_compatible.
  erewrite mapsto_data_at'; [cancel | reflexivity | reflexivity | | apply JMeq_refl].
  pose proof (field_compatible_cons_Tarray 1 _ (tptr t_handler) 2 noattr [] _ eq_refl Hfc
                ltac:(lia)) as H1.
  apply field_compatible_nested_field in H1. exact H1.
Qed.

Lemma body_main : semax_body Vprog Gprog f_main main_spec.
Proof.
  start_function.
  fold noattr cc_default.
  make_func_ptr _h_step. make_func_ptr _h_jump.
  assert_PROP (isptr (gv _h_step) /\ isptr (gv _h_jump) /\ headptr (gv _handlers))
    as Hp by entailer!.
  destruct Hp as [Hs [Hj Hh]].
  sep_apply func_ptr'_emp. sep_apply func_ptr'_emp.
  sep_apply (table_init gv Hh Hs Hj).
  forward. forward. forward. forward.
  replace_SEP 1 (data_at Tsh (tarray t_op (Zlength prog_code)) (map op_rep prog_code) v_prog).
  { entailer!. }
  forward_call (gv, Tsh, v_prog, prog_code, 100000000).
  { apply wf_prog_code. }
  rewrite run_main.
  forward_if.
  - forward. entailer!.
  - contradiction.
Qed.

Lemma prog_correct : semax_prog prog tt Vprog Gprog.
Proof.
  prove_semax_prog.
  semax_func_cons body_h_step.
  semax_func_cons body_h_jump.
  semax_func_cons body_run.
  semax_func_cons body_main.
Qed.
