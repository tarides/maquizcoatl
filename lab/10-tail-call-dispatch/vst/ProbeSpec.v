(* Issue #46, stage 1: the probe's pure specification
   (plans/10-tail-call-dispatch.md, step 4).

   An operation is (opcode, a): opcode 0 is STEP a (acc + a, then pc + 1),
   opcode 1 is JUMP a (pc = a).  run_spec spends one unit of fuel per
   operation and returns acc when the fuel is spent, as the C handlers do. *)
Require Import VST.floyd.functional_base.
Import ListNotations.
Local Open Scope Z.

Definition operation := (Z * Z)%type.

Fixpoint run_spec (code : list operation) (pc acc : Z) (fuel : nat) : Z :=
  match fuel with
  | O => acc
  | S f =>
    let '(o, a) := Znth pc code in
    if Z.eq_dec o 0 then run_spec code (pc + 1) (acc + a) f
    else run_spec code a acc f
  end.

(* The probe's precondition on the code (issue #43 describes the same kind
   of precondition for the production VM): opcodes 0 or 1, arguments that
   fit an int, jump targets in range, and no STEP in the last slot, since
   the dispatch reads code[pc + 1] without a bounds check. *)
Definition op_ok (n : Z) (o : operation) : Prop :=
  Int.min_signed <= snd o <= Int.max_signed /\
  (fst o = 0 \/ (fst o = 1 /\ 0 <= snd o < n)).

Definition wf (code : list operation) : Prop :=
  1 <= Zlength code <= Int.max_signed /\
  Forall (op_ok (Zlength code)) code /\
  fst (Znth (Zlength code - 1) code) <> 0.

Lemma wf_op : forall code i, wf code -> 0 <= i < Zlength code ->
  op_ok (Zlength code) (Znth i code).
Proof.
  intros code i [_ [H _]] Hi. rewrite Forall_forall in H. apply H.
  apply Znth_In; lia.
Qed.

Lemma wf_step_next : forall code i, wf code -> 0 <= i < Zlength code ->
  fst (Znth i code) = 0 -> 0 <= i + 1 < Zlength code.
Proof.
  intros code i Hw Hi H0. destruct Hw as [_ [_ Hl]].
  destruct (Z.eq_dec i (Zlength code - 1)) as [-> | ]; [contradiction | lia].
Qed.

Lemma run_spec_S : forall code pc acc f,
  run_spec code pc acc (S f) =
  if Z.eq_dec (fst (Znth pc code)) 0
  then run_spec code (pc + 1) (acc + snd (Znth pc code)) f
  else run_spec code (snd (Znth pc code)) acc f.
Proof. intros. simpl. destruct (Znth pc code). reflexivity. Qed.

Lemma Z2Nat_pred : forall z, 0 < z -> Z.to_nat z = S (Z.to_nat (z - 1)).
Proof. intros. rewrite <- Z2Nat.inj_succ by lia. f_equal; lia. Qed.

(* main's program, STEP 1; JUMP 0: every two units of fuel add 1. *)
Definition prog_code : list operation := [(0, 1); (1, 0)].

Lemma Zlength_prog_code : Zlength prog_code = 2.
Proof. reflexivity. Qed.

Lemma wf_prog_code : wf prog_code.
Proof.
  unfold wf. rewrite Zlength_prog_code. split; [rep_lia | split].
  - unfold prog_code, op_ok. repeat constructor; simpl; rep_lia.
  - cbv. discriminate.
Qed.

Lemma run_prog_code : forall k acc,
  run_spec prog_code 0 acc (2 * k)%nat = acc + Z.of_nat k.
Proof.
  induction k; intros acc.
  - simpl. lia.
  - replace (2 * S k)%nat with (S (S (2 * k)))%nat by lia.
    rewrite !run_spec_S. simpl. rewrite IHk. lia.
Qed.

Lemma run_main : run_spec prog_code 0 0 (Z.to_nat 100000000) = 50000000.
Proof.
  replace 100000000 with (2 * 50000000) by reflexivity.
  rewrite Z2Nat.inj_mul by lia. change (Z.to_nat 2) with 2%nat.
  rewrite run_prog_code, Z2Nat.id by lia. reflexivity.
Qed.
