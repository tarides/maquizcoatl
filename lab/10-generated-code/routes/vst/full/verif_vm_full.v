(* Experiment #10, P4, VST: vm/vm_full.c (frozen, sha256 6f1fe452...f6e4),
   translated by clightgen -normalize, against vm_post (vm/rocq/Spec.v;
   vm/DESIGN.md sections 3 and 6), for all ten operations. *)
Require Import VST.floyd.proofauto.
From S Require Import Syntax Vm Spec VmFacts FullFacts FullRep.
Require Import vm_full.
Local Open Scope Z.

(* The state after the dispatch, before the failure handling: either the
   step went on (fl = 0) to a new state, or it failed (fl = 1) and the
   pop is still to do. *)
Definition post1 (shc : share) (code_p : val) (code : list operation) (shs : share)
    (strs_p : val) (pool : list Z) (subj_p : val) (subj : list Z) (start : Z)
    (regs_p : val) (nregs : Z) (stack_p : val) (cap lim : Z) (cs : list instr)
    (s : list nat) (st : state) (l : list quad) (junk : list (reptype t_entry))
    (m : mcaps) (rv : list Z) (pc pos rt : Z) : environ -> mpred :=
  (EX pc' : Z, EX pos' : Z, EX l' : list quad, EX junk' : list (reptype t_entry),
   EX m' : mcaps, EX rv' : list Z, EX fl : Z,
    PROP (((fl = 0 /\ step cs s st = Next (St (Z.to_nat pc') (Z.to_nat pos') m' (stkf l'))
             /\ fail_step cs s st = false
             /\ 0 <= pc' <= max_int /\ start <= pos' <= Zlength subj
             /\ (Zlength l' + Zlength junk' = cap)%Z
             /\ Forall (ent_ok start (Zlength subj) nregs) l'
             /\ caps_rel nregs rv' m' /\ Zlength rv' = 2 * nregs /\ rv_ok (Zlength subj) rv')
          \/ (fl = 1 /\ fail_step cs s st = true /\ pc' = pc /\ pos' = pos /\ l' = l
              /\ junk' = junk /\ m' = m /\ rv' = rv))%Z)
    LOCAL (temp _failed (Vint (Int.repr fl)); temp _pc (Vint (Int.repr pc'));
           temp _pos (Vint (Int.repr pos')); temp _sp (Vint (Int.repr (Zlength l')));
           temp _retries (Vint (Int.repr rt));
           temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
           temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
           temp _start (Vint (Int.repr start)); temp _regs regs_p;
           temp _nregs (Vint (Int.repr nregs)); temp _stack stack_p;
           temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at Ews (tarray tint (2 * nregs)) (int_vals rv') regs_p;
         data_at Ews (tarray t_entry cap) (map entry_rep l' ++ junk') stack_p))%assert.

Lemma rv_ok_init : forall len n, 0 <= len -> rv_ok len (Zrepeat (-1) n).
Proof.
  intros. unfold rv_ok, Zrepeat. apply Forall_forall. intros x Hx.
  apply repeat_spec in Hx. lia.
Qed.

Lemma int_vals_upd : forall l i v,
  upd_Znth i (int_vals l) (Vint (Int.repr v)) = int_vals (upd_Znth i l v).
Proof.
  intros. unfold int_vals.
  first [ rewrite !upd_Znth_map; reflexivity | rewrite <- !upd_Znth_map; reflexivity ].
Qed.

Ltac absurd_case :=
  exfalso;
  first
  [ match goal with N : ?x <> ?x |- _ => apply N; reflexivity end
  | match goal with E : Int.repr ?x = Int.repr ?y |- _ =>
      apply repr_inj_signed in E; [lia | rep_lia | rep_lia] end
  | match goal with E : ?x = ?y |- _ => assert (x <> y) by (intro; lia); contradiction end ].

Ltac prune_cases :=
  first
  [ match goal with E : ?x = ?y |- _ => assert (x <> y) by (intro; lia); contradiction end
  | match goal with N : Int.unsigned (Int.repr ?x) <> Int.unsigned (Int.repr ?x) |- _ =>
      exfalso; apply N; reflexivity end ].

Lemma body_vm_match : semax_body Vprog Gprog f_vm_match vm_match_spec.
Proof.
  start_function.
  unfold max_int in *.
  (* no capture set *)
  forward.
  forward_while (EX i : Z,
    PROP (0 <= i <= nregs)
    LOCAL (temp _i (Vint (Int.repr i));
           temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
           temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
           temp _start (Vint (Int.repr start)); temp _regs regs_p;
           temp _nregs (Vint (Int.repr nregs)); temp _stack stack_p;
           temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at Ews (tarray tint (2 * nregs))
           (int_vals (Zrepeat (-1) (2 * i)) ++ Zrepeat Vundef (2 * nregs - 2 * i)) regs_p;
         data_at_ Ews (tarray t_entry cap) stack_p))%assert.
  { Exists 0. entailer!. unfold int_vals. simpl app.
    unfold data_at_, field_at_, data_at. apply derives_refl. }
  { entailer!. }
  { forward. forward. forward.
    Exists (i + 1). entailer!. unfold int_vals. list_solve. }
  assert (i = nregs) by lia. subst i.
  rewrite Z.sub_diag, Zrepeat_0, app_nil_r.
  forward. forward. forward. forward.
  set (s := nat_of subj).
  set (st0 := init (Z.to_nat start)).
  forward_loop (EX j : nat, EX pc : Z, EX pos : Z, EX l : list quad,
                EX junk : list (reptype t_entry), EX rt : Z, EX m : mcaps, EX rv : list Z,
    PROP (exec j cs s st0 = Some (St (Z.to_nat pc) (Z.to_nat pos) m (stkf l));
          retries j cs s st0 = Z.to_nat rt; 0 <= rt < lim;
          0 <= pc <= max_int; start <= pos <= Zlength subj;
          (Zlength l + Zlength junk = cap)%Z; Forall (ent_ok start (Zlength subj) nregs) l;
          caps_rel nregs rv m; (Zlength rv = 2 * nregs)%Z; rv_ok (Zlength subj) rv)
    LOCAL (temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
           temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt));
           temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
           temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
           temp _start (Vint (Int.repr start)); temp _regs regs_p;
           temp _nregs (Vint (Int.repr nregs)); temp _stack stack_p;
           temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at Ews (tarray tint (2 * nregs)) (int_vals rv) regs_p;
         data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p))%assert
  break: (PROP (False) LOCAL () SEP ()).
  { Exists 0%nat 0 start (@nil quad) (Zrepeat (default_val t_entry) cap) 0
      (@nil (nat * (option nat * option nat))) (Zrepeat (-1) (2 * nregs)).
    entailer!.
    all: try (repeat split; try first [ apply caps_init; lia | rewrite Zlength_Zrepeat; lia
      | (apply rv_ok_init; apply Zlength_nonneg) ]).
    all: try list_solve. }
  Intros j pc pos l junk rt m rv.
  unfold max_int in *.
  set (st := St (Z.to_nat pc) (Z.to_nat pos) m (stkf l)).
  forward.
  forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                cs s st l junk m rv pc pos rt).
  - (* pc < ncode *)
    try rewrite !Int.signed_repr in * by rep_lia.
    assert (Hlen : length cs = length code) by (apply (decode_length pool); auto).
    destruct (decode_nth pool code cs (Z.to_nat pc) H) as [i [Hn1 [Hdec Hnth]]].
    { rewrite Zlength_correct in *. lia. }
    assert (Hz : Znth pc code = nth (Z.to_nat pc) code (0, 0, 0)).
    { unfold Znth. destruct (Z_lt_dec pc 0); [lia|reflexivity]. }
    destruct (Znth pc code) as [[c a] b] eqn:Eop.
    rewrite <- Hz in Hdec.
    assert (Hgrp : grp_ok (Z.to_nat nregs) i)
      by (rewrite Forall_forall in H1; apply H1; eapply nth_error_In; eauto).
    assert (Hok : op_ok (c, a, b)) by (rewrite <- Eop; apply Forall_Znth; auto; lia).
    destruct Hok as [Hc [Ha Hb]].
    forward.
    { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
    rewrite Znth_map by lia. rewrite Eop. simpl.
    destruct (decode_cases pool c a b i Hdec)
      as [[-> [-> [Ha' [Hb' Hab]]]] | [[-> [-> Ha']] | [[-> [-> Ha']] | [[-> ->] |
          [[-> [-> Ha']] | [[-> [-> Ha']] | [[-> [-> Ha']] | [[-> [-> Ha']] | [[-> [-> Ha']] |
          [-> ->]]]]]]]]]];
      unfold max_int in *.
    + (* STR *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* PUSH *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* JUMP *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* FAIL *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* MEM_START *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* MEM_START_PUSH *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* MEM_END *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* EMPTY_START *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* EMPTY_END *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
    + (* END *)
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      admit.
  - (* pc >= ncode: as OP_FAIL *)
    forward.
    unfold post1. Exists pc pos l junk m rv 1. entailer!.
    right. repeat split; auto.
    unfold st, fail_step. rewrite (decode_nth_none _ _ _ _ H); auto.
    try rewrite !Int.signed_repr in * by rep_lia.
    rewrite Zlength_correct in *. lia.
  - unfold post1. Intros pc' pos' l' junk' m' rv' fl.
    match goal with Hd : (fl = 0 /\ _) \/ _ |- _ => rename Hd into HD end.
    forward_if.
    + (* failed: count the retry, then pop *)
      destruct HD as [[-> _] | [-> [Hfs [-> [-> [-> [-> [-> ->]]]]]]]].
      { exfalso. match goal with N : ?x <> ?x |- _ => apply N; reflexivity end. }
      assert (Hst : step cs s st = fail (stkf l) m) by (unfold st; apply fail_step_step; exact Hfs).
      match goal with Hx : exec j cs s st0 = Some _ |- _ => rename Hx into Hex end.
      pose proof (retries_snoc _ _ _ _ _ Hex) as Hr. fold st in Hr. rewrite Hfs in Hr.
      forward.
      forward_if.
      * (* retry limit *)
        forward. Exists (-17) rv. entailer!.
        apply (post_retry _ _ _ _ _ _ _ (S j)).
        change (nat_of subj) with s. change (init (Z.to_nat start)) with st0.
        rewrite Hr. lia.
      * forward.
        (* pop to the first alternative (Vm.pop), restoring captures *)
        forward_while (EX k : Z, EX pf : Z, EX pcv : Z, EX posv : Z, EX m2 : mcaps, EX rv2 : list Z,
          PROP (0 <= k <= Zlength l; caps_rel nregs rv2 m2; (Zlength rv2 = 2 * nregs)%Z;
                rv_ok (Zlength subj) rv2;
                ((pf = 1 /\ pop (stkf l) m = pop (stkf (sublist 0 k l)) m2) \/
                 (pf = 0 /\ pop (stkf l) m =
                    Some (St (Z.to_nat pcv) (Z.to_nat posv) m2 (stkf (sublist 0 k l)))
                  /\ 0 <= pcv <= Int.max_signed /\ start <= posv <= Zlength subj))%Z)
          LOCAL (temp _popping (Vint (Int.repr pf)); temp _pc (Vint (Int.repr pcv));
                 temp _pos (Vint (Int.repr posv)); temp _sp (Vint (Int.repr k));
                 temp _retries (Vint (Int.repr (rt + 1)));
                 temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
                 temp _strs strs_p; temp _subject subj_p;
                 temp _len (Vint (Int.repr (Zlength subj)));
                 temp _start (Vint (Int.repr start)); temp _regs regs_p;
                 temp _nregs (Vint (Int.repr nregs)); temp _stack stack_p;
                 temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
          SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
               data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
               data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
               data_at Ews (tarray tint (2 * nregs)) (int_vals rv2) regs_p;
               data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p))%assert.
        { Exists (Zlength l) 1 pc pos m rv. entailer!.
          left. split; auto. rewrite sublist_same by lia. reflexivity. }
        { entailer!. }
        { (* one entry *)
          match goal with Hd : (pf = 1 /\ _) \/ _ |- _ => destruct Hd as [[-> Hpp] | [-> _]] end.
          2: { exfalso. match goal with N : Int.repr 0 <> Int.repr 0 |- _ => apply N; reflexivity
                                        | N : 0 <> 0 |- _ => apply N; reflexivity end. }
          forward_if.
          - (* sp = 0: popped the sentinel *)
            assert (Hn : step cs s st = Halt None).
            { rewrite Hst. unfold fail. rewrite Hpp.
              assert (k = 0) by (subst; auto; lia). subst k. rewrite sublist_nil. reflexivity. }
            forward. Exists (-1) rv2. entailer!.
            change (nat_of subj) with s. change (init (Z.to_nat start)) with st0.
            apply (post_nomatch _ _ _ _ _ _ _ j st Hex Hn).
          - forward.
            assert (Hk : 0 <= k - 1 < Zlength l) by lia.
            assert (Hent : ent_ok start (Zlength subj) nregs (Znth (k - 1) l))
              by (apply Forall_ent_Znth; auto).
            destruct (Znth (k - 1) l) as [[[t ea] eb] ec] eqn:Ee.
            assert (Hsub : sublist 0 k l = sublist 0 (k - 1) l ++ [(t, ea, eb, ec)]).
            { rewrite <- Ee. replace k with (k - 1 + 1) at 1 by lia. apply sublist_snoc. lia. }
            rewrite sub_repr.
            forward.
            all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
            rewrite Znth_stk by lia. rewrite Ee. simpl.
            destruct Hent as [[-> [Hea Heb]] | [[-> [Hea [Heb Hec]]] | [-> [Hea Heb]]]].
            + (* tag 0: the alternative *)
              forward_if.
              * forward.
                all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
                rewrite Znth_stk by lia. rewrite Ee. simpl.
                forward.
                all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
                rewrite Znth_stk by lia. rewrite Ee. simpl.
                forward.
                Exists (k - 1, 0, ea, eb, m2, rv2). simpl fst; simpl snd. entailer!.
                right. split; [reflexivity|]. split; [|unfold max_int in *; rep_lia].
                rewrite Hpp, Hsub, pop_stkf_snoc. reflexivity.
              * absurd_case.
            + (* tag 1: restore the saved captures of group ea *)
              forward_if.
              { absurd_case. }
              forward_if.
              * forward.
                all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
                rewrite Znth_stk by lia. rewrite Ee. simpl.
                forward.
                all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
                rewrite Znth_stk by lia. rewrite Ee. simpl.
                forward.
                all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
                rewrite Znth_stk by lia. rewrite Ee. simpl.
                forward. forward.
                Exists (k - 1, 1, pcv, posv, mset (Z.to_nat ea) (opt eb, opt ec) m2,
                        upd_Znth (2 * ea - 1) (upd_Znth (2 * ea - 2) rv2 eb) ec).
                simpl fst; simpl snd. entailer!.
                { split; [apply caps_set2; auto; lia|].
                  split; [rewrite !Zlength_upd_Znth; auto|].
                  split; [apply rv_ok_upd; [apply rv_ok_upd; [auto | lia | lia] | lia |
                          rewrite Zlength_upd_Znth; lia]|].
                  left. split; [reflexivity|]. rewrite Hpp, Hsub, pop_stkf_snoc. reflexivity. }
                rewrite !int_vals_upd. apply derives_refl.
              * absurd_case.
            + (* tag 2: an iteration start, dropped *)
              forward_if.
              { absurd_case. }
              forward_if.
              { absurd_case. }
              forward.
              Exists (k - 1, 1, pcv, posv, m2, rv2). simpl fst; simpl snd. entailer!.
              left. split; [reflexivity|].
              rewrite Hpp, Hsub, pop_stkf_snoc. reflexivity. }
        match goal with Hd : (pf = 1 /\ _) \/ _ |- _ =>
          destruct Hd as [[-> _] | [-> [Hpop [Hpcv Hposv]]]] end.
        { absurd_case. }
        forward.
        Exists (S j) pcv posv (sublist 0 k l) (map entry_rep (sublist k (Zlength l) l) ++ junk)
          (rt + 1) m2 rv2.
        entailer!.
        { split; [apply (exec_snoc _ _ _ _ st _ Hex); rewrite Hst; unfold fail; rewrite Hpop;
                  reflexivity|].
          split; [rewrite Zlength_app, Zlength_map, !Zlength_sublist by lia; lia|].
          split; [apply Forall_sublist; auto|].
          rewrite Zlength_sublist by lia. do 2 f_equal. lia. }
        rewrite app_assoc, <- map_app, sublist_rejoin, sublist_same by lia. apply derives_refl.
    + (* went on *)
      destruct HD as [[-> [Hstep [Hfs [Hpc [Hpos [Hlen [Hok [Hc [Hrl Hrv]]]]]]]]] | [-> _]].
      2: { exfalso. match goal with N : 1 = 0 |- _ => discriminate N end. }
      match goal with Hx : exec j cs s st0 = Some _ |- _ => rename Hx into Hex end.
      forward.
      Exists (S j) pc' pos' l' junk' rt m' rv'. entailer!.
      split.
      * apply (exec_snoc _ _ _ _ _ _ Hex Hstep).
      * rewrite (retries_snoc _ _ _ _ _ Hex). fold st. rewrite Hfs. lia.
  - (* the loop never breaks *)
    first [ (go_lowerx; contradiction) | (Intros; contradiction) | (normalize; contradiction) ].
Admitted.
