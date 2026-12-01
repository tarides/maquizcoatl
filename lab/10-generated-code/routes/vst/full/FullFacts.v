(* Experiment #10, P4, VST: pure facts for the full design (vm/vm_full.c,
   vm/DESIGN.md section 6), on top of the pilot's routes/vst/VmFacts.v
   (imported unchanged).  No VST here. *)
From Stdlib Require Import List Arith ZArith Lia Bool.
Import ListNotations.
From S Require Import Syntax Vm Spec VmFacts.

Local Open Scope Z_scope.

(* ---- the tagged C stack entry {tag, a, b, c} as #9's entry ---- *)

Definition quad := (Z * Z * Z * Z)%type.

(* a C capture value: -1 (any negative) is None *)
Definition opt (x : Z) : option nat := if x <? 0 then None else Some (Z.to_nat x).

Definition ent_of (e : quad) : entry :=
  let '(t, a, b, c) := e in
  if t =? 0 then EAlt (Z.to_nat a) (Z.to_nat b)
  else if t =? 1 then EMemStart (Z.to_nat a) (opt b, opt c)
  else EEmptyStart (Z.to_nat a) (Z.to_nat b).

(* stack[0] is the bottom: the list is read in reverse, above EFinish *)
Definition stkf (l : list quad) : list entry := rev (map ent_of l) ++ [EFinish].

Lemma stkf_app1 : forall l e, stkf (l ++ [e]) = ent_of e :: stkf l.
Proof. intros. unfold stkf. rewrite map_app, rev_app_distr. reflexivity. Qed.

Lemma depth_stkf : forall pc pos m l, depth (St pc pos m (stkf l)) = length l.
Proof.
  intros. unfold depth, stkf. rewrite length_app, length_rev, length_map. simpl. lia.
Qed.

Lemma pop_stkf_nil : forall m, pop (stkf []) m = None.
Proof. reflexivity. Qed.

Lemma empty_start_stkf_nil : forall id, empty_start id (stkf []) = None.
Proof. reflexivity. Qed.

Lemma pop_stkf_snoc : forall l e m,
  pop (stkf (l ++ [e])) m =
  match ent_of e with
  | EAlt pc pos => Some (St pc pos m (stkf l))
  | EMemStart k prev => pop (stkf l) (mset k prev m)
  | EEmptyStart _ _ => pop (stkf l) m
  | EFinish => None
  end.
Proof. intros. rewrite stkf_app1. destruct (ent_of e); reflexivity. Qed.

Lemma empty_start_snoc : forall l e id,
  empty_start id (stkf (l ++ [e])) =
  match ent_of e with
  | EEmptyStart id' p => if Nat.eqb id id' then Some p else empty_start id (stkf l)
  | _ => empty_start id (stkf l)
  end.
Proof. intros. rewrite stkf_app1. destruct (ent_of e); reflexivity. Qed.

(* ---- one step at a decoded instruction, any captures ---- *)

Lemma step_nth : forall cs s pc pos m stk i,
  nth_error cs pc = Some i ->
  step cs s (St pc pos m stk) =
  match i with
  | IStr l => if is_prefix l (skipn pos s) then Next (St (S pc) (pos + length l) m stk)
              else fail stk m
  | IPush a => Next (St (S pc) pos m (EAlt a pos :: stk))
  | IJump a => Next (St a pos m stk)
  | IFail => fail stk m
  | IMemStart k => Next (St (S pc) pos (mset k (Some pos, snd (mget k m)) m) stk)
  | IMemStartPush k =>
      Next (St (S pc) pos (mset k (Some pos, None) m) (EMemStart k (mget k m) :: stk))
  | IMemEnd k => Next (St (S pc) pos (mset k (fst (mget k m), Some pos) m) stk)
  | IEmptyStart id => Next (St (S pc) pos m (EEmptyStart id pos :: stk))
  | IEmptyEnd id =>
      match empty_start id stk with
      | Some p0 => if Nat.eqb p0 pos then Next (St (S (S pc)) pos m stk)
                   else Next (St (S pc) pos m stk)
      | None => Next (St (S pc) pos m stk)
      end
  | IEnd => Halt (Some (pos, m))
  end.
Proof. intros. unfold step. rewrite H. reflexivity. Qed.

Lemma fail_step_nth : forall cs s pc pos m stk i,
  nth_error cs pc = Some i ->
  fail_step cs s (St pc pos m stk) =
  match i with IStr l => negb (is_prefix l (skipn pos s)) | IFail => true | _ => false end.
Proof. intros. unfold fail_step. rewrite H. destruct i; reflexivity. Qed.

Lemma step_none : forall cs s pc pos m stk,
  nth_error cs pc = None -> step cs s (St pc pos m stk) = fail stk m.
Proof. intros. unfold step. rewrite H. reflexivity. Qed.

(* ---- decoding any operation ---- *)

Ltac dec_one a H :=
  destruct (0 <=? a) eqn:A1, (a <=? max_int) eqn:A2; simpl in H; try discriminate;
  inversion H; subst; rewrite ?Z.leb_le in *; repeat split; try reflexivity; lia.

Lemma decode_cases : forall pool c a b i,
  decode_op pool (c, a, b) = Some i ->
  (c = 0 /\ i = IStr (nat_of (slice pool a b)) /\ 0 <= a <= max_int /\ 0 <= b <= max_int
     /\ a + b <= Zlength pool) \/
  (c = 1 /\ i = IPush (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 2 /\ i = IJump (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 3 /\ i = IFail) \/
  (c = 4 /\ i = IMemStart (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 5 /\ i = IMemStartPush (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 6 /\ i = IMemEnd (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 7 /\ i = IEmptyStart (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 8 /\ i = IEmptyEnd (Z.to_nat a) /\ 0 <= a <= max_int) \/
  (c = 9 /\ i = IEnd).
Proof.
  intros pool c a b i. unfold decode_op, in_range, op_str, op_push, op_jump, op_fail,
    op_memstart, op_memstartpush, op_memend, op_emptystart, op_emptyend, op_end.
  destruct (Z.eqb_spec c 0) as [->|N0].
  { intro H. left. destruct (0 <=? a) eqn:A1, (a <=? max_int) eqn:A2, (0 <=? b) eqn:B1,
      (b <=? max_int) eqn:B2, (a + b <=? Zlength pool) eqn:AB; simpl in H; try discriminate.
    inversion H; subst. rewrite !Z.leb_le in *. repeat split; try reflexivity; lia. }
  destruct (Z.eqb_spec c 1) as [->|N1]. { intro H. do 1 right; left. dec_one a H. }
  destruct (Z.eqb_spec c 2) as [->|N2]. { intro H. do 2 right; left. dec_one a H. }
  destruct (Z.eqb_spec c 3) as [->|N3].
  { intro H. do 3 right; left. inversion H; subst. split; reflexivity. }
  destruct (Z.eqb_spec c 4) as [->|N4]. { intro H. do 4 right; left. dec_one a H. }
  destruct (Z.eqb_spec c 5) as [->|N5]. { intro H. do 5 right; left. dec_one a H. }
  destruct (Z.eqb_spec c 6) as [->|N6]. { intro H. do 6 right; left. dec_one a H. }
  destruct (Z.eqb_spec c 7) as [->|N7]. { intro H. do 7 right; left. dec_one a H. }
  destruct (Z.eqb_spec c 8) as [->|N8]. { intro H. do 8 right; left. dec_one a H. }
  destruct (Z.eqb_spec c 9) as [->|N9].
  { intro H. do 9 right. inversion H; subst. split; reflexivity. }
  discriminate.
Qed.

(* ---- vm_post for a match, any captures ---- *)

Lemma post_match_m : forall cs n s p L K j st pos m,
  exec j cs s (init p) = Some st -> step cs s st = Halt (Some (pos, m)) -> (p <= pos)%nat ->
  vm_post cs n s p L K (Z.of_nat pos - Z.of_nat p) (region n m).
Proof.
  intros. unfold vm_post.
  split; [intros _; exists (S j); rewrite vm_run, (exec_halt_run _ _ _ _ _ _ H H0); f_equal; lia|].
  split; [intros; lia|]. split; [intros; lia|]. split; [intros; lia|].
  right; right; right; lia.
Qed.

Lemma eqb_to_nat : forall x y, 0 <= x -> 0 <= y -> Nat.eqb (Z.to_nat x) (Z.to_nat y) = (x =? y).
Proof.
  intros. destruct (Nat.eqb_spec (Z.to_nat x) (Z.to_nat y)), (Z.eqb_spec x y); auto; lia.
Qed.
