(* Experiment #10, P2, VST pilot: vm/vm.c (frozen, sha256 50c1f3cc...27a9),
   translated by clightgen -normalize, against vm_post_slice
   (vm/rocq/Spec.v; vm/DESIGN.md section 4). *)
Require Import VST.floyd.proofauto.
From S Require Import Syntax Vm Spec VmFacts.
Require Import vm.
#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
Definition Vprog : varspecs. mk_varspecs prog. Defined.
Local Open Scope Z.

Definition t_op := Tstruct _vm_op noattr.
Definition t_entry := Tstruct _vm_entry noattr.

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

Definition vm_match_spec :=
 DECLARE _vm_match
  WITH shc : share, code_p : val, code : list operation, cs : list instr,
       shs : share, strs_p : val, pool : list Z, subj_p : val, subj : list Z,
       start : Z, regs_p : val, nregs : Z, stack_p : val, cap : Z, lim : Z
  PRE [ tptr t_op, tint, tptr tuchar, tint, tptr tuchar, tint, tint, tptr tint, tint,
        tptr t_entry, tint, tint ]
    PROP (readable_share shc; readable_share shs;
          decode pool code = Some cs; Forall slice_instr cs; Forall op_ok code;
          Zlength code <= max_int; Zlength pool <= max_int; bytes_ok pool; bytes_ok subj;
          0 <= start <= Zlength subj; Zlength subj <= max_int;
          0 <= cap <= max_int; 1 <= lim <= max_int; 0 <= nregs <= max_int)
    PARAMS (code_p; Vint (Int.repr (Zlength code)); strs_p; Vint (Int.repr (Zlength pool));
            subj_p; Vint (Int.repr (Zlength subj)); Vint (Int.repr start); regs_p;
            Vint (Int.repr nregs); stack_p; Vint (Int.repr cap); Vint (Int.repr lim))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at_ Ews (tarray t_entry cap) stack_p)
  POST [ tint ]
    EX r : Z,
    PROP (vm_post_slice cs (Z.to_nat nregs) (nat_of subj) (Z.to_nat start)
            (Z.to_nat lim) (Z.to_nat cap) r)
    RETURN (Vint (Int.repr r))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at_ Ews (tarray t_entry cap) stack_p).

Definition Gprog : funspecs := [vm_match_spec].

Lemma Znth_nth_Z : forall (l : list Z) i, 0 <= i -> Znth i l = nth (Z.to_nat i) l 0.
Proof. intros. unfold Znth. destruct (Z_lt_dec i 0); [lia | reflexivity]. Qed.

(* The state after the dispatch, before the failure handling: either the
   step went on (fl = 0) to a new state, or it failed (fl = 1) and the
   pop is still to do. *)
Definition post1 (shc : share) (code_p : val) (code : list operation) (shs : share)
    (strs_p : val) (pool : list Z) (subj_p : val) (subj : list Z) (start : Z)
    (stack_p : val) (cap lim : Z) (cs : list instr) (s : list nat) (st : state)
    (l : list (Z * Z)) (junk : list (reptype t_entry)) (pc pos rt : Z) : environ -> mpred :=
  (EX pc' : Z, EX pos' : Z, EX l' : list (Z * Z), EX junk' : list (reptype t_entry), EX fl : Z,
    PROP ((fl = 0 /\ step cs s st = Next (St (Z.to_nat pc') (Z.to_nat pos') [] (stk_of l'))
             /\ fail_step cs s st = false
             /\ 0 <= pc' <= max_int /\ start <= pos' <= Zlength subj
             /\ (Zlength l' + Zlength junk' = cap)%Z /\ Forall (entry_ok start (Zlength subj)) l')
          \/ (fl = 1 /\ fail_step cs s st = true /\ pc' = pc /\ pos' = pos /\ l' = l /\ junk' = junk))
    LOCAL (temp _failed (Vint (Int.repr fl)); temp _pc (Vint (Int.repr pc'));
           temp _pos (Vint (Int.repr pos')); temp _sp (Vint (Int.repr (Zlength l')));
           temp _retries (Vint (Int.repr rt));
           temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
           temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
           temp _start (Vint (Int.repr start)); temp _stack stack_p;
           temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at Ews (tarray t_entry cap) (map entry_rep l' ++ junk') stack_p))%assert.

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

Ltac prune_cases :=
  first
  [ match goal with E : ?x = ?y |- _ => assert (x <> y) by (intro; lia); contradiction end
  | match goal with N : Int.unsigned (Int.repr ?x) <> Int.unsigned (Int.repr ?x) |- _ =>
      exfalso; apply N; reflexivity end ].

Lemma body_vm_match : semax_body Vprog Gprog f_vm_match vm_match_spec.
Proof.
  start_function.
  forward. forward. forward. forward.
  set (s := nat_of subj).
  set (st0 := init (Z.to_nat start)).
  forward_loop (EX j : nat, EX pc : Z, EX pos : Z, EX l : list (Z * Z), EX junk : list (reptype t_entry),
                EX rt : Z,
    PROP (exec j cs s st0 = Some (St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l));
          retries j cs s st0 = Z.to_nat rt; 0 <= rt < lim;
          0 <= pc <= max_int; start <= pos <= Zlength subj;
          (Zlength l + Zlength junk = cap)%Z; Forall (entry_ok start (Zlength subj)) l)
    LOCAL (temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
           temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt));
           temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
           temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
           temp _start (Vint (Int.repr start)); temp _stack stack_p;
           temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p))%assert
  break: (PROP (False) LOCAL () SEP ()).
  { Exists 0%nat 0 start (@nil (Z * Z)) (Zrepeat (default_val t_entry) cap) 0.
    entailer!. list_solve. }
  Intros j pc pos l junk rt.
  unfold max_int in *.
  set (st := St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l)).
  forward.
  forward_if (post1 shc code_p code shs strs_p pool subj_p subj start stack_p cap lim cs s st l junk pc pos rt).
  - (* pc < ncode *)
    try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hlen : length cs = length code) by (apply (decode_length pool); auto).
    destruct (decode_nth pool code cs (Z.to_nat pc) H) as [i [Hn1 [Hdec Hnth]]].
    { rewrite Zlength_correct in *. lia. }
    assert (Hz : Znth pc code = nth (Z.to_nat pc) code (0, 0, 0)).
    { unfold Znth. destruct (Z_lt_dec pc 0); [lia|reflexivity]. }
    destruct (Znth pc code) as [[c a] b] eqn:Eop.
    rewrite <- Hz in Hdec.
    assert (Hsl : slice_instr i) by (rewrite Forall_forall in H0; apply H0; eapply nth_error_In; eauto).
    assert (Hok : op_ok (c, a, b)) by (rewrite <- Eop; apply Forall_Znth; auto; lia).
    destruct Hok as [Hc [Ha Hb]].
    forward.
    { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
    rewrite Znth_map by lia. rewrite Eop. simpl.
    destruct (decode_slice_cases pool c a b i Hdec Hsl)
      as [[-> [-> [Ha' [Hb' Hab]]]] | [[-> [-> Ha']] | [[-> [-> Ha']] | [[-> ->] | [-> ->]]]]];
      unfold max_int in *.
    + (* STR *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start stack_p cap lim cs s st l junk pc pos rt).
      all: try solve [prune_cases].
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      destruct (step_str cs s (Z.to_nat pc) (Z.to_nat pos) (stk_of l) _ Hnth) as [Hstep Hfs].
      fold st in Hstep, Hfs.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start stack_p cap lim cs s st l junk pc pos rt).
      * (* b > len - pos: the string does not fit *)
        forward.
        unfold post1. Exists pc pos l junk 1. entailer!.
        right. repeat split; auto. rewrite Hfs.
        destruct (is_prefix _ _) eqn:Ep; [|reflexivity].
        apply (proj1 (str_match_iff pool subj a b pos H4 H5 ltac:(lia) ltac:(lia)
                 ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))) in Ep.
        rewrite <- Zlength_correct in Ep. lia.
      * (* the bytes are compared *)
        forward.
        forward_loop (EX k : Z,
          PROP (0 <= k <= b; forall m, 0 <= m < k -> Znth (pos + m) subj = Znth (a + m) pool)
          LOCAL (temp _i (Vint (Int.repr k)); temp _failed (Vint (Int.repr 0));
                 temp _a (Vint (Int.repr a)); temp _b (Vint (Int.repr b));
                 temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
                 temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt));
                 temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
                 temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
                 temp _start (Vint (Int.repr start)); temp _stack stack_p;
                 temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
          SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
               data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
               data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
               data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p))%assert
        break: (EX fl : Z,
          PROP ((fl = 0 /\ forall m, 0 <= m < b -> Znth (pos + m) subj = Znth (a + m) pool) \/
                (fl = 1 /\ exists m, 0 <= m < b /\ Znth (pos + m) subj <> Znth (a + m) pool))
          LOCAL (temp _failed (Vint (Int.repr fl));
                 temp _a (Vint (Int.repr a)); temp _b (Vint (Int.repr b));
                 temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
                 temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt));
                 temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
                 temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
                 temp _start (Vint (Int.repr start)); temp _stack stack_p;
                 temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
          SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
               data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
               data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
               data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p))%assert.
        { Exists 0. entailer!. }
        { Intros k.
          forward_if.
          2: { (* k >= b: every byte matched *)
               forward. Exists 0. entailer!. left. split; auto. intros m Hm. apply H21. lia. }
          assert (Hk : 0 <= pos + k < Zlength subj) by (rewrite !Zlength_correct in *; lia).
          assert (Hk2 : 0 <= a + k < Zlength pool) by lia.
          pose proof (bytes_Znth subj (pos + k) H5 Hk) as Hbs.
          pose proof (bytes_Znth pool (a + k) H4 Hk2) as Hbp.
          forward.
          { entailer!. unfold byte_vals. rewrite !Znth_map by (rewrite ?Zlength_map; lia).
            simpl. rewrite Int.unsigned_repr by rep_lia. rep_lia. }
          forward.
          { entailer!. unfold byte_vals. rewrite !Znth_map by (rewrite ?Zlength_map; lia).
            simpl. rewrite Int.unsigned_repr by rep_lia. rep_lia. }
          assert (Ec1' : Znth (pos + k) (byte_vals subj) = Vint (Int.repr (Znth (pos + k) subj)))
            by (unfold byte_vals; rewrite !Znth_map by (rewrite ?Zlength_map; lia); auto).
          assert (Ec2' : Znth (a + k) (byte_vals pool) = Vint (Int.repr (Znth (a + k) pool)))
            by (unfold byte_vals; rewrite !Znth_map by (rewrite ?Zlength_map; lia); auto).
          assert (Ec1 : @Znth val Vundef (pos + k) (byte_vals subj) = Vint (Int.repr (Znth (pos + k) subj)))
            by exact Ec1'.
          assert (Ec2 : @Znth val Vundef (a + k) (byte_vals pool) = Vint (Int.repr (Znth (a + k) pool)))
            by exact Ec2'.
          rewrite Ec1, Ec2.
          forward_if.
          { (* a byte differs *)
            forward. forward. Exists 1. entailer!. right. split; auto.
            exists k. split; [lia|]. auto. }
          forward. Exists (k + 1). entailer!.
          intros m Hm. destruct (Z.eq_dec m k) as [->|Hne]; [|apply H21; lia].
          auto. }
        Intros fl.
        forward_if (post1 shc code_p code shs strs_p pool subj_p subj start stack_p cap lim cs s st l junk pc pos rt).
        { (* matched: pos += b, pc += 1 *)
          forward. forward.
          unfold post1. Exists (pc + 1) (pos + b) l junk 0. entailer!.
          assert (Hall : forall m, 0 <= m < b -> Znth (pos + m) subj = Znth (a + m) pool).
          { match goal with Hd : _ \/ (0 = 1 /\ _) |- _ =>
              destruct Hd as [[_ Hall] | [Hf _]]; [exact Hall | discriminate] end. }
          assert (Hpre : is_prefix (nat_of (slice pool a b)) (skipn (Z.to_nat pos) s) = true).
          { apply (proj2 (str_match_iff pool subj a b pos H4 H5 ltac:(lia) ltac:(lia)
                     ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))).
            split; [rewrite <- Zlength_correct; lia|].
            intros m Hm. rewrite <- !Znth_nth_Z by lia. auto. }
          left. rewrite Hpre in Hstep, Hfs. unfold max_int. split; auto. split.
          - rewrite Hstep. rewrite length_slice by lia. do 3 f_equal; lia.
          - repeat split; try lia; auto. }
        { (* a byte differs *)
          match goal with Hd : (fl = 0 /\ _) \/ _ |- _ =>
            destruct Hd as [[Hf _] | [Hf1 Hex]];
            [subst fl; exfalso; match goal with N : ?x <> ?x |- _ => apply N; reflexivity end | ] end.
          subst fl. destruct Hex as [m [Hm Hne]].
          forward.
          unfold post1. Exists pc pos l junk 1. entailer!.
          right. repeat split; auto. rewrite Hfs.
          destruct (is_prefix _ _) eqn:Ep; [|reflexivity].
          apply (proj1 (str_match_iff pool subj a b pos H4 H5 ltac:(lia) ltac:(lia)
                     ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))) in Ep.
          destruct Ep as [_ Ep]. exfalso. apply Hne. rewrite !Znth_nth_Z by lia. apply Ep. lia. }
      * (* break *)
        forward. apply ENTAIL_refl.
    + (* PUSH *)
      assert (Hstep : step cs s st = Next (St (S (Z.to_nat pc)) (Z.to_nat pos) [] (EAlt (Z.to_nat a) (Z.to_nat pos) :: stk_of l)))
        by (unfold st; rewrite (step_other _ _ _ _ _ _ Hnth); reflexivity).
      assert (Hfs : fail_step cs s st = false) by (unfold st, fail_step; rewrite Hnth; reflexivity).
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start stack_p cap lim cs s st l junk pc pos rt).
      all: try solve [prune_cases].
      forward_if.
      * (* sp >= cap: the stack limit *)
        forward. Exists (-15). entailer!.
        { apply (post_stack _ _ _ _ _ _ _ (S j)).
          pose proof (exec_snoc _ _ _ _ _ _ H11 Hstep) as Hx.
          pose proof (depth_le_maxdepth _ _ _ _ _ Hx) as Hd.
          rewrite <- (stk_of_app1 l (a, pos)) in Hd at 1.
          rewrite depth_stk_of, length_app in Hd. change (length [(a, pos)]) with 1%nat in Hd.
          change (nat_of subj) with s. change (init (Z.to_nat start)) with st0.
          pose proof (Zlength_nonneg junk).
          rewrite !Zlength_correct in *. lia. }
      * (* push (a, pos) *)
        destruct junk as [|j0 junk'].
        { exfalso. rewrite Zlength_nil in H16. lia. }
        forward.
        { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
        rewrite Znth_map by lia. rewrite Eop. simpl.
        assert (Hsp : 0 <= Zlength l < cap) by (rewrite Zlength_cons in H16; pose proof (Zlength_nonneg junk'); pose proof (Zlength_nonneg l); lia).
        forward.
        rewrite Znth_mid_map, upd_mid_map.
        forward.
        rewrite Znth_mid_map, upd_mid_map. simpl fst.
        replace (map entry_rep l ++ (Vint (Int.repr a), Vint (Int.repr pos)) :: junk')
          with (map entry_rep (l ++ [(a, pos)]) ++ junk')
          by (rewrite map_app, <- app_assoc; reflexivity).
        forward. forward. forward.
        unfold post1. Exists (pc + 1) pos (l ++ [(a, pos)]) junk' 0.
        rewrite map_app, <- app_assoc. simpl app.
        entailer!.
        split; [|rewrite Zlength_app, Zlength_cons, Zlength_nil; reflexivity].
        left. split; [reflexivity|]. split.
        { rewrite Hstep, stk_of_app1. unfold entry_of. simpl fst; simpl snd.
          do 2 f_equal. lia. }
        split; [exact Hfs|]. unfold max_int. split; [lia|]. split; [lia|]. split.
        { rewrite Zlength_app, !Zlength_cons, Zlength_nil. lia. }
        apply Forall_app. split; auto. constructor; [|constructor]. unfold entry_ok, max_int; simpl. lia.
    + (* JUMP *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start stack_p cap lim cs s st l junk pc pos rt).
      all: try solve [prune_cases].
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      forward.
      unfold post1. Exists a pos l junk 0. entailer!.
      left. split; [reflexivity|]. split.
      { unfold st. rewrite (step_other _ _ _ _ _ _ Hnth). reflexivity. }
      split. { unfold st, fail_step. rewrite Hnth. reflexivity. }
      unfold max_int. repeat split; try lia; auto.
    + (* FAIL *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start stack_p cap lim cs s st l junk pc pos rt).
      all: try solve [prune_cases].
      forward. forward.
      unfold post1. Exists pc pos l junk 1. entailer!.
      right. split; [reflexivity|]. split; [|repeat split; auto].
      unfold st, fail_step. rewrite Hnth. reflexivity.
    + (* END *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start stack_p cap lim cs s st l junk pc pos rt).
      all: try solve [prune_cases].
      forward.
      Exists (pos - start). entailer!.
      { replace (pos - start) with (Z.of_nat (Z.to_nat pos) - Z.of_nat (Z.to_nat start)) by lia.
        apply (post_match _ _ _ _ _ _ j st (Z.to_nat pos)); auto.
        - unfold st. rewrite (step_other _ _ _ _ _ _ Hnth). reflexivity.
        - lia. }
  - (* pc >= ncode: as OP_FAIL *)
    forward.
    unfold post1. Exists pc pos l junk 1. entailer!.
    right. repeat split; auto.
    unfold st, fail_step. rewrite (decode_nth_none _ _ _ _ H); auto.
    try rewrite !Int.signed_repr in * by rep_lia.
    rewrite Zlength_correct in *. lia.
  - unfold post1. Intros pc' pos' l' junk' fl.
    match goal with Hd : (fl = 0 /\ _) \/ _ |- _ => rename Hd into HD end.
    forward_if.
    + (* failed: pop *)
      destruct HD as [[-> _] | [-> [Hfs [-> [-> [-> ->]]]]]].
      { exfalso. match goal with N : ?x <> ?x |- _ => apply N; reflexivity end. }
      assert (Hst : step cs s st = fail (stk_of l) []) by (unfold st; apply fail_step_step; exact Hfs).
      pose proof (retries_snoc _ _ _ _ _ H11) as Hr. fold st in Hr. rewrite Hfs in Hr.
      forward.
      forward_if.
      * (* retry limit *)
        forward. Exists (-17). entailer!.
        apply (post_retry _ _ _ _ _ _ _ (S j)).
        change (nat_of subj) with s. change (init (Z.to_nat start)) with st0.
        rewrite Hr. lia.
      * forward_if.
        -- (* l = []: popped the sentinel *)
           forward. Exists (-1). entailer!.
           destruct l as [|e l0]; [|rewrite Zlength_cons in *; pose proof (Zlength_nonneg l0); lia].
           apply (post_nomatch _ _ _ _ _ _ _ j st); auto.
        -- (* pop the top entry *)
           destruct (rev l) as [|e lr] eqn:El.
           { exfalso. assert (l = []) by (rewrite <- (rev_involutive l), El; reflexivity). subst l.
             rewrite Zlength_nil in *. contradiction. }
           assert (Hl : l = rev lr ++ [e]) by (rewrite <- (rev_involutive l), El; reflexivity).
           subst l. clear El.
           rewrite map_app, <- app_assoc. simpl app.
           assert (Hsz : Zlength (rev lr ++ [e]) = Zlength (rev lr) + 1)
             by (rewrite Zlength_app, Zlength_cons, Zlength_nil; lia).
           rewrite Hsz in *.
           forward.
           rewrite sub_repr, add_repr. replace (Zlength (rev lr) + 1 - 1) with (Zlength (rev lr)) by lia.
           assert (Hcap : 0 <= Zlength (rev lr) < cap)
             by (pose proof (Zlength_nonneg (rev lr)); pose proof (Zlength_nonneg junk); lia).
           forward.
           { entailer!. rewrite Znth_mid_map. simpl. auto. }
           rewrite Znth_mid_map. change (fst (entry_rep e)) with (Vint (Int.repr (fst e))).
           forward.
           { entailer!. rewrite Znth_mid_map. simpl. auto. }
           rewrite Znth_mid_map. change (snd (entry_rep e)) with (Vint (Int.repr (snd e))).
           rewrite Forall_app in H17. destruct H17 as [Hok1 Hok2].
           apply Forall_inv in Hok2. destruct Hok2 as [He1 He2].
           Exists (S j) (fst e) (snd e) (rev lr) (entry_rep e :: junk) (rt + 1).
           entailer!.
           split.
           { apply (exec_snoc _ _ _ _ _ _ H11). fold st. rewrite Hst. unfold fail.
             rewrite pop_stk_of_snoc. reflexivity. }
           rewrite Zlength_cons. lia.
    + (* went on *)
      destruct HD as [[-> [Hstep [Hfs [Hpc [Hpos [Hlen Hok]]]]]] | [-> _]].
      2: { exfalso. match goal with N : 1 = 0 |- _ => discriminate N end. }
      forward.
      Exists (S j) pc' pos' l' junk' rt. entailer!.
      split.
      * apply (exec_snoc _ _ _ _ _ _ H11 Hstep).
      * rewrite (retries_snoc _ _ _ _ _ H11). fold st. rewrite Hfs. lia.
  - (* the loop never breaks *)
    first [ (go_lowerx; contradiction) | (Intros; contradiction) | (normalize; contradiction) ].
Qed.
