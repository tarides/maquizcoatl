(* Experiment #10, P2, VST pilot: pure facts about experiment #9's VM
   and vm/rocq/Spec.v used by verif_vm.v.  No VST here. *)
From Stdlib Require Import List Arith ZArith Lia Bool.
Import ListNotations.
From S Require Import Syntax Vm Spec.

(* ---- the run, step by step ---- *)

Fixpoint exec (j : nat) (cs : list instr) (s : list nat) (st : state) : option state :=
  match j with
  | O => Some st
  | S j' => match step cs s st with
            | Next st' => exec j' cs s st'
            | Halt _ => None
            end
  end.

Lemma exec_snoc : forall j cs s st0 st st',
  exec j cs s st0 = Some st -> step cs s st = Next st' -> exec (S j) cs s st0 = Some st'.
Proof.
  induction j; intros cs s st0 st st' H1 H2.
  - simpl in H1. inversion H1; subst. simpl. rewrite H2. reflexivity.
  - simpl in H1. destruct (step cs s st0) as [st1|r1] eqn:E; [|discriminate].
    simpl. rewrite E. exact (IHj cs s st1 st st' H1 H2).
Qed.

Lemma exec_halt_run : forall j cs s st0 st r,
  exec j cs s st0 = Some st -> step cs s st = Halt r -> run (S j) cs s st0 = Some r.
Proof.
  induction j; intros cs s st0 st r H1 H2.
  - simpl in H1. inversion H1; subst. simpl. rewrite H2. reflexivity.
  - simpl in H1. destruct (step cs s st0) as [st1|r1] eqn:E; [|discriminate].
    change (run (S (S j)) cs s st0) with
      (match step cs s st0 with Next st' => run (S j) cs s st' | Halt r => Some r end).
    rewrite E. exact (IHj cs s st1 st r H1 H2).
Qed.

Lemma retries_snoc : forall j cs s st0 st,
  exec j cs s st0 = Some st ->
  retries (S j) cs s st0 = (retries j cs s st0 + (if fail_step cs s st then 1 else 0))%nat.
Proof.
  induction j; intros cs s st0 st H.
  - simpl in H. inversion H; subst. simpl.
    destruct (step cs s st); simpl; lia.
  - simpl in H. destruct (step cs s st0) as [st1|r] eqn:E; [|discriminate].
    change (retries (S (S j)) cs s st0) with
      ((if fail_step cs s st0 then 1 else 0) +
       match step cs s st0 with Next st' => retries (S j) cs s st' | Halt _ => 0 end)%nat.
    change (retries (S j) cs s st0) with
      ((if fail_step cs s st0 then 1 else 0) +
       match step cs s st0 with Next st' => retries j cs s st' | Halt _ => 0 end)%nat.
    rewrite E. rewrite (IHj cs s st1 st H). lia.
Qed.

Lemma depth_le_maxdepth : forall j cs s st0 st,
  exec j cs s st0 = Some st -> (depth st <= maxdepth j cs s st0)%nat.
Proof.
  induction j; intros cs s st0 st H.
  - simpl in H. inversion H; subst. simpl. lia.
  - simpl in H. destruct (step cs s st0) as [st1|r] eqn:E; [|discriminate].
    simpl. rewrite E. specialize (IHj cs s st1 st H). lia.
Qed.

(* ---- the C stack as #9's stack ---- *)

Definition entry_of (e : Z * Z) : entry := EAlt (Z.to_nat (fst e)) (Z.to_nat (snd e)).

(* stack[0] is the bottom: the list is read in reverse, above EFinish *)
Definition stk_of (l : list (Z * Z)) : list entry := rev (map entry_of l) ++ [EFinish].

Lemma stk_of_app1 : forall l e, stk_of (l ++ [e]) = entry_of e :: stk_of l.
Proof. intros. unfold stk_of. rewrite map_app, rev_app_distr. reflexivity. Qed.

Lemma stk_of_nil : stk_of [] = [EFinish].
Proof. reflexivity. Qed.

Lemma depth_stk_of : forall pc pos m l, depth (St pc pos m (stk_of l)) = length l.
Proof.
  intros. unfold depth, stk_of. rewrite length_app, length_rev, length_map. simpl. lia.
Qed.

Lemma pop_stk_of_nil : forall m, pop (stk_of []) m = None.
Proof. reflexivity. Qed.

Lemma pop_stk_of_snoc : forall l e m,
  pop (stk_of (l ++ [e])) m = Some (St (Z.to_nat (fst e)) (Z.to_nat (snd e)) m (stk_of l)).
Proof. intros. rewrite stk_of_app1. reflexivity. Qed.

(* ---- decode ---- *)

Lemma decode_length : forall pool code cs,
  decode pool code = Some cs -> length cs = length code.
Proof.
  induction code; intros cs H; simpl in H.
  - inversion H. reflexivity.
  - destruct (decode_op pool a) eqn:E1; [|discriminate].
    destruct (decode pool code) eqn:E2; [|discriminate].
    inversion H; subst. simpl. f_equal. apply IHcode. reflexivity.
Qed.

Lemma decode_nth : forall pool code cs n,
  decode pool code = Some cs -> (n < length code)%nat ->
  exists i, nth_error code n = Some (nth n code (0,0,0)%Z) /\
            decode_op pool (nth n code (0,0,0)%Z) = Some i /\ nth_error cs n = Some i.
Proof.
  induction code; intros cs n H Hn; simpl in *. lia.
  destruct (decode_op pool a) eqn:E1; [|discriminate].
  destruct (decode pool code) eqn:E2; [|discriminate].
  inversion H; subst.
  destruct n.
  - exists i. simpl. auto.
  - destruct (IHcode l n eq_refl ltac:(lia)) as [i' [A [B C]]].
    exists i'. simpl. auto.
Qed.

Lemma decode_nth_none : forall pool code cs n,
  decode pool code = Some cs -> (length code <= n)%nat -> nth_error cs n = None.
Proof.
  intros. apply nth_error_None. rewrite (decode_length _ _ _ H). auto.
Qed.

(* ---- is_prefix ---- *)

Lemma is_prefix_true : forall l s,
  is_prefix l s = true <->
  ((length l <= length s)%nat /\ forall k, (k < length l)%nat -> nth k l 0%nat = nth k s 0%nat).
Proof.
  induction l as [|x l IH]; intros s; simpl.
  - split; intros; [split; [lia | intros; lia] | reflexivity].
  - destruct s as [|y s]; simpl.
    + split; [discriminate | intros [H _]; lia].
    + rewrite andb_true_iff, Nat.eqb_eq, IH. split.
      * intros [-> [H1 H2]]. split; [lia|]. intros [|k] Hk; simpl; auto. apply H2. lia.
      * intros [H1 H2]. split; [apply (H2 0%nat); lia|]. split; [lia|].
        intros k Hk. apply (H2 (S k)). lia.
Qed.

Local Open Scope Z_scope.

Lemma nth_nat_of : forall (l : list Z) (k : nat), nth k (nat_of l) 0%nat = Z.to_nat (nth k l 0).
Proof.
  induction l; intros [|k]; simpl; auto.
Qed.

Lemma length_nat_of : forall l, length (nat_of l) = length l.
Proof. intros. unfold nat_of. apply length_map. Qed.

Lemma nat_of_skipn : forall n l, skipn n (nat_of l) = nat_of (skipn n l).
Proof. intros. unfold nat_of. apply skipn_map. Qed.

Lemma byte_inj : forall x y, 0 <= x <= 255 -> 0 <= y <= 255 -> Z.to_nat x = Z.to_nat y -> x = y.
Proof. intros. lia. Qed.

(* A string instruction of the pool against the subject at pos. *)
Lemma str_match_iff : forall (pool subj : list Z) a b pos,
  bytes_ok pool -> bytes_ok subj ->
  0 <= a -> 0 <= b -> a + b <= Z.of_nat (length pool) ->
  0 <= pos <= Z.of_nat (length subj) ->
  is_prefix (nat_of (slice pool a b)) (skipn (Z.to_nat pos) (nat_of subj)) = true <->
  (b <= Z.of_nat (length subj) - pos /\
   forall k, 0 <= k < b -> nth (Z.to_nat (pos + k)) subj 0 = nth (Z.to_nat (a + k)) pool 0).
Proof.
  intros pool subj a b pos Hp Hs Ha Hb Hab Hpos.
  rewrite is_prefix_true, nat_of_skipn, !length_nat_of.
  unfold slice. rewrite length_firstn, length_skipn, length_skipn.
  split.
  - intros [H1 H2]. split; [lia|].
    intros k Hk. specialize (H2 (Z.to_nat k) ltac:(lia)).
    rewrite nth_nat_of, nth_nat_of, nth_firstn, nth_skipn, nth_skipn in H2.
    destruct (Nat.ltb (Z.to_nat k) (Z.to_nat b)) eqn:Ek; [|apply Nat.ltb_ge in Ek; lia].
    apply byte_inj.
    + unfold bytes_ok in Hs. rewrite Forall_forall in Hs.
      destruct (Nat.lt_ge_cases (Z.to_nat (pos + k)) (length subj)) as [L|L].
      * apply Hs. apply nth_In. auto.
      * rewrite nth_overflow by auto. lia.
    + unfold bytes_ok in Hp. rewrite Forall_forall in Hp.
      destruct (Nat.lt_ge_cases (Z.to_nat (a + k)) (length pool)) as [L|L].
      * apply Hp. apply nth_In. auto.
      * rewrite nth_overflow by auto. lia.
    + replace (Z.to_nat (pos + k)) with (Z.to_nat pos + Z.to_nat k)%nat by lia.
      replace (Z.to_nat (a + k)) with (Z.to_nat a + Z.to_nat k)%nat by lia.
      symmetry. exact H2.
  - intros [H1 H2]. split; [lia|].
    intros k Hk. rewrite nth_nat_of, nth_nat_of, nth_firstn, nth_skipn, nth_skipn.
    destruct (Nat.ltb k (Z.to_nat b)) eqn:Ek; [|apply Nat.ltb_ge in Ek; lia].
    specialize (H2 (Z.of_nat k) ltac:(lia)).
    replace (Z.to_nat (pos + Z.of_nat k)) with (Z.to_nat pos + k)%nat in H2 by lia.
    replace (Z.to_nat (a + Z.of_nat k)) with (Z.to_nat a + k)%nat in H2 by lia.
    rewrite H2. reflexivity.
Qed.

(* ---- decoding a slice operation ---- *)

Lemma decode_slice_cases : forall pool c a b i,
  decode_op pool (c, a, b) = Some i -> slice_instr i ->
  (c = 0 /\ i = IStr (nat_of (slice pool a b)) /\ 0 <= a <= max_int /\ 0 <= b <= max_int
     /\ a + b <= Zlength pool) \/
  (c = 1 /\ i = IPush (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 2 /\ i = IJump (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 3 /\ i = IFail) \/
  (c = 9 /\ i = IEnd).
Proof.
  intros pool c a b i H Hs. revert H.
  unfold decode_op, in_range, op_str, op_push, op_jump, op_fail, op_memstart, op_memstartpush,
    op_memend, op_emptystart, op_emptyend, op_end.
  destruct (Z.eqb_spec c 0) as [->|N0].
  { intro H. left. destruct (0 <=? a) eqn:A1, (a <=? max_int) eqn:A2, (0 <=? b) eqn:B1,
      (b <=? max_int) eqn:B2, (a + b <=? Zlength pool) eqn:AB; simpl in H; try discriminate.
    inversion H; subst. rewrite !Z.leb_le in *. repeat split; try reflexivity; lia. }
  destruct (Z.eqb_spec c 1) as [->|N1].
  { intro H. right; left. destruct (0 <=? a) eqn:A1, (a <=? max_int) eqn:A2; simpl in H; try discriminate.
    inversion H; subst. rewrite !Z.leb_le in *. repeat split; try reflexivity; lia. }
  destruct (Z.eqb_spec c 2) as [->|N2].
  { intro H. right; right; left. destruct (0 <=? a) eqn:A1, (a <=? max_int) eqn:A2; simpl in H; try discriminate.
    inversion H; subst. rewrite !Z.leb_le in *. repeat split; try reflexivity; lia. }
  destruct (Z.eqb_spec c 3) as [->|N3].
  { intro H. right; right; right; left. inversion H; subst. repeat split; reflexivity. }
  destruct (Z.eqb_spec c 4) as [->|N4].
  { intro H. destruct ((0 <=? a) && (a <=? max_int)); inversion H; subst; contradiction. }
  destruct (Z.eqb_spec c 5) as [->|N5].
  { intro H. destruct ((0 <=? a) && (a <=? max_int)); inversion H; subst; contradiction. }
  destruct (Z.eqb_spec c 6) as [->|N6].
  { intro H. destruct ((0 <=? a) && (a <=? max_int)); inversion H; subst; contradiction. }
  destruct (Z.eqb_spec c 7) as [->|N7].
  { intro H. destruct ((0 <=? a) && (a <=? max_int)); inversion H; subst; contradiction. }
  destruct (Z.eqb_spec c 8) as [->|N8].
  { intro H. destruct ((0 <=? a) && (a <=? max_int)); inversion H; subst; contradiction. }
  destruct (Z.eqb_spec c 9) as [->|N9].
  { intro H. right; right; right; right. inversion H; subst. repeat split; reflexivity. }
  discriminate.
Qed.

Lemma length_slice : forall pool a b,
  0 <= a -> 0 <= b -> a + b <= Zlength pool -> length (nat_of (slice pool a b)) = Z.to_nat b.
Proof.
  intros. rewrite length_nat_of. unfold slice. rewrite length_firstn, length_skipn.
  rewrite Zlength_correct in H1. lia.
Qed.

(* ---- the shape of one step, from a state with no captures ---- *)

Lemma step_str : forall cs s pc pos stk l,
  nth_error cs pc = Some (IStr l) ->
  step cs s (St pc pos [] stk) =
    (if is_prefix l (skipn pos s) then Next (St (S pc) (pos + length l) [] stk) else fail stk []) /\
  fail_step cs s (St pc pos [] stk) = negb (is_prefix l (skipn pos s)).
Proof. intros. simpl. rewrite H. auto. Qed.

Lemma step_other : forall cs s pc pos stk i,
  nth_error cs pc = Some i ->
  step cs s (St pc pos [] stk) =
    match i with
    | IStr l => if is_prefix l (skipn pos s) then Next (St (S pc) (pos + length l) [] stk) else fail stk []
    | IPush a => Next (St (S pc) pos [] (EAlt a pos :: stk))
    | IJump a => Next (St a pos [] stk)
    | IFail => fail stk []
    | IEnd => Halt (Some (pos, []))
    | _ => step cs s (St pc pos [] stk)
    end.
Proof. intros. destruct i; simpl; rewrite H; auto. Qed.

(* ---- vm_post for each kind of return value ---- *)

Lemma vm_run : forall f cs n s p,
  vm f cs n s p = match run f cs s (init p) with
                  | None => OutOfFuel | Some None => NoMatch | Some (Some (e, m)) => Match e (region n m) end.
Proof. reflexivity. Qed.

Lemma post_retry : forall cs n s p L K regs f,
  (L <= retries f cs s (init p))%nat -> vm_post cs n s p L K (-17) regs.
Proof.
  intros. unfold vm_post.
  split; [intros; lia|]. split; [intros; discriminate|].
  split; [intros _; exists f; auto|]. split; [intros; discriminate|].
  right; right; left; reflexivity.
Qed.

Lemma post_stack : forall cs n s p L K regs f,
  (K < maxdepth f cs s (init p))%nat -> vm_post cs n s p L K (-15) regs.
Proof.
  intros. unfold vm_post.
  split; [intros; lia|]. split; [intros; discriminate|].
  split; [intros; discriminate|]. split; [intros _; exists f; auto|].
  right; left; reflexivity.
Qed.

Lemma post_nomatch : forall cs n s p L K regs j st,
  exec j cs s (init p) = Some st -> step cs s st = Halt None -> vm_post cs n s p L K (-1) regs.
Proof.
  intros. unfold vm_post.
  split; [intros; lia|].
  split; [intros _; exists (S j); rewrite vm_run, (exec_halt_run _ _ _ _ _ _ H H0); reflexivity|].
  split; [intros; discriminate|]. split; [intros; discriminate|].
  left; reflexivity.
Qed.

Lemma post_match : forall cs n s p L K j st pos,
  exec j cs s (init p) = Some st -> step cs s st = Halt (Some (pos, [])) -> (p <= pos)%nat ->
  vm_post cs n s p L K (Z.of_nat pos - Z.of_nat p) (region n []).
Proof.
  intros. unfold vm_post.
  split; [intros _; exists (S j); rewrite vm_run, (exec_halt_run _ _ _ _ _ _ H H0); f_equal; lia|].
  split; [intros; lia|]. split; [intros; lia|]. split; [intros; lia|].
  right; right; right; lia.
Qed.

Lemma fail_step_step : forall cs s pc pos m stk,
  fail_step cs s (St pc pos m stk) = true -> step cs s (St pc pos m stk) = fail stk m.
Proof.
  intros cs s pc pos m stk H. unfold fail_step in H. simpl.
  destruct (nth_error cs pc) as [i|]; [|reflexivity].
  destruct i; try discriminate; try reflexivity.
  destruct (is_prefix l (skipn pos s)); [discriminate|reflexivity].
Qed.

Lemma Znth_nth0 : forall (l : list Z) i, 0 <= i ->
  (if Z_lt_dec i 0 then 0 else nth (Z.to_nat i) l 0) = nth (Z.to_nat i) l 0.
Proof. intros. destruct (Z_lt_dec i 0); [lia|reflexivity]. Qed.
