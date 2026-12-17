(* Issue #46, stage 2: VST proof of vm/vm_tail.c (frozen, sha256
   9ee1adb5...8ebb), translated by clightgen -normalize, against the pilot's
   postcondition vm_post_slice (lab/10-generated-code/vm/rocq/Spec.v),
   reusing VmFacts.v unchanged (plans/10-tail-call-dispatch.md, step 6).

   Each handler's precondition is the pilot's loop invariant (verif_vm.v,
   forward_loop in body_vm_match), stated by at_state for the state reached
   after j steps, plus what the handler needs of the current instruction
   (kind_ok): its opcode, or, for h_fail, that the step fails.  Its
   postcondition is vm_post_slice of the final result.  The handlers call
   each other through the table, described by its values as in stage 1
   (verif_probe.v). *)
Require Import VST.floyd.proofauto.
From S Require Import Syntax Vm Spec VmFacts.
Require Import S.vm_tail.
#[export] Existing Instance NullExtension.Espec.
#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
Definition Vprog : varspecs. mk_varspecs prog. Defined.
Local Open Scope Z.

(* ---- the C data (as in the pilot's verif_vm.v, plus the context) ---- *)

Definition t_op := Tstruct _vm_op noattr.
Definition t_entry := Tstruct _vm_entry noattr.
Definition t_ctx := Tstruct _vm_ctx noattr.
Definition t_handler :=
  Tfunction (tptr t_ctx :: tint :: tint :: tint :: tint :: nil) tint cc_default.

Definition op_rep (o : operation) : reptype t_op :=
  let '(c, a, b) := o in (Vint (Int.repr c), (Vint (Int.repr a), Vint (Int.repr b))).
Definition entry_rep (e : Z * Z) : reptype t_entry :=
  (Vint (Int.repr (fst e)), Vint (Int.repr (snd e))).
Definition byte_vals (l : list Z) : list val := map Vint (map Int.repr l).

Definition op_ok (o : operation) : Prop :=
  let '(c, a, b) := o in
  Int.min_signed <= c <= Int.max_signed /\ Int.min_signed <= a <= Int.max_signed /\
  Int.min_signed <= b <= Int.max_signed.

Definition entry_ok (start len : Z) (e : Z * Z) : Prop :=
  0 <= fst e <= max_int /\ start <= snd e <= len.

Abbreviation ctx_val code_p ncode strs_p subj_p len start stack_p cap lim :=
  ((code_p, (Vint (Int.repr ncode), (strs_p, (subj_p, (Vint (Int.repr len),
    (Vint (Int.repr start), (stack_p, (Vint (Int.repr cap), Vint (Int.repr lim))))))))) : reptype t_ctx).

Definition table_vals (gv : globals) : list val :=
  [gv _h_str; gv _h_push; gv _h_jump; gv _h_fail; gv _h_fail;
   gv _h_fail; gv _h_fail; gv _h_fail; gv _h_fail; gv _h_end].

Definition table (gv : globals) : mpred :=
  data_at Ews (tarray (tptr t_handler) 10) (table_vals gv) (gv _vm_handlers).

Definition handlers_ptr (gv : globals) : Prop :=
  isptr (gv _h_str) /\ isptr (gv _h_push) /\ isptr (gv _h_jump) /\
  isptr (gv _h_fail) /\ isptr (gv _h_end).

(* ---- the pure facts ---- *)

(* vm_match's precondition in the pilot (vm_match_spec). *)
Definition vm_ok (code : list operation) (cs : list instr) (pool subj : list Z)
                 (start nregs cap lim : Z) : Prop :=
  decode pool code = Some cs /\ Forall slice_instr cs /\ Forall op_ok code /\
  Zlength code <= max_int /\ Zlength pool <= max_int /\ bytes_ok pool /\ bytes_ok subj /\
  0 <= start <= Zlength subj /\ Zlength subj <= max_int /\
  0 <= cap <= max_int /\ 1 <= lim <= max_int /\ 0 <= nregs <= max_int.

(* The pilot's loop invariant: after j steps of experiment #9's VM from
   init start, the state is (pc, pos, stk_of l), with rt retries counted;
   nj is the number of unused stack entries. *)
Definition at_state (cs : list instr) (subj : list Z) (start cap lim : Z) (j : nat)
                    (pc pos : Z) (l : list (Z * Z)) (nj rt : Z) : Prop :=
  exec j cs (nat_of subj) (init (Z.to_nat start)) =
    Some (St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l)) /\
  retries j cs (nat_of subj) (init (Z.to_nat start)) = Z.to_nat rt /\
  0 <= rt < lim /\ 0 <= pc <= max_int /\ start <= pos <= Zlength subj /\
  Zlength l + nj = cap /\ Forall (entry_ok start (Zlength subj)) l.

(* What a handler needs of the current instruction: opcode k at pc, or,
   for h_fail (k = 3), that the current step fails. *)
Definition kind_ok (k : Z) (code : list operation) (cs : list instr) (subj : list Z)
                   (pc pos : Z) (l : list (Z * Z)) : Prop :=
  if Z.eq_dec k 3
  then fail_step cs (nat_of subj) (St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l)) = true
  else 0 <= pc < Zlength code /\ fst (fst (Znth pc code)) = k.

Lemma vm_ok_instr : forall code cs pool subj start nregs cap lim pc,
  vm_ok code cs pool subj start nregs cap lim -> 0 <= pc < Zlength code ->
  exists i, nth_error cs (Z.to_nat pc) = Some i /\
            decode_op pool (Znth pc code) = Some i /\ slice_instr i.
Proof.
  intros until pc. intros [Hd [Hs _]] Hpc.
  destruct (decode_nth pool code cs (Z.to_nat pc) Hd) as [i [_ [Hdec Hnth]]].
  { rewrite Zlength_correct in Hpc. lia. }
  exists i. split; [exact Hnth |]. split.
  - rewrite <- Hdec. f_equal. unfold Znth. destruct (Z_lt_dec pc 0); [lia | reflexivity].
  - rewrite Forall_forall in Hs. apply Hs. eapply nth_error_In; eauto.
Qed.

Lemma vm_ok_op : forall code cs pool subj start nregs cap lim pc,
  vm_ok code cs pool subj start nregs cap lim -> 0 <= pc < Zlength code -> op_ok (Znth pc code).
Proof.
  intros until pc. intros (_ & _ & Ho & _) Hpc. apply Forall_Znth; auto.
Qed.

Lemma fail_out_of_code : forall code cs pool subj start nregs cap lim pc pos l,
  vm_ok code cs pool subj start nregs cap lim -> 0 <= pc -> Zlength code <= pc ->
  kind_ok 3 code cs subj pc pos l.
Proof.
  intros until l. intros [Hd _] H0 H1. unfold kind_ok. destruct (Z.eq_dec 3 3); [| congruence].
  unfold fail_step. rewrite (decode_nth_none pool code cs (Z.to_nat pc) Hd); auto.
  rewrite Zlength_correct in H1. lia.
Qed.

(* The dispatch: an opcode in the code is 0, 1, 2, 3 or 9, and the handler
   the table gives for it finds what it needs. *)
Lemma dispatch_kind : forall code cs pool subj start nregs cap lim pc pos l,
  vm_ok code cs pool subj start nregs cap lim -> 0 <= pc < Zlength code ->
  (fst (fst (Znth pc code)) = 0 \/ fst (fst (Znth pc code)) = 1 \/
   fst (fst (Znth pc code)) = 2 \/ fst (fst (Znth pc code)) = 3 \/
   fst (fst (Znth pc code)) = 9) /\
  kind_ok (fst (fst (Znth pc code))) code cs subj pc pos l.
Proof.
  intros until l. intros Hok Hpc.
  destruct (vm_ok_instr _ _ _ _ _ _ _ _ _ Hok Hpc) as [i [Hn [Hdec Hsl]]].
  unfold kind_ok.
  destruct (Znth pc code) as [[c a] b] eqn:E. simpl fst.
  destruct (decode_slice_cases pool c a b i Hdec Hsl)
    as [[-> _] | [[-> _] | [[-> _] | [[-> ->] | [-> _]]]]];
    (split; [lia |]); destruct (Z.eq_dec _ 3); try lia;
    try (split; [lia | rewrite E; reflexivity]).
  unfold fail_step. rewrite Hn. reflexivity.
Qed.

Lemma at_state_step : forall cs subj start cap lim j pc pos l nj rt pc' pos' l' nj',
  at_state cs subj start cap lim j pc pos l nj rt ->
  step cs (nat_of subj) (St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l)) =
    Next (St (Z.to_nat pc') (Z.to_nat pos') [] (stk_of l')) ->
  fail_step cs (nat_of subj) (St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l)) = false ->
  0 <= pc' <= max_int -> start <= pos' <= Zlength subj ->
  Zlength l' + nj' = cap -> Forall (entry_ok start (Zlength subj)) l' ->
  at_state cs subj start cap lim (S j) pc' pos' l' nj' rt.
Proof.
  intros until nj'. intros (He & Hr & Hrt & _) Hs Hf Hpc Hpos Hl Hok.
  split; [eapply exec_snoc; eauto |].
  split; [rewrite (retries_snoc _ _ _ _ _ He), Hf, Hr; lia |].
  repeat split; auto; lia.
Qed.

Lemma at_state_pop : forall cs subj start cap lim j pc pos l0 e nj rt,
  at_state cs subj start cap lim j pc pos (l0 ++ [e]) nj rt ->
  fail_step cs (nat_of subj) (St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of (l0 ++ [e]))) = true ->
  rt + 1 < lim ->
  at_state cs subj start cap lim (S j) (fst e) (snd e) l0 (nj + 1) (rt + 1).
Proof.
  intros until rt. intros (He & Hr & Hrt & Hpc & Hpos & Hl & Hok) Hf Hlim.
  rewrite Forall_app in Hok. destruct Hok as [Hok1 Hok2].
  apply Forall_inv in Hok2. destruct Hok2 as [He1 He2].
  split.
  { eapply exec_snoc; eauto. rewrite (fail_step_step _ _ _ _ _ _ Hf). unfold fail.
    rewrite pop_stk_of_snoc. reflexivity. }
  split; [rewrite (retries_snoc _ _ _ _ _ He), Hf, Hr; lia |].
  rewrite Zlength_app, Zlength_cons, Zlength_nil in Hl.
  repeat split; auto; lia.
Qed.

(* From the pilot's verif_vm.v: the stack array and the byte arrays. *)
Lemma bytes_Znth : forall l i, bytes_ok l -> 0 <= i < Zlength l -> 0 <= Znth i l <= 255.
Proof.
  intros. unfold bytes_ok in H. rewrite Forall_forall in H. apply H. apply Znth_In. auto.
Qed.

Lemma upd_mid_map : forall {d : Inhabitant (reptype t_entry)} (l : list (Z * Z)) x junk v,
  upd_Znth (Zlength l) (map entry_rep l ++ x :: junk) v = map entry_rep l ++ v :: junk.
Proof.
  intros. rewrite <- (Zlength_map _ _ entry_rep l).
  rewrite upd_Znth_app2 by (rewrite Zlength_cons; pose proof (Zlength_nonneg junk); lia).
  rewrite Z.sub_diag. rewrite upd_Znth0. reflexivity.
Qed.

Lemma Znth_mid_map : forall {d : Inhabitant (reptype t_entry)} (l : list (Z * Z)) x junk,
  Znth (Zlength l) (map entry_rep l ++ x :: junk) = x.
Proof.
  intros. rewrite <- (Zlength_map _ _ entry_rep l).
  rewrite app_Znth2 by lia. rewrite Z.sub_diag. apply Znth_0_cons.
Qed.

(* The pushed entry joins the list, at the type of the stack's contents. *)
Lemma push_map : forall (l : list (Z * Z)) a p (junk : list (reptype t_entry)),
  map entry_rep l ++ ((Vint (Int.repr a), Vint (Int.repr p)) : reptype t_entry) :: junk =
  map entry_rep (l ++ [(a, p)]) ++ junk.
Proof. intros. rewrite map_app, <- app_assoc. reflexivity. Qed.

Lemma Znth_nth_Z : forall (l : list Z) i, 0 <= i -> Znth i l = nth (Z.to_nat i) l 0.
Proof. intros. unfold Znth. destruct (Z_lt_dec i 0); [lia | reflexivity]. Qed.

(* The caller's uninitialised stack, as the handlers see it at step 0. *)
Lemma stack_init : forall cap p, 0 <= cap ->
  data_at_ Ews (tarray t_entry cap) p |--
  data_at Ews (tarray t_entry cap) (map entry_rep [] ++ Zrepeat (default_val t_entry) cap) p.
Proof. intros. unfold data_at_. simpl app. entailer!. Qed.

(* ---- specifications ---- *)

(* The constants of one vm_match call, bundled: VST's WITH notation takes at
   most about 20 binders. *)
Record vmenv := {
  e_code_p : val; e_code : list operation; e_cs : list instr;
  e_strs_p : val; e_pool : list Z; e_subj_p : val; e_subj : list Z;
  e_start : Z; e_nregs : Z; e_stack_p : val; e_cap : Z; e_lim : Z }.

Definition env_ok (e : vmenv) : Prop :=
  vm_ok (e_code e) (e_cs e) (e_pool e) (e_subj e) (e_start e) (e_nregs e) (e_cap e) (e_lim e).

Definition handler_spec (id : ident) (k : Z) : ident * funspec :=
 DECLARE id
  WITH gv : globals, cx : val, shx : share, shc : share, shs : share, e : vmenv,
       j : nat, pc : Z, pos : Z, l : list (Z * Z), junk : list (reptype t_entry), rt : Z
  PRE [ tptr t_ctx, tint, tint, tint, tint ]
    PROP (readable_share shx; readable_share shc; readable_share shs; env_ok e;
          at_state (e_cs e) (e_subj e) (e_start e) (e_cap e) (e_lim e) j pc pos l
                   (Zlength junk) rt;
          kind_ok k (e_code e) (e_cs e) (e_subj e) pc pos l; handlers_ptr gv)
    PARAMS (cx; Vint (Int.repr pc); Vint (Int.repr pos); Vint (Int.repr (Zlength l));
            Vint (Int.repr rt))
    GLOBALS (gv)
    SEP (data_at shx t_ctx (ctx_val (e_code_p e) (Zlength (e_code e)) (e_strs_p e) (e_subj_p e)
                                    (Zlength (e_subj e)) (e_start e) (e_stack_p e) (e_cap e)
                                    (e_lim e)) cx;
         data_at shc (tarray t_op (Zlength (e_code e))) (map op_rep (e_code e)) (e_code_p e);
         data_at shs (tarray tuchar (Zlength (e_pool e))) (byte_vals (e_pool e)) (e_strs_p e);
         data_at shs (tarray tuchar (Zlength (e_subj e))) (byte_vals (e_subj e)) (e_subj_p e);
         data_at Ews (tarray t_entry (e_cap e)) (map entry_rep l ++ junk) (e_stack_p e);
         table gv)
  POST [ tint ]
    EX r : Z,
    PROP (vm_post_slice (e_cs e) (Z.to_nat (e_nregs e)) (nat_of (e_subj e))
            (Z.to_nat (e_start e)) (Z.to_nat (e_lim e)) (Z.to_nat (e_cap e)) r)
    RETURN (Vint (Int.repr r))
    SEP (data_at shx t_ctx (ctx_val (e_code_p e) (Zlength (e_code e)) (e_strs_p e) (e_subj_p e)
                                    (Zlength (e_subj e)) (e_start e) (e_stack_p e) (e_cap e)
                                    (e_lim e)) cx;
         data_at shc (tarray t_op (Zlength (e_code e))) (map op_rep (e_code e)) (e_code_p e);
         data_at shs (tarray tuchar (Zlength (e_pool e))) (byte_vals (e_pool e)) (e_strs_p e);
         data_at shs (tarray tuchar (Zlength (e_subj e))) (byte_vals (e_subj e)) (e_subj_p e);
         data_at_ Ews (tarray t_entry (e_cap e)) (e_stack_p e);
         table gv).

(* Unfolded, so that the tactics that compute over Gprog see each name. *)
Definition h_str_spec := Eval unfold handler_spec in handler_spec _h_str 0.
Definition h_push_spec := Eval unfold handler_spec in handler_spec _h_push 1.
Definition h_jump_spec := Eval unfold handler_spec in handler_spec _h_jump 2.
Definition h_fail_spec := Eval unfold handler_spec in handler_spec _h_fail 3.
Definition h_end_spec := Eval unfold handler_spec in handler_spec _h_end 9.

(* The pilot's vm_match_spec, with the table (a global) and its entries'
   pointer facts added. *)
Definition vm_match_spec :=
 DECLARE _vm_match
  WITH gv : globals, shc : share, code_p : val, code : list operation, cs : list instr,
       shs : share, strs_p : val, pool : list Z, subj_p : val, subj : list Z,
       start : Z, regs_p : val, nregs : Z, stack_p : val, cap : Z, lim : Z
  PRE [ tptr t_op, tint, tptr tuchar, tint, tptr tuchar, tint, tint, tptr tint, tint,
        tptr t_entry, tint, tint ]
    PROP (readable_share shc; readable_share shs;
          vm_ok code cs pool subj start nregs cap lim; handlers_ptr gv)
    PARAMS (code_p; Vint (Int.repr (Zlength code)); strs_p; Vint (Int.repr (Zlength pool));
            subj_p; Vint (Int.repr (Zlength subj)); Vint (Int.repr start); regs_p;
            Vint (Int.repr nregs); stack_p; Vint (Int.repr cap); Vint (Int.repr lim))
    GLOBALS (gv)
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at_ Ews (tarray t_entry cap) stack_p; table gv)
  POST [ tint ]
    EX r : Z,
    PROP (vm_post_slice cs (Z.to_nat nregs) (nat_of subj) (Z.to_nat start)
            (Z.to_nat lim) (Z.to_nat cap) r)
    RETURN (Vint (Int.repr r))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at_ Ews (tarray t_entry cap) stack_p; table gv).

Definition Gprog : funspecs :=
  [h_str_spec; h_push_spec; h_jump_spec; h_fail_spec; h_end_spec; vm_match_spec].

(* The bounds of env_ok, as hypotheses. *)
Ltac env_bounds Hok :=
  let Hb := fresh "Hb" in
  assert (Hb := Hok); unfold env_ok, vm_ok in Hb;
  destruct Hb as (_ & _ & _ & ?Hlc & ?Hlp & ?Hbp & ?Hbs & ?Hst & ?Hls & ?Hcap & ?Hlim & ?Hnr);
  unfold max_int in *.

(* ---- h_end ---- *)

Lemma body_h_end : semax_body Vprog Gprog f_h_end h_end_spec.
Proof.
  start_function.
  rename H into Hok, H0 into Hat, H1 into Hk, H2 into Hptr.
  unfold kind_ok in Hk. destruct (Z.eq_dec 9 3); [lia |]. destruct Hk as [Hpc Hk].
  destruct (vm_ok_instr _ _ _ _ _ _ _ _ _ Hok Hpc) as [i [Hn [Hdec Hsl]]].
  destruct (Znth pc (e_code e)) as [[c a] b] eqn:Eop. simpl in Hk. subst c.
  destruct (decode_slice_cases (e_pool e) 9 a b i Hdec Hsl)
    as [[? _] | [[? _] | [[? _] | [[? _] | [_ ->]]]]]; try lia.
  destruct Hat as (He & Hr & Hrt & Hpc' & Hpos & Hl & Hle).
  env_bounds Hok.
  forward.
  forward.
  Exists (pos - e_start e). entailer!.
  replace (pos - e_start e) with (Z.of_nat (Z.to_nat pos) - Z.of_nat (Z.to_nat (e_start e))) by lia.
  apply (post_match _ _ _ _ _ _ j (St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l)) (Z.to_nat pos)); auto.
  - rewrite (step_other _ _ _ _ _ _ Hn). reflexivity.
  - lia.
Qed.

(* ---- the dispatch, common to h_str, h_push, h_jump and h_fail ---- *)

(* A call through the table to handler h, then the return of its result. *)
Ltac call_through h W :=
  make_func_ptr h; forward_call W;
  let r := fresh "r" in Intros r; forward; sep_apply func_ptr'_emp; Exists r; entailer!.

(* The direct call to h_fail, then the return of its result. *)
Ltac call_fail W :=
  forward_call W; let r := fresh "r" in Intros r; forward; Exists r; entailer!.

(* The table entry for an opcode of the slice is a handler's address. *)
Lemma table_entry_ptr : forall gv o, handlers_ptr gv ->
  (o = 0 \/ o = 1 \/ o = 2 \/ o = 3 \/ o = 9) -> isptr (Znth o (table_vals gv)).
Proof.
  intros gv o (P0 & P1 & P2 & P3 & P9) [-> | [-> | [-> | [-> | ->]]]].
  - change (Znth 0 (table_vals gv)) with (gv _h_str); auto.
  - change (Znth 1 (table_vals gv)) with (gv _h_push); auto.
  - change (Znth 2 (table_vals gv)) with (gv _h_jump); auto.
  - change (Znth 3 (table_vals gv)) with (gv _h_fail); auto.
  - change (Znth 9 (table_vals gv)) with (gv _h_end); auto.
Qed.

(* The table load's side goal: the entry is a pointer. *)
Ltac table_side gv Ho Hptr :=
  entailer!; apply isptr_is_pointer_or_null, table_entry_ptr; auto.

(* ---- h_jump ---- *)

Lemma body_h_jump : semax_body Vprog Gprog f_h_jump h_jump_spec.
Proof.
  function_pointers.
  start_function.
  rename H into Hok, H0 into Hat, H1 into Hk, H2 into Hptr.
  unfold kind_ok in Hk. destruct (Z.eq_dec 2 3); [lia |]. destruct Hk as [Hpc Hk].
  destruct (vm_ok_instr _ _ _ _ _ _ _ _ _ Hok Hpc) as [i [Hn [Hdec Hsl]]].
  destruct (Znth pc (e_code e)) as [[c a] b] eqn:Eop. simpl in Hk. subst c.
  destruct (decode_slice_cases (e_pool e) 2 a b i Hdec Hsl)
    as [[? _] | [[? _] | [[_ [-> Ha]] | [[? _] | [? _]]]]]; try lia.
  env_bounds Hok.
  assert (Hat' : at_state (e_cs e) (e_subj e) (e_start e) (e_cap e) (e_lim e) (S j)
                          a pos l (Zlength junk) rt).
  { pose proof Hat as (_ & _ & _ & _ & Hpos & Hl & Hle).
    apply (at_state_step _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ Hat).
    - rewrite (step_other _ _ _ _ _ _ Hn). reflexivity.
    - unfold fail_step. rewrite Hn. reflexivity.
    - unfold max_int; lia.
    - lia.
    - exact Hl.
    - exact Hle. }
  forward.
  forward.
  { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
  rewrite Znth_map by lia. rewrite Eop. simpl.
  forward.
  forward_if.
  - (* a < ncode: dispatch on code[a] *)
    try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hpc2 : 0 <= a < Zlength (e_code e)) by lia.
    destruct (dispatch_kind _ _ _ _ _ _ _ _ a pos l Hok Hpc2) as [Ho Hk2].
    destruct (Znth a (e_code e)) as [[c2 a2] b2] eqn:Eo2. simpl in Ho, Hk2.
    forward.
    { entailer!. rewrite Znth_map by lia. rewrite Eo2. simpl. auto. }
    rewrite Znth_map by lia. rewrite Eo2. simpl.
    unfold table.
    forward.
    { table_side gv Ho Hptr. }
    fold (table gv).
    destruct Ho as [-> | [-> | [-> | [-> | ->]]]].
    + replace (Znth 0 (table_vals gv)) with (gv _h_str) by reflexivity.
      call_through _h_str (gv, cx, shx, shc, shs, e, S j, a, pos, l, junk, rt).
    + replace (Znth 1 (table_vals gv)) with (gv _h_push) by reflexivity.
      call_through _h_push (gv, cx, shx, shc, shs, e, S j, a, pos, l, junk, rt).
    + replace (Znth 2 (table_vals gv)) with (gv _h_jump) by reflexivity.
      call_through _h_jump (gv, cx, shx, shc, shs, e, S j, a, pos, l, junk, rt).
    + replace (Znth 3 (table_vals gv)) with (gv _h_fail) by reflexivity.
      call_through _h_fail (gv, cx, shx, shc, shs, e, S j, a, pos, l, junk, rt).
    + replace (Znth 9 (table_vals gv)) with (gv _h_end) by reflexivity.
      call_through _h_end (gv, cx, shx, shc, shs, e, S j, a, pos, l, junk, rt).
  - (* a >= ncode: as OP_FAIL *)
    try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hk3 : kind_ok 3 (e_code e) (e_cs e) (e_subj e) a pos l)
      by (apply (fail_out_of_code _ _ _ _ _ _ _ _ _ _ _ Hok); lia).
    call_fail (gv, cx, shx, shc, shs, e, S j, a, pos, l, junk, rt).
Qed.

(* ---- h_fail ---- *)

Lemma body_h_fail : semax_body Vprog Gprog f_h_fail h_fail_spec.
Proof.
  function_pointers.
  start_function.
  rename H into Hok, H0 into Hat, H1 into Hk, H2 into Hptr.
  unfold kind_ok in Hk. destruct (Z.eq_dec 3 3) as [_ |]; [| congruence]. rename Hk into Hfs.
  env_bounds Hok.
  pose proof Hat as (He & Hr & Hrt & Hpc0 & Hpos & Hl & Hle).
  set (s := nat_of (e_subj e)) in *.
  set (st := St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l)) in *.
  assert (Hstp : step (e_cs e) s st = fail (stk_of l) []) by (apply fail_step_step; exact Hfs).
  pose proof (retries_snoc _ _ _ _ _ He) as Hr1. fold st in Hr1. rewrite Hfs, Hr in Hr1.
  forward.
  forward.
  forward_if.
  { (* the retry limit *)
    forward. Exists (-17). entailer!.
    apply (post_retry _ _ _ _ _ _ _ (S j)). rewrite Hr1. lia. }
  forward_if.
  { (* popped the sentinel *)
    forward. Exists (-1). entailer!.
    destruct l as [| e0 l0]; [| rewrite Zlength_cons in *; pose proof (Zlength_nonneg l0); lia].
    apply (post_nomatch _ _ _ _ _ _ _ j st).
    - exact He.
    - rewrite Hstp. unfold fail. rewrite pop_stk_of_nil. reflexivity. }
  (* pop the top entry *)
  destruct (rev l) as [| e0 lr] eqn:El.
  { exfalso. assert (l = []) by (rewrite <- (rev_involutive l), El; reflexivity). subst l.
    rewrite Zlength_nil in *. contradiction. }
  assert (Hl0 : l = rev lr ++ [e0]) by (rewrite <- (rev_involutive l), El; reflexivity).
  clear El. set (l0 := rev lr) in *. subst l.
  assert (Hat' : at_state (e_cs e) (e_subj e) (e_start e) (e_cap e) (e_lim e) (S j)
                   (fst e0) (snd e0) l0 (Zlength (entry_rep e0 :: junk)) (rt + 1)).
  { rewrite Zlength_cons. apply (at_state_pop _ _ _ _ _ j pc pos); auto; lia. }
  pose proof Hat' as (_ & _ & _ & Hpc1 & Hpos1 & Hl1 & Hle1).
  rewrite map_app, <- app_assoc. simpl app.
  assert (Hsz : Zlength (l0 ++ [e0]) = Zlength l0 + 1)
    by (rewrite Zlength_app, Zlength_cons, Zlength_nil; lia).
  rewrite Hsz in *.
  forward.
  try rewrite sub_repr. replace (Zlength l0 + 1 - 1) with (Zlength l0) by lia.
  forward.
  forward; try (entailer!; rewrite Znth_mid_map; simpl; auto).
  rewrite Znth_mid_map. change (fst (entry_rep e0)) with (Vint (Int.repr (fst e0))).
  forward; try (entailer!; rewrite Znth_mid_map; simpl; auto).
  rewrite Znth_mid_map. change (snd (entry_rep e0)) with (Vint (Int.repr (snd e0))).
  forward.
  forward_if.
  - (* fst e0 < ncode: dispatch on code[fst e0] *)
    unfold max_int in *. try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hpc2 : 0 <= fst e0 < Zlength (e_code e)) by lia.
    destruct (dispatch_kind _ _ _ _ _ _ _ _ (fst e0) (snd e0) l0 Hok Hpc2) as [Ho Hk2].
    destruct (Znth (fst e0) (e_code e)) as [[c2 a2] b2] eqn:Eo2. simpl in Ho, Hk2.
    forward.
    forward.
    { entailer!. rewrite Znth_map by lia. rewrite Eo2. simpl. auto. }
    rewrite Znth_map by lia. rewrite Eo2. simpl.
    unfold table.
    forward.
    { table_side gv Ho Hptr. }
    fold (table gv).
    destruct Ho as [-> | [-> | [-> | [-> | ->]]]].
    + replace (Znth 0 (table_vals gv)) with (gv _h_str) by reflexivity.
      call_through _h_str (gv, cx, shx, shc, shs, e, S j, fst e0, snd e0, l0, entry_rep e0 :: junk, rt + 1).
    + replace (Znth 1 (table_vals gv)) with (gv _h_push) by reflexivity.
      call_through _h_push (gv, cx, shx, shc, shs, e, S j, fst e0, snd e0, l0, entry_rep e0 :: junk, rt + 1).
    + replace (Znth 2 (table_vals gv)) with (gv _h_jump) by reflexivity.
      call_through _h_jump (gv, cx, shx, shc, shs, e, S j, fst e0, snd e0, l0, entry_rep e0 :: junk, rt + 1).
    + replace (Znth 3 (table_vals gv)) with (gv _h_fail) by reflexivity.
      call_through _h_fail (gv, cx, shx, shc, shs, e, S j, fst e0, snd e0, l0, entry_rep e0 :: junk, rt + 1).
    + replace (Znth 9 (table_vals gv)) with (gv _h_end) by reflexivity.
      call_through _h_end (gv, cx, shx, shc, shs, e, S j, fst e0, snd e0, l0, entry_rep e0 :: junk, rt + 1).
  - (* fst e0 >= ncode: as OP_FAIL *)
    unfold max_int in *. try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hk3 : kind_ok 3 (e_code e) (e_cs e) (e_subj e) (fst e0) (snd e0) l0)
      by (apply (fail_out_of_code _ _ _ _ _ _ _ _ _ _ _ Hok); lia).
    call_fail (gv, cx, shx, shc, shs, e, S j, fst e0, snd e0, l0, entry_rep e0 :: junk, rt + 1).
Qed.

(* ---- h_push ---- *)

Lemma body_h_push : semax_body Vprog Gprog f_h_push h_push_spec.
Proof.
  function_pointers.
  start_function.
  rename H into Hok, H0 into Hat, H1 into Hk, H2 into Hptr.
  unfold kind_ok in Hk. destruct (Z.eq_dec 1 3) as [? |]; [lia |]. destruct Hk as [Hpc Hk].
  destruct (vm_ok_instr _ _ _ _ _ _ _ _ _ Hok Hpc) as [i [Hn [Hdec Hsl]]].
  destruct (Znth pc (e_code e)) as [[c a] b] eqn:Eop. simpl in Hk. subst c.
  destruct (decode_slice_cases (e_pool e) 1 a b i Hdec Hsl)
    as [[? _] | [[_ [-> Ha]] | [[? _] | [[? _] | [? _]]]]]; try lia.
  env_bounds Hok.
  pose proof Hat as (He & Hr & Hrt & Hpc0 & Hpos & Hl & Hle).
  set (s := nat_of (e_subj e)) in *.
  set (st := St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l)) in *.
  assert (Hstep : step (e_cs e) s st =
                  Next (St (Z.to_nat (pc + 1)) (Z.to_nat pos) [] (stk_of (l ++ [(a, pos)])))).
  { unfold st. rewrite (step_other _ _ _ _ _ _ Hn), stk_of_app1. unfold entry_of. simpl.
    do 2 f_equal; lia. }
  assert (Hfs : fail_step (e_cs e) s st = false) by (unfold st, fail_step; rewrite Hn; reflexivity).
  forward.
  forward_if.
  { (* sp >= cap: the stack limit *)
    forward. Exists (-15). entailer!.
    apply (post_stack _ _ _ _ _ _ _ (S j)).
    pose proof (exec_snoc _ _ _ _ _ _ He Hstep) as Hx.
    pose proof (depth_le_maxdepth _ _ _ _ _ Hx) as Hd.
    rewrite depth_stk_of, length_app in Hd. change (length [(a, pos)]) with 1%nat in Hd.
    pose proof (Zlength_nonneg junk).
    rewrite !Zlength_correct in *. lia. }
  (* push (a, pos) *)
  destruct junk as [| j0 junk'].
  { exfalso. rewrite Zlength_nil in Hl. lia. }
  assert (Hsp : 0 <= Zlength l < e_cap e)
    by (rewrite Zlength_cons in Hl; pose proof (Zlength_nonneg junk'); pose proof (Zlength_nonneg l); lia).
  assert (Hat' : at_state (e_cs e) (e_subj e) (e_start e) (e_cap e) (e_lim e) (S j)
                   (pc + 1) pos (l ++ [(a, pos)]) (Zlength junk') rt).
  { apply (at_state_step _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ Hat Hstep Hfs).
    - unfold max_int; lia.
    - lia.
    - rewrite Zlength_app, Zlength_cons, Zlength_nil. rewrite Zlength_cons in Hl. lia.
    - apply Forall_app. split; auto. constructor; [| constructor].
      unfold entry_ok, max_int; simpl. lia. }
  forward.
  forward; try (entailer!; rewrite Znth_map by lia; rewrite Eop; simpl; auto).
  rewrite Znth_map by lia. rewrite Eop. simpl.
  forward.
  forward.
  rewrite Znth_mid_map, upd_mid_map.
  forward.
  rewrite Znth_mid_map, upd_mid_map. simpl fst.
  rewrite push_map.
  assert (Hsz : Zlength (l ++ [(a, pos)]) = Zlength l + 1)
    by (rewrite Zlength_app, Zlength_cons, Zlength_nil; lia).
  forward.
  forward.
  rewrite ?add_repr. rewrite <- Hsz.
  forward.
  forward_if.
  - (* pc + 1 < ncode: dispatch on code[pc + 1] *)
    unfold max_int in *. try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hpc2 : 0 <= pc + 1 < Zlength (e_code e)) by lia.
    destruct (dispatch_kind _ _ _ _ _ _ _ _ (pc + 1) pos (l ++ [(a, pos)]) Hok Hpc2) as [Ho Hk2].
    destruct (Znth (pc + 1) (e_code e)) as [[c2 a2] b2] eqn:Eo2. simpl in Ho, Hk2.
    forward; try (entailer!; rewrite Znth_map by lia; rewrite Eo2; simpl; auto).
    rewrite Znth_map by lia. rewrite Eo2. simpl.
    unfold table.
    forward.
    { table_side gv Ho Hptr. }
    fold (table gv).
    destruct Ho as [-> | [-> | [-> | [-> | ->]]]].
    + replace (Znth 0 (table_vals gv)) with (gv _h_str) by reflexivity.
      call_through _h_str (gv, cx, shx, shc, shs, e, S j, pc + 1, pos, l ++ [(a, pos)], junk', rt).
    + replace (Znth 1 (table_vals gv)) with (gv _h_push) by reflexivity.
      call_through _h_push (gv, cx, shx, shc, shs, e, S j, pc + 1, pos, l ++ [(a, pos)], junk', rt).
    + replace (Znth 2 (table_vals gv)) with (gv _h_jump) by reflexivity.
      call_through _h_jump (gv, cx, shx, shc, shs, e, S j, pc + 1, pos, l ++ [(a, pos)], junk', rt).
    + replace (Znth 3 (table_vals gv)) with (gv _h_fail) by reflexivity.
      call_through _h_fail (gv, cx, shx, shc, shs, e, S j, pc + 1, pos, l ++ [(a, pos)], junk', rt).
    + replace (Znth 9 (table_vals gv)) with (gv _h_end) by reflexivity.
      call_through _h_end (gv, cx, shx, shc, shs, e, S j, pc + 1, pos, l ++ [(a, pos)], junk', rt).
  - (* pc + 1 >= ncode: as OP_FAIL *)
    unfold max_int in *. try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hk3 : kind_ok 3 (e_code e) (e_cs e) (e_subj e) (pc + 1) pos (l ++ [(a, pos)]))
      by (apply (fail_out_of_code _ _ _ _ _ _ _ _ _ _ _ Hok); lia).
    call_fail (gv, cx, shx, shc, shs, e, S j, pc + 1, pos, l ++ [(a, pos)], junk', rt).
Qed.

(* ---- h_str ---- *)

Lemma body_h_str : semax_body Vprog Gprog f_h_str h_str_spec.
Proof.
  function_pointers.
  start_function.
  rename H into Hok, H0 into Hat, H1 into Hk, H2 into Hptr.
  unfold kind_ok in Hk. destruct (Z.eq_dec 0 3) as [? |]; [lia |]. destruct Hk as [Hpc Hk].
  destruct (vm_ok_instr _ _ _ _ _ _ _ _ _ Hok Hpc) as [i [Hn [Hdec Hsl]]].
  destruct (Znth pc (e_code e)) as [[c a] b] eqn:Eop. simpl in Hk. subst c.
  destruct (decode_slice_cases (e_pool e) 0 a b i Hdec Hsl)
    as [[_ [-> [Ha [Hb Hab]]]] | [[? _] | [[? _] | [[? _] | [? _]]]]]; try lia.
  env_bounds Hok.
  pose proof Hat as (He & Hr & Hrt & Hpc0 & Hpos & Hl & Hle).
  set (s := nat_of (e_subj e)) in *.
  destruct (step_str (e_cs e) s (Z.to_nat pc) (Z.to_nat pos) (stk_of l) _ Hn) as [Hstep Hfs].
  forward.
  forward; try (entailer!; rewrite Znth_map by lia; rewrite Eop; simpl; auto).
  rewrite Znth_map by lia. rewrite Eop. simpl.
  forward; try (entailer!; rewrite Znth_map by lia; rewrite Eop; simpl; auto).
  rewrite Znth_map by lia. rewrite Eop. simpl.
  forward.
  forward_if.
  { (* b > len - pos: the string does not fit *)
    unfold max_int in *. try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hk3 : kind_ok 3 (e_code e) (e_cs e) (e_subj e) pc pos l).
    { unfold kind_ok. destruct (Z.eq_dec 3 3) as [_ |]; [| congruence].
      change (nat_of (e_subj e)) with s. rewrite Hfs.
      destruct (is_prefix _ _) eqn:Ep; [| reflexivity]. exfalso.
      apply (proj1 (str_match_iff (e_pool e) (e_subj e) a b pos Hbp Hbs ltac:(lia) ltac:(lia)
               ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))) in Ep.
      rewrite <- Zlength_correct in Ep. lia. }
    call_fail (gv, cx, shx, shc, shs, e, j, pc, pos, l, junk, rt). }
  unfold max_int in *. try rewrite !Int.signed_repr in * by rep_lia.
  assert (Hfit : b <= Zlength (e_subj e) - pos) by lia.
  forward.
  forward.
  forward.
  forward_loop (EX k : Z,
    PROP (0 <= k <= b /\
          forall m, 0 <= m < k -> Znth (pos + m) (e_subj e) = Znth (a + m) (e_pool e))
    LOCAL (temp _i (Vint (Int.repr k)); temp _strs (e_strs_p e); temp _subject (e_subj_p e);
           temp _len (Vint (Int.repr (Zlength (e_subj e)))); temp _b (Vint (Int.repr b));
           temp _a (Vint (Int.repr a)); temp _code (e_code_p e); gvars gv; temp _c cx;
           temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
           temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt)))
    SEP (data_at shx t_ctx (ctx_val (e_code_p e) (Zlength (e_code e)) (e_strs_p e) (e_subj_p e)
                                    (Zlength (e_subj e)) (e_start e) (e_stack_p e) (e_cap e)
                                    (e_lim e)) cx;
         data_at shc (tarray t_op (Zlength (e_code e))) (map op_rep (e_code e)) (e_code_p e);
         data_at shs (tarray tuchar (Zlength (e_pool e))) (byte_vals (e_pool e)) (e_strs_p e);
         data_at shs (tarray tuchar (Zlength (e_subj e))) (byte_vals (e_subj e)) (e_subj_p e);
         data_at Ews (tarray t_entry (e_cap e)) (map entry_rep l ++ junk) (e_stack_p e);
         table gv))%assert
  break: (PROP (forall m, 0 <= m < b -> Znth (pos + m) (e_subj e) = Znth (a + m) (e_pool e))
    LOCAL (temp _strs (e_strs_p e); temp _subject (e_subj_p e);
           temp _len (Vint (Int.repr (Zlength (e_subj e)))); temp _b (Vint (Int.repr b));
           temp _a (Vint (Int.repr a)); temp _code (e_code_p e); gvars gv; temp _c cx;
           temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
           temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt)))
    SEP (data_at shx t_ctx (ctx_val (e_code_p e) (Zlength (e_code e)) (e_strs_p e) (e_subj_p e)
                                    (Zlength (e_subj e)) (e_start e) (e_stack_p e) (e_cap e)
                                    (e_lim e)) cx;
         data_at shc (tarray t_op (Zlength (e_code e))) (map op_rep (e_code e)) (e_code_p e);
         data_at shs (tarray tuchar (Zlength (e_pool e))) (byte_vals (e_pool e)) (e_strs_p e);
         data_at shs (tarray tuchar (Zlength (e_subj e))) (byte_vals (e_subj e)) (e_subj_p e);
         data_at Ews (tarray t_entry (e_cap e)) (map entry_rep l ++ junk) (e_stack_p e);
         table gv))%assert.
  { Exists 0. entailer!. }
  { Intros k.
    match goal with H : forall m, 0 <= m < k -> _ |- _ => rename H into Hall end.
    assert (Hkb : 0 <= k <= b) by lia.
    forward_if.
    2: { (* k >= b: every byte matched *)
         forward. entailer!. intros m Hm. apply Hall. lia. }
    assert (Hk1 : 0 <= pos + k < Zlength (e_subj e)) by lia.
    assert (Hk2 : 0 <= a + k < Zlength (e_pool e)) by lia.
    pose proof (bytes_Znth (e_subj e) (pos + k) Hbs Hk1) as Hbs1.
    pose proof (bytes_Znth (e_pool e) (a + k) Hbp Hk2) as Hbp1.
    forward; try (entailer!; unfold byte_vals; rewrite !Znth_map by (rewrite ?Zlength_map; lia);
                  simpl; rewrite Int.unsigned_repr by rep_lia; rep_lia).
    forward; try (entailer!; unfold byte_vals; rewrite !Znth_map by (rewrite ?Zlength_map; lia);
                  simpl; rewrite Int.unsigned_repr by rep_lia; rep_lia).
    assert (Ec1' : Znth (pos + k) (byte_vals (e_subj e)) = Vint (Int.repr (Znth (pos + k) (e_subj e))))
      by (unfold byte_vals; rewrite !Znth_map by (rewrite ?Zlength_map; lia); auto).
    assert (Ec2' : Znth (a + k) (byte_vals (e_pool e)) = Vint (Int.repr (Znth (a + k) (e_pool e))))
      by (unfold byte_vals; rewrite !Znth_map by (rewrite ?Zlength_map; lia); auto).
    assert (Ec1 : @Znth val Vundef (pos + k) (byte_vals (e_subj e)) =
                  Vint (Int.repr (Znth (pos + k) (e_subj e)))) by exact Ec1'.
    assert (Ec2 : @Znth val Vundef (a + k) (byte_vals (e_pool e)) =
                  Vint (Int.repr (Znth (a + k) (e_pool e)))) by exact Ec2'.
    rewrite Ec1, Ec2.
    forward_if.
    { (* a byte differs *)
      assert (Hk3 : kind_ok 3 (e_code e) (e_cs e) (e_subj e) pc pos l).
      { unfold kind_ok. destruct (Z.eq_dec 3 3) as [_ |]; [| congruence].
      change (nat_of (e_subj e)) with s. rewrite Hfs.
        destruct (is_prefix _ _) eqn:Ep; [| reflexivity]. exfalso.
        apply (proj1 (str_match_iff (e_pool e) (e_subj e) a b pos Hbp Hbs ltac:(lia) ltac:(lia)
                 ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))) in Ep.
        destruct Ep as [_ Ep].
        match goal with N : Znth (pos + k) (e_subj e) <> Znth (a + k) (e_pool e) |- _ => apply N end.
        rewrite !Znth_nth_Z by lia. apply Ep. lia. }
      call_fail (gv, cx, shx, shc, shs, e, j, pc, pos, l, junk, rt). }
    forward.
    Exists (k + 1). entailer!.
    intros m Hm. destruct (Z.eq_dec m k) as [-> | Hne]; [auto | apply Hall; lia]. }
  (* every byte matched: pos += b, pc += 1 *)
  Intros.
  match goal with H : forall m, 0 <= m < b -> _ |- _ => rename H into Hall end.
  assert (Hpre : is_prefix (nat_of (slice (e_pool e) a b)) (skipn (Z.to_nat pos) s) = true).
  { apply (proj2 (str_match_iff (e_pool e) (e_subj e) a b pos Hbp Hbs ltac:(lia) ltac:(lia)
             ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))).
    split; [rewrite <- Zlength_correct; lia |].
    intros m Hm. rewrite <- !Znth_nth_Z by lia. auto. }
  assert (Hat' : at_state (e_cs e) (e_subj e) (e_start e) (e_cap e) (e_lim e) (S j)
                   (pc + 1) (pos + b) l (Zlength junk) rt).
  { apply (at_state_step _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ Hat).
    - change (nat_of (e_subj e)) with s. rewrite Hstep, Hpre.
      rewrite length_slice by lia. do 3 f_equal; lia.
    - change (nat_of (e_subj e)) with s. rewrite Hfs, Hpre. reflexivity.
    - unfold max_int; lia.
    - lia.
    - exact Hl.
    - exact Hle. }
  forward.
  forward.
  forward.
  forward_if.
  - (* pc + 1 < ncode: dispatch on code[pc + 1] *)
    try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hpc2 : 0 <= pc + 1 < Zlength (e_code e)) by lia.
    destruct (dispatch_kind _ _ _ _ _ _ _ _ (pc + 1) (pos + b) l Hok Hpc2) as [Ho Hk2].
    destruct (Znth (pc + 1) (e_code e)) as [[c2 a2] b2] eqn:Eo2. simpl in Ho, Hk2.
    forward; try (entailer!; rewrite Znth_map by lia; rewrite Eo2; simpl; auto).
    rewrite Znth_map by lia. rewrite Eo2. simpl.
    unfold table.
    forward.
    { table_side gv Ho Hptr. }
    fold (table gv).
    destruct Ho as [-> | [-> | [-> | [-> | ->]]]].
    + replace (Znth 0 (table_vals gv)) with (gv _h_str) by reflexivity.
      call_through _h_str (gv, cx, shx, shc, shs, e, S j, pc + 1, pos + b, l, junk, rt).
    + replace (Znth 1 (table_vals gv)) with (gv _h_push) by reflexivity.
      call_through _h_push (gv, cx, shx, shc, shs, e, S j, pc + 1, pos + b, l, junk, rt).
    + replace (Znth 2 (table_vals gv)) with (gv _h_jump) by reflexivity.
      call_through _h_jump (gv, cx, shx, shc, shs, e, S j, pc + 1, pos + b, l, junk, rt).
    + replace (Znth 3 (table_vals gv)) with (gv _h_fail) by reflexivity.
      call_through _h_fail (gv, cx, shx, shc, shs, e, S j, pc + 1, pos + b, l, junk, rt).
    + replace (Znth 9 (table_vals gv)) with (gv _h_end) by reflexivity.
      call_through _h_end (gv, cx, shx, shc, shs, e, S j, pc + 1, pos + b, l, junk, rt).
  - (* pc + 1 >= ncode: as OP_FAIL *)
    try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hk3 : kind_ok 3 (e_code e) (e_cs e) (e_subj e) (pc + 1) (pos + b) l)
      by (apply (fail_out_of_code _ _ _ _ _ _ _ _ _ _ _ Hok); lia).
    call_fail (gv, cx, shx, shc, shs, e, S j, pc + 1, pos + b, l, junk, rt).
Qed.

(* ---- vm_match ---- *)

(* The end of vm_match after a call: entailer! does not finish there in
   20 minutes (the stage 2 entry records the bisection), so the
   postcondition is proved by hand: the record's projections are reduced,
   the result's property comes from the callee, the local context is
   released, and the rest cancels. *)
Ltac finish_m e :=
  unfold e in *;
  cbn [e_code_p e_code e_cs e_strs_p e_pool e_subj_p e_subj e_start e_nregs e_stack_p
       e_cap e_lim] in *;
  apply andp_right; [apply prop_right; split; [assumption | reflexivity] |];
  sep_apply (data_at_data_at_ Tsh t_ctx); cancel.

Ltac call_through_m e h W :=
  make_func_ptr h; forward_call W;
  let r := fresh "r" in Intros r; forward; sep_apply func_ptr'_emp; Exists r; finish_m e.

Ltac call_fail_m e W :=
  forward_call W; let r := fresh "r" in Intros r; forward; Exists r; finish_m e.

Lemma body_vm_match : semax_body Vprog Gprog f_vm_match vm_match_spec.
Proof.
  function_pointers.
  start_function.
  rename H into Hok, H0 into Hptr.
  env_bounds Hok.
  forward. forward. forward. forward. forward. forward. forward. forward. forward.
  sep_apply (stack_init cap stack_p ltac:(lia)).
  set (e := {| e_code_p := code_p; e_code := code; e_cs := cs; e_strs_p := strs_p; e_pool := pool;
               e_subj_p := subj_p; e_subj := subj; e_start := start; e_nregs := nregs;
               e_stack_p := stack_p; e_cap := cap; e_lim := lim |}).
  (* the initial state: experiment #9's init start, no retry, the empty stack *)
  assert (Hat0 : at_state (e_cs e) (e_subj e) (e_start e) (e_cap e) (e_lim e) 0 0 start []
                   (Zlength (Zrepeat (default_val t_entry) cap)) 0).
  { simpl. unfold at_state. rewrite Zlength_Zrepeat by lia. simpl.
    unfold init. rewrite stk_of_nil. unfold max_int. repeat split; auto; lia. }
  forward_if.
  - (* 0 < ncode: dispatch on code[0] *)
    assert (Hpc2 : 0 <= 0 < Zlength (e_code e)) by (simpl; lia).
    destruct (dispatch_kind _ _ _ _ _ _ _ _ 0 start [] Hok Hpc2) as [Ho Hk2].
    simpl e_code in Ho, Hk2.
    destruct (Znth 0 code) as [[c2 a2] b2] eqn:Eo2. simpl in Ho, Hk2.
    forward; try (entailer!; rewrite Znth_map by lia; rewrite Eo2; simpl; auto).
    rewrite Znth_map by lia. rewrite Eo2. simpl.
    unfold table.
    forward.
    { table_side gv Ho Hptr. }
    fold (table gv).
    destruct Ho as [-> | [-> | [-> | [-> | ->]]]].
    + replace (Znth 0 (table_vals gv)) with (gv _h_str) by reflexivity.
      call_through_m e _h_str (gv, v_c, Tsh, shc, shs, e, 0%nat, 0, start, @nil (Z * Z),
                           Zrepeat (default_val t_entry) cap, 0).
    + replace (Znth 1 (table_vals gv)) with (gv _h_push) by reflexivity.
      call_through_m e _h_push (gv, v_c, Tsh, shc, shs, e, 0%nat, 0, start, @nil (Z * Z),
                            Zrepeat (default_val t_entry) cap, 0).
    + replace (Znth 2 (table_vals gv)) with (gv _h_jump) by reflexivity.
      call_through_m e _h_jump (gv, v_c, Tsh, shc, shs, e, 0%nat, 0, start, @nil (Z * Z),
                            Zrepeat (default_val t_entry) cap, 0).
    + replace (Znth 3 (table_vals gv)) with (gv _h_fail) by reflexivity.
      call_through_m e _h_fail (gv, v_c, Tsh, shc, shs, e, 0%nat, 0, start, @nil (Z * Z),
                            Zrepeat (default_val t_entry) cap, 0).
    + replace (Znth 9 (table_vals gv)) with (gv _h_end) by reflexivity.
      call_through_m e _h_end (gv, v_c, Tsh, shc, shs, e, 0%nat, 0, start, @nil (Z * Z),
                           Zrepeat (default_val t_entry) cap, 0).
  - (* ncode = 0: as OP_FAIL *)
    assert (Hk3 : kind_ok 3 (e_code e) (e_cs e) (e_subj e) 0 start []).
    { apply (fail_out_of_code _ _ _ _ _ _ _ _ _ _ _ Hok); simpl; lia. }
    call_fail_m e (gv, v_c, Tsh, shc, shs, e, 0%nat, 0, start, @nil (Z * Z),
               Zrepeat (default_val t_entry) cap, 0).
Qed.

(* vm_tail.c has no main, so there is no semax_prog here: the six bodies
   are proved against Gprog, as the pilot proved its one body (verif_vm.v).
   Stage 1 showed the whole-program form on the probe (verif_probe.v,
   prog_correct). *)
