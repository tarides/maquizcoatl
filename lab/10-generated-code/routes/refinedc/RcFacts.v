(* Experiment #10, P2, RefinedC pilot: pure facts for the side conditions
   of vm_rc.c.  Builds on routes/vst/VmFacts.v (reused from the VST pilot,
   which ran first: recorded as an order bias). *)
From Stdlib Require Import List Arith ZArith Lia Bool.
Import ListNotations.
From S Require Import Syntax Vm Spec VmFacts.

Local Open Scope Z_scope.

Definition entry_ok (start len : Z) (e : Z * Z) : Prop :=
  0 <= fst e <= max_int /\ start <= snd e <= len.

(* the state reached after some number of steps, with its failure count *)
Definition Reach (cs : list instr) (s : list nat) (p : nat) (st : state) (rt : Z) : Prop :=
  exists j, exec j cs s (init p) = Some st /\ Z.of_nat (retries j cs s (init p)) = rt.

Definition St_of (pc pos : Z) (l : list (Z * Z)) : state :=
  St (Z.to_nat pc) (Z.to_nat pos) [] (stk_of l).

Lemma reach_init : forall cs s p, Reach cs s p (St_of 0 (Z.of_nat p) []) 0.
Proof. intros. exists 0%nat. unfold St_of. rewrite Nat2Z.id. split; reflexivity. Qed.

Lemma reach_go : forall cs s p st st' rt,
  Reach cs s p st rt -> step cs s st = Next st' -> fail_step cs s st = false -> Reach cs s p st' rt.
Proof.
  intros cs s p st st' rt [j [H1 H2]] H3 H4. exists (S j). split.
  - apply (exec_snoc _ _ _ _ _ _ H1 H3).
  - rewrite (retries_snoc _ _ _ _ _ H1), H4. lia.
Qed.

Lemma reach_fail : forall cs s p st st' rt,
  Reach cs s p st rt -> fail_step cs s st = true -> step cs s st = Next st' ->
  Reach cs s p st' (rt + 1).
Proof.
  intros cs s p st st' rt [j [H1 H2]] H3 H4. exists (S j). split.
  - apply (exec_snoc _ _ _ _ _ _ H1 H4).
  - rewrite (retries_snoc _ _ _ _ _ H1), H3. lia.
Qed.

(* ---- the instruction at pc ---- *)

Lemma decode_at : forall pool code cs pc c a b,
  decode pool code = Some cs -> Forall slice_instr cs ->
  nth_error code pc = Some (c, a, b) ->
  exists i, nth_error cs pc = Some i /\ decode_op pool (c, a, b) = Some i /\ slice_instr i.
Proof.
  intros pool code cs pc c a b H Hs Hn.
  assert (Hl : (pc < length code)%nat) by (apply nth_error_Some; congruence).
  destruct (decode_nth pool code cs pc H Hl) as [i [A [B C]]].
  rewrite Hn in A. injection A as A. rewrite <- A in B.
  exists i. split; [auto|]. split; [auto|].
  rewrite Forall_forall in Hs. apply Hs. eapply nth_error_In; eauto.
Qed.

Lemma decode_none : forall pool code cs pc,
  decode pool code = Some cs -> (length code <= pc)%nat -> nth_error cs pc = None.
Proof. intros. eapply decode_nth_none; eauto. Qed.

(* ---- one lemma per case, in the shape of the side conditions ---- *)

Section Cases.
Variables (pool : list Z) (code : list operation) (cs : list instr) (subj : list Z) (p : nat).
Hypothesis Hdec : decode pool code = Some cs.
Hypothesis Hsl : Forall slice_instr cs.
Let s := nat_of subj.

Lemma case_push : forall pc pos l rt a b,
  0 <= pc -> 0 <= pos -> nth_error code (Z.to_nat pc) = Some (1, a, b) ->
  Reach cs s p (St_of pc pos l) rt ->
  Reach cs s p (St_of (pc + 1) pos (l ++ [(a, pos)])) rt /\ 0 <= a <= max_int.
Proof.
  intros pc pos l rt a b Hpc Hpos Hn Hr.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[E _]|[[_ [-> Ha]]|[[E _]|[[E _]|[E _]]]]]; try discriminate.
  split; [|exact Ha].
  apply (reach_go _ _ _ _ _ _ Hr).
  - unfold St_of. rewrite (step_other _ _ _ _ _ _ Hi). rewrite stk_of_app1.
    unfold entry_of. simpl. do 2 f_equal. lia.
  - unfold St_of, fail_step. rewrite Hi. reflexivity.
Qed.

Lemma case_push_full : forall pc pos l rt a b n L K,
  0 <= pc -> 0 <= pos -> nth_error code (Z.to_nat pc) = Some (1, a, b) ->
  Reach cs s p (St_of pc pos l) rt -> (K <= length l)%nat ->
  vm_post cs n s p L K (-15) (region n []).
Proof.
  intros pc pos l rt a b n L K Hpc Hpos Hn [j [H1 H2]] HK.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[E _]|[[_ [-> Ha]]|[[E _]|[[E _]|[E _]]]]]; try discriminate.
  apply (post_stack _ _ _ _ _ _ _ (S j)).
  assert (Hst : step cs s (St_of pc pos l) =
                Next (St (S (Z.to_nat pc)) (Z.to_nat pos) [] (stk_of (l ++ [(a, pos)])))).
  { unfold St_of. rewrite (step_other _ _ _ _ _ _ Hi). rewrite stk_of_app1. reflexivity. }
  pose proof (depth_le_maxdepth _ _ _ _ _ (exec_snoc _ _ _ _ _ _ H1 Hst)) as Hd'.
  rewrite depth_stk_of, length_app in Hd'. simpl length in Hd'. lia.
Qed.

Lemma case_jump : forall pc pos l rt a b,
  nth_error code (Z.to_nat pc) = Some (2, a, b) ->
  Reach cs s p (St_of pc pos l) rt ->
  Reach cs s p (St_of a pos l) rt /\ 0 <= a <= max_int.
Proof.
  intros pc pos l rt a b Hn Hr.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[E _]|[[E _]|[[_ [-> Ha]]|[[E _]|[E _]]]]]; try discriminate.
  split; [|exact Ha].
  apply (reach_go _ _ _ _ _ _ Hr).
  - unfold St_of. rewrite (step_other _ _ _ _ _ _ Hi). reflexivity.
  - unfold St_of, fail_step. rewrite Hi. reflexivity.
Qed.

Lemma case_end : forall pc pos l rt a b n L K,
  nth_error code (Z.to_nat pc) = Some (9, a, b) ->
  Reach cs s p (St_of pc pos l) rt -> Z.of_nat p <= pos ->
  vm_post cs n s p L K (pos - Z.of_nat p) (region n []).
Proof.
  intros pc pos l rt a b n L K Hn [j [H1 H2]] Hp.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[E _]|[[E _]|[[E _]|[[E _]|[_ ->]]]]]; try discriminate.
  replace (pos - Z.of_nat p) with (Z.of_nat (Z.to_nat pos) - Z.of_nat p) by lia.
  apply (post_match _ _ _ _ _ _ j (St_of pc pos l)); auto.
  - unfold St_of. rewrite (step_other _ _ _ _ _ _ Hi). reflexivity.
  - lia.
Qed.

(* a failing step: FAIL, any other opcode of the slice decoded as IFail, or
   pc outside the code *)
Lemma case_fail_op : forall pc pos l a b c,
  nth_error code (Z.to_nat pc) = Some (c, a, b) -> c <> 0 -> c <> 1 -> c <> 2 -> c <> 9 ->
  fail_step cs s (St_of pc pos l) = true.
Proof.
  intros pc pos l a b c Hn H0 H1 H2 H9.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[E _]|[[E _]|[[E _]|[[_ ->]|[E _]]]]]; try contradiction.
  unfold St_of, fail_step. rewrite Hi. reflexivity.
Qed.

Lemma case_out : forall pc pos l,
  (length code <= Z.to_nat pc)%nat -> fail_step cs s (St_of pc pos l) = true.
Proof.
  intros. unfold St_of, fail_step. rewrite (decode_none _ _ _ _ Hdec H). reflexivity.
Qed.

(* the string case: the operands, and the step for a match or a mismatch *)
Lemma case_str_ops : forall pc a b,
  nth_error code (Z.to_nat pc) = Some (0, a, b) ->
  0 <= a <= max_int /\ 0 <= b <= max_int /\ a + b <= Z.of_nat (length pool).
Proof.
  intros pc a b Hn.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[_ [_ [Ha [Hb Hab]]]]|[[E _]|[[E _]|[[E _]|[E _]]]]]; try discriminate.
  rewrite Zlength_correct in Hab. auto.
Qed.

Lemma case_str_ok : forall pc pos l rt a b,
  0 <= pc -> 0 <= pos <= Z.of_nat (length subj) -> bytes_ok pool -> bytes_ok subj ->
  nth_error code (Z.to_nat pc) = Some (0, a, b) ->
  b <= Z.of_nat (length subj) - pos ->
  (forall m, 0 <= m < b -> nth (Z.to_nat (pos + m)) subj 0 = nth (Z.to_nat (a + m)) pool 0) ->
  Reach cs s p (St_of pc pos l) rt ->
  Reach cs s p (St_of (pc + 1) (pos + b) l) rt.
Proof.
  intros pc pos l rt a b Hpc Hpos Hp Hs' Hn Hfit Hall Hr.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[_ [-> [Ha [Hb Hab]]]]|[[E _]|[[E _]|[[E _]|[E _]]]]]; try discriminate.
  rewrite Zlength_correct in Hab.
  assert (Hpre : is_prefix (nat_of (slice pool a b)) (skipn (Z.to_nat pos) s) = true)
    by (apply (proj2 (str_match_iff pool subj a b pos Hp Hs' ltac:(lia) ltac:(lia) Hab Hpos)); auto).
  destruct (step_str cs s (Z.to_nat pc) (Z.to_nat pos) (stk_of l) _ Hi) as [Hstep Hfs].
  rewrite Hpre in Hstep, Hfs.
  apply (reach_go _ _ _ _ _ _ Hr).
  - unfold St_of. rewrite Hstep. rewrite length_slice by (rewrite ?Zlength_correct; lia).
    do 2 f_equal; lia.
  - exact Hfs.
Qed.

Lemma case_str_short : forall pc pos l a b,
  0 <= pos <= Z.of_nat (length subj) -> bytes_ok pool -> bytes_ok subj ->
  nth_error code (Z.to_nat pc) = Some (0, a, b) ->
  Z.of_nat (length subj) - pos < b ->
  fail_step cs s (St_of pc pos l) = true.
Proof.
  intros pc pos l a b Hpos Hp Hs' Hn Hshort.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[_ [-> [Ha [Hb Hab]]]]|[[E _]|[[E _]|[[E _]|[E _]]]]]; try discriminate.
  rewrite Zlength_correct in Hab.
  destruct (step_str cs s (Z.to_nat pc) (Z.to_nat pos) (stk_of l) _ Hi) as [_ Hfs].
  unfold St_of. rewrite Hfs. destruct (is_prefix _ _) eqn:Ep; [|reflexivity].
  apply (proj1 (str_match_iff pool subj a b pos Hp Hs' ltac:(lia) ltac:(lia) Hab Hpos)) in Ep. lia.
Qed.

Lemma case_str_diff : forall pc pos l a b m,
  0 <= pos <= Z.of_nat (length subj) -> bytes_ok pool -> bytes_ok subj ->
  nth_error code (Z.to_nat pc) = Some (0, a, b) ->
  0 <= m < b -> nth (Z.to_nat (pos + m)) subj 0 <> nth (Z.to_nat (a + m)) pool 0 ->
  fail_step cs s (St_of pc pos l) = true.
Proof.
  intros pc pos l a b m Hpos Hp Hs' Hn Hm Hne.
  destruct (decode_at _ _ _ _ _ _ _ Hdec Hsl Hn) as [i [Hi [Hd Hs]]].
  destruct (decode_slice_cases _ _ _ _ _ Hd Hs) as
    [[_ [-> [Ha [Hb Hab]]]]|[[E _]|[[E _]|[[E _]|[E _]]]]]; try discriminate.
  rewrite Zlength_correct in Hab.
  destruct (step_str cs s (Z.to_nat pc) (Z.to_nat pos) (stk_of l) _ Hi) as [_ Hfs].
  unfold St_of. rewrite Hfs. destruct (is_prefix _ _) eqn:Ep; [|reflexivity].
  apply (proj1 (str_match_iff pool subj a b pos Hp Hs' ltac:(lia) ltac:(lia) Hab Hpos)) in Ep.
  destruct Ep as [_ Ep]. exfalso. apply Hne. apply Ep. lia.
Qed.

(* the failure path: retry limit, no alternative left, pop *)
Lemma fail_retry : forall st rt n L K,
  Reach cs s p st rt -> fail_step cs s st = true -> Z.of_nat L <= rt + 1 ->
  vm_post cs n s p L K (-17) (region n []).
Proof.
  intros st rt n L K [j [H1 H2]] Hf HL.
  apply (post_retry _ _ _ _ _ _ _ (S j)).
  rewrite (retries_snoc _ _ _ _ _ H1), Hf. lia.
Qed.

Lemma fail_nomatch : forall pc pos rt n L K,
  Reach cs s p (St_of pc pos []) rt -> fail_step cs s (St_of pc pos []) = true ->
  vm_post cs n s p L K (-1) (region n []).
Proof.
  intros pc pos rt n L K [j [H1 H2]] Hf.
  apply (post_nomatch _ _ _ _ _ _ _ j (St_of pc pos [])); auto.
  unfold St_of in *. rewrite (fail_step_step _ _ _ _ _ _ Hf). reflexivity.
Qed.

Lemma fail_pop : forall pc pos l e rt,
  Reach cs s p (St_of pc pos (l ++ [e])) rt -> fail_step cs s (St_of pc pos (l ++ [e])) = true ->
  0 <= fst e -> 0 <= snd e ->
  Reach cs s p (St_of (fst e) (snd e) l) (rt + 1).
Proof.
  intros pc pos l e rt Hr Hf H1 H2.
  apply (reach_fail _ _ _ _ _ _ Hr Hf).
  unfold St_of in *. rewrite (fail_step_step _ _ _ _ _ _ Hf). unfold fail.
  rewrite pop_stk_of_snoc. reflexivity.
Qed.

End Cases.

(* ---- goal-directed forms for the side-condition tactic of vm_rc.c ---- *)

Lemma reach_init' : forall cs s start, Reach cs s (Z.to_nat start) (St_of 0 start []) 0.
Proof. intros. exists 0%nat. split; reflexivity. Qed.

Lemma op_facts : forall pool code cs n c a b,
  decode pool code = Some cs -> Forall slice_instr cs -> nth_error code n = Some (c, a, b) ->
  (c = 0 /\ 0 <= a <= max_int /\ 0 <= b <= max_int /\ a + b <= Z.of_nat (length pool)) \/
  (c = 1 /\ 0 <= a <= max_int) \/ (c = 2 /\ 0 <= a <= max_int) \/ c = 3 \/ c = 9.
Proof.
  intros pool code cs n c a b Hd Hs Hn.
  destruct (decode_at _ _ _ _ _ _ _ Hd Hs Hn) as [i [_ [Hi Hsi]]].
  destruct (decode_slice_cases _ _ _ _ _ Hi Hsi) as
    [[E [_ [Ha [Hb Hab]]]]|[[E [_ Ha]]|[[E [_ Ha]]|[[E _]|[E _]]]]].
  - rewrite Zlength_correct in Hab. lia.
  - lia.
  - lia.
  - lia.
  - lia.
Qed.

Lemma entry_facts : forall st len l n a b,
  Forall (entry_ok st len) l -> nth_error l n = Some (a, b) -> 0 <= a <= max_int /\ st <= b <= len.
Proof.
  intros st len l n a b H Hn. rewrite Forall_forall in H.
  apply (H (a, b)). eapply nth_error_In; eauto.
Qed.

Lemma last_split : forall {A} (l : list A) x,
  nth_error l (length l - 1) = Some x -> l = firstn (length l - 1) l ++ [x].
Proof.
  intros A l x. induction l as [|y l' _] using rev_ind; intros H.
  - discriminate.
  - rewrite length_app in *. simpl in *.
    replace (length l' + 1 - 1)%nat with (length l') in * by lia.
    rewrite nth_error_app2 in H by lia. rewrite Nat.sub_diag in H. simpl in H.
    injection H as ->. rewrite firstn_app, Nat.sub_diag, firstn_all. simpl.
    rewrite app_nil_r. reflexivity.
Qed.

Lemma g_pop : forall cs subj p pc pos l rt a b,
  Reach cs (nat_of subj) p (St_of pc pos l) rt -> fail_step cs (nat_of subj) (St_of pc pos l) = true ->
  nth_error l (length l - 1) = Some (a, b) -> 0 <= a -> 0 <= b ->
  Reach cs (nat_of subj) p (St_of a b (firstn (length l - 1) l)) (rt + 1).
Proof.
  intros cs subj p pc pos l rt a b Hr Hf Hn Ha Hb.
  pose proof (last_split l _ Hn) as E. rewrite E in Hr, Hf.
  exact (fail_pop cs subj p pc pos _ (a, b) rt Hr Hf Ha Hb).
Qed.

Lemma g_push : forall pool code cs subj p pc pos l rt a b,
  decode pool code = Some cs -> Forall slice_instr cs ->
  nth_error code (Z.to_nat pc) = Some (1, a, b) ->
  Reach cs (nat_of subj) p (St_of pc pos l) rt -> 0 <= pc -> 0 <= pos ->
  Reach cs (nat_of subj) p (St_of (pc + 1) pos (l ++ [(a, pos)])) rt.
Proof. intros. eapply case_push; eauto. Qed.

Lemma g_jump : forall pool code cs subj p pc pos l rt a b,
  decode pool code = Some cs -> Forall slice_instr cs ->
  nth_error code (Z.to_nat pc) = Some (2, a, b) ->
  Reach cs (nat_of subj) p (St_of pc pos l) rt ->
  Reach cs (nat_of subj) p (St_of a pos l) rt.
Proof. intros. eapply case_jump; eauto. Qed.

Lemma g_str_ok : forall pool code cs subj p pc pos l rt a b i,
  (forall m, 0 <= m < i -> nth (Z.to_nat (pos + m)) subj 0 = nth (Z.to_nat (a + m)) pool 0) ->
  decode pool code = Some cs -> Forall slice_instr cs -> bytes_ok pool -> bytes_ok subj ->
  nth_error code (Z.to_nat pc) = Some (0, a, b) ->
  Reach cs (nat_of subj) p (St_of pc pos l) rt ->
  0 <= pc -> 0 <= pos <= Z.of_nat (length subj) -> b <= Z.of_nat (length subj) - pos -> b <= i ->
  Reach cs (nat_of subj) p (St_of (pc + 1) (pos + b) l) rt.
Proof.
  intros pool code cs subj p pc pos l rt a b i Hall Hd Hs Hp Hs' Hn Hr Hpc Hpos Hfit Hi.
  eapply (case_str_ok pool code cs subj p Hd Hs); eauto.
  intros m Hm. apply Hall. lia.
Qed.

Lemma g_str_diff : forall pool code cs subj pc pos l a b m y y0,
  decode pool code = Some cs -> Forall slice_instr cs -> bytes_ok pool -> bytes_ok subj ->
  nth_error code (Z.to_nat pc) = Some (0, a, b) ->
  nth_error subj (Z.to_nat (pos + m)) = Some y -> nth_error pool (Z.to_nat (a + m)) = Some y0 ->
  y <> y0 -> 0 <= pos <= Z.of_nat (length subj) -> 0 <= m < b ->
  fail_step cs (nat_of subj) (St_of pc pos l) = true.
Proof.
  intros pool code cs subj pc pos l a b m y y0 Hd Hs Hp Hs' Hn Hy Hy0 Hne Hpos Hm.
  eapply (case_str_diff pool code cs subj Hd Hs); eauto.
  rewrite (nth_error_nth _ _ _ Hy), (nth_error_nth _ _ _ Hy0). exact Hne.
Qed.

Lemma g_nth_step : forall (subj pool : list Z) p a i m y y0,
  (forall m, 0 <= m < i -> nth (Z.to_nat (p + m)) subj 0 = nth (Z.to_nat (a + m)) pool 0) ->
  nth_error subj (Z.to_nat (p + i)) = Some y -> nth_error pool (Z.to_nat (a + i)) = Some y0 ->
  y = y0 -> 0 <= m < i + 1 ->
  nth (Z.to_nat (p + m)) subj 0 = nth (Z.to_nat (a + m)) pool 0.
Proof.
  intros subj pool p a i m y y0 Hall Hy Hy0 E Hm.
  destruct (Z.eq_dec m i) as [->|N].
  - rewrite (nth_error_nth _ _ _ Hy), (nth_error_nth _ _ _ Hy0). exact E.
  - apply Hall. lia.
Qed.

Lemma g_end : forall pool code cs subj start pc pos l rt a b n L K,
  decode pool code = Some cs -> Forall slice_instr cs ->
  nth_error code (Z.to_nat pc) = Some (9, a, b) ->
  Reach cs (nat_of subj) (Z.to_nat start) (St_of pc pos l) rt -> 0 <= start <= pos ->
  vm_post cs n (nat_of subj) (Z.to_nat start) L K (pos - start) (region n []).
Proof.
  intros. replace (pos - start) with (pos - Z.of_nat (Z.to_nat start)) by lia.
  eapply case_end; eauto. lia.
Qed.

Lemma g_nomatch : forall cs subj p pc pos l rt n L K,
  l = [] -> Reach cs (nat_of subj) p (St_of pc pos l) rt -> fail_step cs (nat_of subj) (St_of pc pos l) = true ->
  vm_post cs n (nat_of subj) p L K (-1) (region n []).
Proof. intros. subst. eapply fail_nomatch; eauto. Qed.

Lemma max_int_val : max_int = 2147483647.
Proof. reflexivity. Qed.

Lemma g_push_full : forall pool code cs subj p pc pos l rt a b n L K,
  nth_error code (Z.to_nat pc) = Some (1, a, b) -> Reach cs (nat_of subj) p (St_of pc pos l) rt ->
  decode pool code = Some cs -> Forall slice_instr cs -> 0 <= pc -> 0 <= pos -> (K <= length l)%nat ->
  vm_post cs n (nat_of subj) p L K (-15) (region n []).
Proof.
  intros pool code cs subj p pc pos l rt a b n L K Hn Hr Hd Hs Hpc Hpos HK.
  exact (case_push_full pool code cs subj p Hd Hs pc pos l rt a b n L K Hpc Hpos Hn Hr HK).
Qed.
