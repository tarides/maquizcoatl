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

Lemma depth_push : forall pc pos m e l, depth (St pc pos m (e :: stkf l)) = S (length l).
Proof.
  intros. unfold depth, stkf. cbn [length]. rewrite length_app, length_rev, length_map.
  cbn [length]. lia.
Qed.

Lemma Znth_int_vals : forall l i, 0 <= i < Zlength l -> Znth i (int_vals l) = Vint (Int.repr (Znth i l)).
Proof. intros. unfold int_vals. rewrite !Znth_map by (rewrite ?Zlength_map; lia). reflexivity. Qed.

(* ---- END: the normalisation loop over the groups ---- *)

Definition norm1 (rv : list Z) (i s0 : Z) : list Z :=
  if s0 <? 0 then upd_Znth (2 * i + 1) rv (-1) else rv.
Definition norm2 (rv : list Z) (i e0 : Z) : list Z :=
  if e0 <? 0 then upd_Znth (2 * i) rv (-1) else rv.

Definition end_inv (n len : Z) (rv rv' : list Z) (i : Z) : Prop :=
  Zlength rv' = 2 * n /\ rv_ok len rv' /\
  (forall k, 1 <= k <= n -> rb rv' k = rb rv k) /\
  (forall k, 1 <= k <= i ->
     (Znth (2 * k - 2) rv' = -1 /\ Znth (2 * k - 1) rv' = -1) \/
     (0 <= Znth (2 * k - 2) rv' /\ 0 <= Znth (2 * k - 1) rv')) /\
  (forall q, 2 * i <= q < 2 * n -> Znth q rv' = Znth q rv).

Lemma norm_Znth : forall rv i s0 e0 q,
  0 <= 2 * i -> 2 * i + 1 < Zlength rv -> 0 <= q < Zlength rv ->
  Znth q (norm2 (norm1 rv i s0) i e0) =
  if Z.eq_dec q (2 * i) then (if e0 <? 0 then -1 else Znth q rv)
  else if Z.eq_dec q (2 * i + 1) then (if s0 <? 0 then -1 else Znth q rv)
  else Znth q rv.
Proof.
  intros. unfold norm1, norm2.
  destruct (s0 <? 0), (e0 <? 0); rewrite ?Znth_upd by (rewrite ?Zlength_upd_Znth; lia);
  repeat match goal with |- context [Z.eq_dec ?x ?y] => destruct (Z.eq_dec x y) end;
  try lia; auto.
Qed.

Lemma norm_len : forall rv i s0 e0, 0 <= 2 * i -> 2 * i + 1 < Zlength rv ->
  Zlength (norm2 (norm1 rv i s0) i e0) = Zlength rv.
Proof.
  intros. unfold norm1, norm2. destruct (s0 <? 0), (e0 <? 0); rewrite ?Zlength_upd_Znth; auto.
Qed.

Lemma end_inv_init : forall n len rv, Zlength rv = 2 * n -> rv_ok len rv -> end_inv n len rv rv 0.
Proof.
  intros. unfold end_inv. split; auto. split; auto.
  split; [intros; reflexivity|]. split; [intros; lia|]. intros; reflexivity.
Qed.

Ltac case_ifs :=
  repeat match goal with |- context [Z.eq_dec ?x ?y] => destruct (Z.eq_dec x y); try lia end;
  repeat match goal with |- context [?x <? ?y] => destruct (Z.ltb_spec x y) end;
  repeat match goal with |- context [?x <=? ?y] => destruct (Z.leb_spec x y) end;
  simpl; try lia; auto.

Lemma end_inv_step : forall n len rv rv' i, 0 <= i < n -> 0 <= len ->
  end_inv n len rv rv' i ->
  end_inv n len rv (norm2 (norm1 rv' i (Znth (2 * i) rv')) i (Znth (2 * i + 1) rv')) (i + 1).
Proof.
  intros n len rv rv' i Hi Hl [L [Ok [Rb [Nm Eq]]]].
  assert (Hs0 : -1 <= Znth (2 * i) rv' <= len) by (apply rv_Znth; auto; lia).
  assert (He0 : -1 <= Znth (2 * i + 1) rv' <= len) by (apply rv_Znth; auto; lia).
  pose proof (norm_Znth rv' i (Znth (2 * i) rv') (Znth (2 * i + 1) rv')) as Zq.
  unfold end_inv. split; [rewrite norm_len by lia; auto|]. split.
  { unfold norm1, norm2.
    destruct (Znth (2 * i) rv' <? 0), (Znth (2 * i + 1) rv' <? 0);
      repeat apply rv_ok_upd; auto; rewrite ?Zlength_upd_Znth; lia. }
  split.
  { intros k Hk. rewrite <- Rb by auto. unfold rb. rewrite !Zq by lia.
    destruct (Z.eq_dec k (i + 1)) as [->|Hne].
    - replace (2 * (i + 1) - 2) with (2 * i) by lia.
      replace (2 * (i + 1) - 1) with (2 * i + 1) by lia. case_ifs.
    - case_ifs. }
  split.
  { intros k Hk. rewrite !Zq by lia.
    destruct (Z.eq_dec k (i + 1)) as [->|Hne].
    - replace (2 * (i + 1) - 2) with (2 * i) by lia.
      replace (2 * (i + 1) - 1) with (2 * i + 1) by lia. case_ifs.
    - case_ifs. apply Nm. lia. }
  intros q Hq. rewrite Zq by lia. case_ifs. apply Eq. lia.
Qed.

Lemma end_inv_done : forall n len rv rv', 0 <= n -> end_inv n len rv rv' n ->
  read_back (Z.to_nat n) rv' = read_back (Z.to_nat n) rv /\ regs_norm n rv'.
Proof.
  intros n len rv rv' Hn [L [Ok [Rb [Nm Eq]]]]. split.
  - unfold read_back. apply map_ext_in. intros k Hk. apply in_seq in Hk. apply Rb. lia.
  - unfold regs_norm. intros. apply Nm. lia.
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
  match goal with Hx : exec j cs s st0 = Some _ |- _ => rename Hx into Hex end.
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
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      assert (Hbp : bytes_ok pool) by auto. assert (Hbs : bytes_ok subj) by auto.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      * (* b > len - pos: the string does not fit *)
        forward.
        unfold post1. Exists pc pos l junk m rv 1. entailer!.
        right. repeat split; auto. rewrite Hfs.
        destruct (is_prefix _ _) eqn:Ep; [|reflexivity].
        apply (proj1 (str_match_iff pool subj a b pos Hbp Hbs ltac:(lia) ltac:(lia)
                 ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))) in Ep.
        rewrite <- Zlength_correct in Ep. lia.
      * (* the bytes are compared *)
        forward.
        forward_loop (EX k : Z,
          PROP (0 <= k <= b; forall q, 0 <= q < k -> Znth (pos + q) subj = Znth (a + q) pool)
          LOCAL (temp _i (Vint (Int.repr k)); temp _failed (Vint (Int.repr 0));
                 temp _a (Vint (Int.repr a)); temp _b (Vint (Int.repr b));
                 temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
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
        break: (EX fl : Z,
          PROP ((fl = 0 /\ forall q, 0 <= q < b -> Znth (pos + q) subj = Znth (a + q) pool) \/
                (fl = 1 /\ exists q, 0 <= q < b /\ Znth (pos + q) subj <> Znth (a + q) pool))
          LOCAL (temp _failed (Vint (Int.repr fl));
                 temp _a (Vint (Int.repr a)); temp _b (Vint (Int.repr b));
                 temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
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
               data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p))%assert.
        { Exists 0. entailer!. }
        { Intros k.
          match goal with Hq : forall q, 0 <= q < k -> _ |- _ => rename Hq into Hall0 end.
          forward_if.
          2: { (* k >= b: every byte matched *)
               forward. Exists 0. entailer!. left. split; auto. intros q Hq. apply Hall0. lia. }
          assert (Hk : 0 <= pos + k < Zlength subj) by (rewrite !Zlength_correct in *; lia).
          assert (Hk2 : 0 <= a + k < Zlength pool) by lia.
          pose proof (bytes_Znth subj (pos + k) Hbs Hk) as Hbs1.
          pose proof (bytes_Znth pool (a + k) Hbp Hk2) as Hbp1.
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
          intros q Hq. destruct (Z.eq_dec q k) as [->|Hne]; [|apply Hall0; lia].
          auto. }
        Intros fl.
        forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
        { (* matched: pos += b, pc += 1 *)
          forward. forward.
          unfold post1. Exists (pc + 1) (pos + b) l junk m rv 0. entailer!.
          assert (Hall : forall q, 0 <= q < b -> Znth (pos + q) subj = Znth (a + q) pool).
          { match goal with Hd : _ \/ (0 = 1 /\ _) |- _ =>
              destruct Hd as [[_ Hall] | [Hf _]]; [exact Hall | discriminate] end. }
          assert (Hpre : is_prefix (nat_of (slice pool a b)) (skipn (Z.to_nat pos) s) = true).
          { apply (proj2 (str_match_iff pool subj a b pos Hbp Hbs ltac:(lia) ltac:(lia)
                     ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))).
            split; [rewrite <- Zlength_correct; lia|].
            intros q Hq. rewrite <- !Znth_nth_Z by lia. auto. }
          left. rewrite Hpre in Hstep, Hfs. split; auto. split.
          - rewrite Hstep. rewrite length_slice by lia. do 3 f_equal; lia.
          - unfold max_int. repeat split; try lia; auto. }
        { (* a byte differs *)
          match goal with Hd : (fl = 0 /\ _) \/ _ |- _ =>
            destruct Hd as [[Hf _] | [Hf1 Hex1]];
            [subst fl; exfalso; match goal with N : ?x <> ?x |- _ => apply N; reflexivity end | ] end.
          subst fl. destruct Hex1 as [q [Hq Hne]].
          forward.
          unfold post1. Exists pc pos l junk m rv 1. entailer!.
          right. repeat split; auto. rewrite Hfs.
          destruct (is_prefix _ _) eqn:Ep; [|reflexivity].
          apply (proj1 (str_match_iff pool subj a b pos Hbp Hbs ltac:(lia) ltac:(lia)
                     ltac:(rewrite <- Zlength_correct; lia) ltac:(rewrite <- Zlength_correct; lia))) in Ep.
          destruct Ep as [_ Ep]. exfalso. apply Hne. rewrite !Znth_nth_Z by lia. apply Ep. lia. }
      * (* break *)
        forward. apply ENTAIL_refl.
    + (* PUSH *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward_if.
      * (* sp >= cap: the stack limit *)
        forward. Exists (-15) rv. entailer!.
        apply (post_stack _ _ _ _ _ _ _ (S j)).
        pose proof (exec_snoc _ _ _ _ st _ Hex Hstep) as Hx.
        pose proof (depth_le_maxdepth _ _ _ _ _ Hx) as Hd.
        rewrite depth_push in Hd.
        change (nat_of subj) with s. change (init (Z.to_nat start)) with st0.
        pose proof (Zlength_nonneg junk). rewrite !Zlength_correct in *. lia.
      * destruct junk as [|j0 junk'].
        { exfalso. rewrite Zlength_nil in *. lia. }
        assert (Hsp : 0 <= Zlength l < cap)
          by (rewrite Zlength_cons in *; pose proof (Zlength_nonneg junk'); pose proof (Zlength_nonneg l); lia).
        forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
        rewrite Znth_map by lia. rewrite Eop. simpl.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map. simpl fst; simpl snd.
        replace (map entry_rep l ++ entry_rep (0, a, pos, 0) :: junk')
          with (map entry_rep (l ++ [(0, a, pos, 0)]) ++ junk')
          by (rewrite map_app, <- app_assoc; reflexivity).
        forward. forward. forward.
        assert (Hs' : step cs s st = Next (St (Z.to_nat (pc + 1)) (Z.to_nat pos) m (stkf (l ++ [(0, a, pos, 0)]))))
          by (rewrite Hstep, stkf_app1; replace (Z.to_nat (pc + 1)) with (S (Z.to_nat pc)) by lia;
              reflexivity).
        assert (Hf' : Forall (ent_ok start (Zlength subj) nregs) (l ++ [(0, a, pos, 0)])).
        { apply Forall_app. split; auto. constructor; [|constructor].
          unfold ent_ok, max_int. left. repeat split; lia. }
        assert (Hz' : Zlength (l ++ [(0, a, pos, 0)]) = Zlength l + 1)
          by (rewrite Zlength_app, Zlength_cons, Zlength_nil; reflexivity).
        unfold post1. Exists (pc + 1) pos (l ++ [(0, a, pos, 0)]) junk' m rv 0.
        rewrite Hz'. entailer!.
        unfold max_int in *. left. repeat split; auto; try lia; try (rewrite Zlength_cons in *; lia).
        apply derives_refl'. f_equal.
        all: first [ (rewrite map_app, <- app_assoc; reflexivity)
                   | (f_equal; rewrite ?Zlength_cons, ?Zlength_app, ?Zlength_nil; simpl; lia) ].
    + (* JUMP *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      forward.
      unfold post1. Exists a pos l junk m rv 0. entailer!.
      unfold max_int in *. left. repeat split; auto; lia.
    + (* FAIL *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward. forward.
      unfold post1. Exists pc pos l junk m rv 1. entailer!.
      right. repeat split; auto.
    + (* MEM_START *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      assert (Hk : 1 <= a <= nregs) by (simpl in Hgrp; lia).
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      forward. forward. forward.
      assert (Hs' : step cs s st = Next (St (Z.to_nat (pc + 1)) (Z.to_nat pos) (mset (Z.to_nat a) (Some (Z.to_nat pos), snd (mget (Z.to_nat a) m)) m) (stkf l)))
        by (rewrite Hstep; replace (Z.to_nat (pc + 1)) with (S (Z.to_nat pc)) by lia; reflexivity).
      assert (Hc' := caps_memstart nregs rv m a pos ltac:(auto) Hk ltac:(lia) ltac:(auto)).
      assert (Hl' : Zlength (upd_Znth (2 * a - 2) rv pos) = 2 * nregs) by (rewrite Zlength_upd_Znth; auto).
      assert (Ho' : rv_ok (Zlength subj) (upd_Znth (2 * a - 2) rv pos)) by (apply rv_ok_upd; auto; lia).
      unfold post1. Exists (pc + 1) pos l junk (mset (Z.to_nat a) (Some (Z.to_nat pos), snd (mget (Z.to_nat a) m)) m) (upd_Znth (2 * a - 2) rv pos) 0.
      entailer!.
      { unfold max_int in *. left. repeat split; auto; lia. }
      rewrite int_vals_upd. apply derives_refl.
    + (* MEM_START_PUSH *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      assert (Hk : 1 <= a <= nregs) by (simpl in Hgrp; lia).
      match goal with Hc : caps_rel nregs rv m |- _ => rename Hc into Hcaps end.
      match goal with Hc : rv_ok (Zlength subj) rv |- _ => rename Hc into Hrok end.
      match goal with Hc : Zlength rv = 2 * nregs |- _ => rename Hc into Hrl end.
      assert (Hs0 : -1 <= Znth (2 * a - 2) rv <= Zlength subj) by (apply rv_Znth; auto; lia).
      assert (He0 : -1 <= Znth (2 * a - 1) rv <= Zlength subj) by (apply rv_Znth; auto; lia).
      assert (Hmg : mget (Z.to_nat a) m = (opt (Znth (2 * a - 2) rv), opt (Znth (2 * a - 1) rv)))
        by (apply Hcaps; lia).
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward_if.
      * (* sp >= cap: the stack limit *)
        forward. Exists (-15) rv. entailer!.
        apply (post_stack _ _ _ _ _ _ _ (S j)).
        pose proof (exec_snoc _ _ _ _ st _ Hex Hstep) as Hx.
        pose proof (depth_le_maxdepth _ _ _ _ _ Hx) as Hd.
        rewrite depth_push in Hd.
        change (nat_of subj) with s. change (init (Z.to_nat start)) with st0.
        pose proof (Zlength_nonneg junk). rewrite !Zlength_correct in *. lia.
      * destruct junk as [|j0 junk'].
        { exfalso. rewrite Zlength_nil in *. lia. }
        assert (Hsp : 0 <= Zlength l < cap)
          by (rewrite Zlength_cons in *; pose proof (Zlength_nonneg junk'); pose proof (Zlength_nonneg l); lia).
        forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
        rewrite Znth_map by lia. rewrite Eop. simpl.
        forward.
        all: try solve [entailer!; rewrite ?Znth_int_vals by lia; auto].
        rewrite Znth_int_vals by lia.
        forward.
        all: try solve [entailer!; rewrite ?Znth_int_vals by lia; auto].
        rewrite Znth_int_vals by lia.
        set (s0 := Znth (2 * a - 2) rv) in *. set (e0 := Znth (2 * a - 1) rv) in *.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map. simpl fst; simpl snd.
        replace (map entry_rep l ++ entry_rep (1, a, s0, e0) :: junk')
          with (map entry_rep (l ++ [(1, a, s0, e0)]) ++ junk')
          by (rewrite map_app, <- app_assoc; reflexivity).
        forward. forward. forward. forward. forward.
        replace (Int.neg (Int.repr 1)) with (Int.repr (-1)) by (rewrite neg_repr; reflexivity).
        rewrite !int_vals_upd.
        assert (Hs' : step cs s st = Next (St (Z.to_nat (pc + 1)) (Z.to_nat pos)
                  (mset (Z.to_nat a) (Some (Z.to_nat pos), None) m) (stkf (l ++ [(1, a, s0, e0)]))))
          by (rewrite Hstep, stkf_app1, Hmg; replace (Z.to_nat (pc + 1)) with (S (Z.to_nat pc)) by lia;
              reflexivity).
        set (rv2 := upd_Znth (2 * a - 1) (upd_Znth (2 * a - 2) rv pos) (-1)).
        assert (Hc' : caps_rel nregs rv2 (mset (Z.to_nat a) (Some (Z.to_nat pos), None) m)).
        { replace (Some (Z.to_nat pos), @None nat) with (opt pos, opt (-1))
            by (rewrite opt_nonneg by lia; reflexivity).
          apply caps_set2; auto. }
        assert (Hl' : Zlength rv2 = 2 * nregs) by (unfold rv2; rewrite !Zlength_upd_Znth; auto).
        assert (Ho' : rv_ok (Zlength subj) rv2)
          by (unfold rv2; apply rv_ok_upd; [apply rv_ok_upd; auto; lia | lia |
                                            rewrite Zlength_upd_Znth; lia]).
        assert (Hf' : Forall (ent_ok start (Zlength subj) nregs) (l ++ [(1, a, s0, e0)])).
        { apply Forall_app. split; auto. constructor; [|constructor].
          unfold ent_ok, max_int. right; left. repeat split; lia. }
        assert (Hz' : Zlength (l ++ [(1, a, s0, e0)]) = Zlength l + 1)
          by (rewrite Zlength_app, Zlength_cons, Zlength_nil; reflexivity).
        unfold post1. Exists (pc + 1) pos (l ++ [(1, a, s0, e0)]) junk'
          (mset (Z.to_nat a) (Some (Z.to_nat pos), None) m) rv2 0.
        rewrite Hz'. entailer!.
        { unfold max_int in *. left. repeat split; auto; try lia; try (rewrite Zlength_cons in *; lia). }
        apply derives_refl'. f_equal.
        all: first [ (rewrite map_app, <- app_assoc; reflexivity)
                   | (f_equal; rewrite ?Zlength_cons, ?Zlength_app, ?Zlength_nil; simpl; lia) ].
    + (* MEM_END *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      assert (Hk : 1 <= a <= nregs) by (simpl in Hgrp; lia).
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      forward. forward. forward.
      assert (Hs' : step cs s st = Next (St (Z.to_nat (pc + 1)) (Z.to_nat pos) (mset (Z.to_nat a) (fst (mget (Z.to_nat a) m), Some (Z.to_nat pos)) m) (stkf l)))
        by (rewrite Hstep; replace (Z.to_nat (pc + 1)) with (S (Z.to_nat pc)) by lia; reflexivity).
      assert (Hc' := caps_memend nregs rv m a pos ltac:(auto) Hk ltac:(lia) ltac:(auto)).
      assert (Hl' : Zlength (upd_Znth (2 * a - 1) rv pos) = 2 * nregs) by (rewrite Zlength_upd_Znth; auto).
      assert (Ho' : rv_ok (Zlength subj) (upd_Znth (2 * a - 1) rv pos)) by (apply rv_ok_upd; auto; lia).
      unfold post1. Exists (pc + 1) pos l junk (mset (Z.to_nat a) (fst (mget (Z.to_nat a) m), Some (Z.to_nat pos)) m) (upd_Znth (2 * a - 1) rv pos) 0.
      entailer!.
      { unfold max_int in *. left. repeat split; auto; lia. }
      rewrite int_vals_upd. apply derives_refl.
    + (* EMPTY_START *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward_if.
      * (* sp >= cap: the stack limit *)
        forward. Exists (-15) rv. entailer!.
        apply (post_stack _ _ _ _ _ _ _ (S j)).
        pose proof (exec_snoc _ _ _ _ st _ Hex Hstep) as Hx.
        pose proof (depth_le_maxdepth _ _ _ _ _ Hx) as Hd.
        rewrite depth_push in Hd.
        change (nat_of subj) with s. change (init (Z.to_nat start)) with st0.
        pose proof (Zlength_nonneg junk). rewrite !Zlength_correct in *. lia.
      * destruct junk as [|j0 junk'].
        { exfalso. rewrite Zlength_nil in *. lia. }
        assert (Hsp : 0 <= Zlength l < cap)
          by (rewrite Zlength_cons in *; pose proof (Zlength_nonneg junk'); pose proof (Zlength_nonneg l); lia).
        forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
        rewrite Znth_map by lia. rewrite Eop. simpl.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map.
        forward. rewrite ?Znth_mid_map; rewrite upd_mid_map. simpl fst; simpl snd.
        replace (map entry_rep l ++ entry_rep (2, a, pos, 0) :: junk')
          with (map entry_rep (l ++ [(2, a, pos, 0)]) ++ junk')
          by (rewrite map_app, <- app_assoc; reflexivity).
        forward. forward. forward.
        assert (Hs' : step cs s st = Next (St (Z.to_nat (pc + 1)) (Z.to_nat pos) m (stkf (l ++ [(2, a, pos, 0)]))))
          by (rewrite Hstep, stkf_app1; replace (Z.to_nat (pc + 1)) with (S (Z.to_nat pc)) by lia;
              reflexivity).
        assert (Hf' : Forall (ent_ok start (Zlength subj) nregs) (l ++ [(2, a, pos, 0)])).
        { apply Forall_app. split; auto. constructor; [|constructor].
          unfold ent_ok, max_int. right; right. repeat split; lia. }
        assert (Hz' : Zlength (l ++ [(2, a, pos, 0)]) = Zlength l + 1)
          by (rewrite Zlength_app, Zlength_cons, Zlength_nil; reflexivity).
        unfold post1. Exists (pc + 1) pos (l ++ [(2, a, pos, 0)]) junk' m rv 0.
        rewrite Hz'. entailer!.
        unfold max_int in *. left. repeat split; auto; try lia; try (rewrite Zlength_cons in *; lia).
        apply derives_refl'. f_equal.
        all: first [ (rewrite map_app, <- app_assoc; reflexivity)
                   | (f_equal; rewrite ?Zlength_cons, ?Zlength_app, ?Zlength_nil; simpl; lia) ].
    + (* EMPTY_END *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      match goal with Hc : Forall (ent_ok _ _ _) l |- _ => rename Hc into Hfl end.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward. { entailer!. rewrite Znth_map by lia. rewrite Eop. simpl. auto. }
      rewrite Znth_map by lia. rewrite Eop. simpl.
      forward. forward. forward.
      (* the innermost EMPTY_START with id a, from the top (#9's empty_start) *)
      forward_loop (EX i : Z,
          PROP (0 <= i <= Zlength l;
                empty_start (Z.to_nat a) (stkf l) = empty_start (Z.to_nat a) (stkf (sublist 0 i l)))
          LOCAL (temp _i (Vint (Int.repr i)); temp _found (Vint (Int.repr 0));
                 temp _p0 (Vint (Int.repr 0)); temp _a (Vint (Int.repr a));
                 temp _failed (Vint (Int.repr 0)); temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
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
        break: (EX fd : Z, EX p : Z,
          PROP ((fd = 1 /\ empty_start (Z.to_nat a) (stkf l) = Some (Z.to_nat p)
                   /\ start <= p <= Zlength subj) \/
                (fd = 0 /\ empty_start (Z.to_nat a) (stkf l) = None))
          LOCAL (temp _found (Vint (Int.repr fd)); temp _p0 (Vint (Int.repr p));
                 temp _a (Vint (Int.repr a)); temp _failed (Vint (Int.repr 0)); temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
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
               data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p))%assert.
      { Exists (Zlength l). entailer!. rewrite sublist_same by lia. auto. }
      { Intros i.
        match goal with Hq : empty_start _ (stkf l) = _ |- _ => rename Hq into Hes end.
        forward_if.
        2: { forward. Exists 0 0. entailer!. right. split; auto.
             assert (i = 0) by lia. subst i. rewrite Hes, sublist_nil. reflexivity. }
        forward.
        assert (Hk : 0 <= i - 1 < Zlength l) by lia.
        assert (Hent : ent_ok start (Zlength subj) nregs (Znth (i - 1) l))
          by (apply Forall_ent_Znth; auto).
        destruct (Znth (i - 1) l) as [[[t ea] eb] ec] eqn:Ee.
        assert (Hsub : sublist 0 i l = sublist 0 (i - 1) l ++ [(t, ea, eb, ec)]).
        { rewrite <- Ee. replace i with (i - 1 + 1) at 1 by lia. apply sublist_snoc. lia. }
        rewrite sub_repr.
        forward.
        all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
        rewrite Znth_stk by lia. rewrite Ee. simpl.
        destruct Hent as [[-> [Hea Heb]] | [[-> [Hea [Heb Hec]]] | [-> [Hea Heb]]]].
        - forward_if. { absurd_case. }
          forward. Exists (i - 1). entailer!.
          rewrite Hes, Hsub, empty_start_snoc. reflexivity.
        - forward_if. { absurd_case. }
          forward. Exists (i - 1). entailer!.
          rewrite Hes, Hsub, empty_start_snoc. reflexivity.
        - forward_if; [|absurd_case].
          forward.
          all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
          rewrite Znth_stk by lia. rewrite Ee. simpl.
          unfold max_int in *.
          forward_if.
          + (* the same id: found *)
            forward.
            all: try solve [entailer!; rewrite ?Znth_stk by lia; rewrite ?Ee; simpl; auto].
            rewrite Znth_stk by lia. rewrite Ee. simpl.
            forward. forward.
            Exists 1 eb. entailer!. left. split; [reflexivity|]. split; [|lia].
            rewrite Hes, Hsub, empty_start_snoc. unfold ent_of. simpl.
            rewrite eqb_to_nat by lia. rewrite Z.eqb_refl. reflexivity.
          + (* another id: go on *)
            forward. Exists (i - 1). entailer!.
            rewrite Hes, Hsub, empty_start_snoc. unfold ent_of. simpl.
            rewrite eqb_to_nat by lia. destruct (Z.eqb_spec a ea); [subst; contradiction|].
            reflexivity. }
      Intros fd p.
      assert (Hpc2 : pc + 2 <= Int.max_signed) by rep_lia.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      * match goal with Hd : (fd = 1 /\ _) \/ _ |- _ => destruct Hd as [[-> [Hes1 Hp]] | [-> _]] end.
        2: { absurd_case. }
        forward_if.
        -- (* an empty iteration: skip the loop's jump *)
           forward.
           assert (Hs' : step cs s st = Next (St (Z.to_nat (pc + 2)) (Z.to_nat pos) m (stkf l))).
           { rewrite Hstep, Hes1, eqb_to_nat by lia. subst p. rewrite Z.eqb_refl.
             replace (Z.to_nat (pc + 2)) with (S (S (Z.to_nat pc))) by lia. reflexivity. }
           assert (Hpk2 : 0 <= pc + 2 <= max_int) by (unfold max_int; rep_lia).
           unfold post1. Exists (pc + 2) pos l junk m rv 0. entailer!.
           (left; split; [reflexivity|]; split; [exact Hs'|]; split; [exact Hfs|];
            split; [exact Hpk2|]; split; [assumption|]; split; [reflexivity|]; split; [assumption|];
            split; [assumption|]; split; assumption).
        -- forward.
           assert (Hs' : step cs s st = Next (St (Z.to_nat (pc + 1)) (Z.to_nat pos) m (stkf l))).
           { rewrite Hstep, Hes1, eqb_to_nat by lia. destruct (Z.eqb_spec p pos); [contradiction|].
             replace (Z.to_nat (pc + 1)) with (S (Z.to_nat pc)) by lia. reflexivity. }
           assert (Hpk1 : 0 <= pc + 1 <= max_int) by (unfold max_int; rep_lia).
           unfold post1. Exists (pc + 1) pos l junk m rv 0. entailer!.
           (left; split; [reflexivity|]; split; [exact Hs'|]; split; [exact Hfs|];
            split; [exact Hpk1|]; split; [assumption|]; split; [reflexivity|]; split; [assumption|];
            split; [assumption|]; split; assumption).
      * match goal with Hd : (fd = 1 /\ _) \/ _ |- _ => destruct Hd as [[-> _] | [-> Hes0]] end.
        { absurd_case. }
        forward.
        assert (Hs' : step cs s st = Next (St (Z.to_nat (pc + 1)) (Z.to_nat pos) m (stkf l))).
        { rewrite Hstep, Hes0. replace (Z.to_nat (pc + 1)) with (S (Z.to_nat pc)) by lia. reflexivity. }
        assert (Hpk1 : 0 <= pc + 1 <= max_int) by (unfold max_int; rep_lia).
           unfold post1. Exists (pc + 1) pos l junk m rv 0. entailer!.
        (left; split; [reflexivity|]; split; [exact Hs'|]; split; [exact Hfs|];
            split; [exact Hpk1|]; split; [assumption|]; split; [reflexivity|]; split; [assumption|];
            split; [assumption|]; split; assumption).
      * forward. apply ENTAIL_refl.
    + (* END *)
      pose proof (step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hstep.
      pose proof (fail_step_nth cs s (Z.to_nat pc) (Z.to_nat pos) m (stkf l) _ Hnth) as Hfs.
      fold st in Hstep, Hfs. cbv beta iota in Hstep, Hfs.
      match goal with Hc : caps_rel nregs rv m |- _ => rename Hc into Hcaps end.
      match goal with Hc : rv_ok (Zlength subj) rv |- _ => rename Hc into Hrok end.
      match goal with Hc : Zlength rv = 2 * nregs |- _ => rename Hc into Hrl end.
      forward_if (post1 shc code_p code shs strs_p pool subj_p subj start regs_p nregs stack_p cap lim
                    cs s st l junk m rv pc pos rt).
      all: try solve [prune_cases].
      forward.
      forward_while (EX i : Z, EX rv' : list Z,
        PROP (0 <= i <= nregs; end_inv nregs (Zlength subj) rv rv' i)
        LOCAL (temp _i (Vint (Int.repr i)); temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
                 temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt));
                 temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
                 temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
                 temp _start (Vint (Int.repr start)); temp _regs regs_p;
                 temp _nregs (Vint (Int.repr nregs)); temp _stack stack_p;
                 temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
        SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
               data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
               data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
               data_at Ews (tarray tint (2 * nregs)) (int_vals rv') regs_p;
               data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p))%assert.
      { Exists 0 rv. entailer!. apply end_inv_init; auto. }
      { entailer!. }
      { match goal with He : end_inv _ _ _ _ _ |- _ => rename He into Hei end.
        assert (Hl' : Zlength rv' = 2 * nregs) by (destruct Hei; auto).
        assert (Hok' : rv_ok (Zlength subj) rv') by (destruct Hei as [_ [? _]]; auto).
        forward.
        all: try solve [entailer!; rewrite ?Znth_int_vals by lia; auto].
        rewrite Znth_int_vals by lia.
        forward.
        all: try solve [entailer!; rewrite ?Znth_int_vals by lia; auto].
        rewrite Znth_int_vals by lia.
        assert (Hr0 : -1 <= Znth (2 * i) rv' <= Zlength subj) by (apply rv_Znth; auto; lia).
        assert (Hr1 : -1 <= Znth (2 * i + 1) rv' <= Zlength subj) by (apply rv_Znth; auto; lia).
        forward_if (PROP ()
          LOCAL (temp _e0 (Vint (Int.repr (Znth (2 * i + 1) rv')));
                 temp _s0 (Vint (Int.repr (Znth (2 * i) rv'))); temp _i (Vint (Int.repr i)); temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
                 temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt));
                 temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
                 temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
                 temp _start (Vint (Int.repr start)); temp _regs regs_p;
                 temp _nregs (Vint (Int.repr nregs)); temp _stack stack_p;
                 temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
          SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
               data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
               data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
               data_at Ews (tarray tint (2 * nregs)) (int_vals (norm1 rv' i (Znth (2 * i) rv'))) regs_p;
               data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p)).
        { forward. entailer!. unfold norm1.
          try match goal with Hx : context [Int.signed (Int.repr ?v)] |- _ =>
            rewrite (Int.signed_repr v) in Hx by rep_lia end.
          destruct (Z.ltb_spec (Znth (2 * i) rv') 0); [|lia].
          change (- (1)) with (-1). rewrite int_vals_upd. apply derives_refl. }
        { forward. entailer!. unfold norm1. try match goal with Hx : context [Int.signed (Int.repr ?v)] |- _ =>
            rewrite (Int.signed_repr v) in Hx by rep_lia end.
          destruct (Z.ltb_spec (Znth (2 * i) rv') 0); [lia|].
          apply derives_refl. }
        forward_if (PROP ()
          LOCAL (temp _e0 (Vint (Int.repr (Znth (2 * i + 1) rv')));
                 temp _s0 (Vint (Int.repr (Znth (2 * i) rv'))); temp _i (Vint (Int.repr i)); temp _pc (Vint (Int.repr pc)); temp _pos (Vint (Int.repr pos));
                 temp _sp (Vint (Int.repr (Zlength l))); temp _retries (Vint (Int.repr rt));
                 temp _code code_p; temp _ncode (Vint (Int.repr (Zlength code)));
                 temp _strs strs_p; temp _subject subj_p; temp _len (Vint (Int.repr (Zlength subj)));
                 temp _start (Vint (Int.repr start)); temp _regs regs_p;
                 temp _nregs (Vint (Int.repr nregs)); temp _stack stack_p;
                 temp _stack_cap (Vint (Int.repr cap)); temp _retry_limit (Vint (Int.repr lim)))
          SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
               data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
               data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
               data_at Ews (tarray tint (2 * nregs)) (int_vals (norm2 (norm1 rv' i (Znth (2 * i) rv')) i (Znth (2 * i + 1) rv'))) regs_p;
               data_at Ews (tarray t_entry cap) (map entry_rep l ++ junk) stack_p)).
        { forward. entailer!. unfold norm2. try match goal with Hx : context [Int.signed (Int.repr ?v)] |- _ =>
            rewrite (Int.signed_repr v) in Hx by rep_lia end.
          destruct (Z.ltb_spec (Znth (2 * i + 1) rv') 0); [|lia].
          change (- (1)) with (-1). rewrite int_vals_upd. apply derives_refl. }
        { forward. entailer!. unfold norm2. try match goal with Hx : context [Int.signed (Int.repr ?v)] |- _ =>
            rewrite (Int.signed_repr v) in Hx by rep_lia end.
          destruct (Z.ltb_spec (Znth (2 * i + 1) rv') 0); [lia|].
          apply derives_refl. }
        forward.
        Exists (i + 1, norm2 (norm1 rv' i (Znth (2 * i) rv')) i (Znth (2 * i + 1) rv')).
        simpl fst; simpl snd. entailer!.
        apply end_inv_step; auto; [lia | apply Zlength_nonneg]. }
      assert (i = nregs) by lia. subst i.
      match goal with He : end_inv _ _ _ _ _ |- _ => rename He into Hei end.
      destruct (end_inv_done nregs (Zlength subj) rv rv' ltac:(lia) Hei) as [Erb Enorm].
      assert (HP : vm_post cs (Z.to_nat nregs) (nat_of subj) (Z.to_nat start) (Z.to_nat lim)
                     (Z.to_nat cap) (pos - start) (read_back (Z.to_nat nregs) rv')).
      { rewrite Erb, <- (region_read_back nregs rv m (Zlength subj)) by auto.
        replace (pos - start) with (Z.of_nat (Z.to_nat pos) - Z.of_nat (Z.to_nat start)) by lia.
        exact (post_match_m cs (Z.to_nat nregs) s (Z.to_nat start) (Z.to_nat lim) (Z.to_nat cap)
                 j st (Z.to_nat pos) m Hex Hstep ltac:(lia)). }
      forward.
      Exists (pos - start) rv'. entailer!.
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
      forward.
      Exists (S j) pc' pos' l' junk' rt m' rv'. entailer!.
      split.
      * apply (exec_snoc _ _ _ _ _ _ Hex Hstep).
      * rewrite (retries_snoc _ _ _ _ _ Hex). fold st. rewrite Hfs. lia.
  - (* the loop never breaks *)
    first [ (go_lowerx; contradiction) | (Intros; contradiction) | (normalize; contradiction) ].
Qed.
