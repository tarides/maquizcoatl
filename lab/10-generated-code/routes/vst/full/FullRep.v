(* Experiment #10, P4, VST: the C data of vm/vm_full.c (frozen, sha256
   6f1fe452...f6e4; Clight by clightgen -normalize) as Rocq values, the
   captures relation, and the specification of vm_match against vm_post
   (vm/rocq/Spec.v; vm/DESIGN.md sections 3 and 6). *)
Require Import VST.floyd.proofauto.
From S Require Import Syntax Vm Spec VmFacts FullFacts.
Require Import vm_full.
#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
Definition Vprog : varspecs. mk_varspecs prog. Defined.
Local Open Scope Z.

(* ---- representation of the C data (trusted, see TRUSTED) ---- *)

Definition t_op := Tstruct _vm_op noattr.
Definition t_entry := Tstruct _vm_entry noattr.

Definition op_rep (o : operation) : reptype t_op :=
  let '(c, a, b) := o in (Vint (Int.repr c), (Vint (Int.repr a), Vint (Int.repr b))).
Definition entry_rep (e : quad) : reptype t_entry :=
  let '(t, a, b, c) := e in
  (Vint (Int.repr t), (Vint (Int.repr a), (Vint (Int.repr b), Vint (Int.repr c)))).
Definition byte_vals (l : list Z) : list val := map Vint (map Int.repr l).
Definition int_vals (l : list Z) : list val := map Vint (map Int.repr l).

(* the region read back from regs for groups 1..n: set when both halves are >= 0 *)
Definition rb (rv : list Z) (k : Z) : span :=
  if andb (0 <=? Znth (2 * k - 2) rv) (0 <=? Znth (2 * k - 1) rv)
  then Some (Z.to_nat (Znth (2 * k - 2) rv), Z.to_nat (Znth (2 * k - 1) rv)) else None.
Definition read_back (n : nat) (rv : list Z) : list span :=
  map (fun k => rb rv (Z.of_nat k)) (seq 1 n).

(* after a match, every group is either unset in both halves or set in both *)
Definition regs_norm (n : Z) (rv : list Z) : Prop :=
  forall k, 1 <= k <= n ->
    (Znth (2 * k - 2) rv = -1 /\ Znth (2 * k - 1) rv = -1) \/
    (0 <= Znth (2 * k - 2) rv /\ 0 <= Znth (2 * k - 1) rv).

(* ---- side conditions of the specification ---- *)

Definition op_ok (o : operation) : Prop :=
  let '(c, a, b) := o in
  Int.min_signed <= c <= Int.max_signed /\ Int.min_signed <= a <= Int.max_signed /\
  Int.min_signed <= b <= Int.max_signed.

(* vm/DESIGN.md 6.3: group operands in 1..nregs *)
Definition grp_ok (n : nat) (i : instr) : Prop :=
  match i with
  | IMemStart k | IMemStartPush k | IMemEnd k => (1 <= k <= n)%nat
  | _ => True
  end.

(* ---- invariants ---- *)

Definition ent_ok (start len n : Z) (e : quad) : Prop :=
  let '(t, a, b, c) := e in
  (t = 0 /\ 0 <= a <= max_int /\ start <= b <= len) \/
  (t = 1 /\ 1 <= a <= n /\ -1 <= b <= len /\ -1 <= c <= len) \/
  (t = 2 /\ 0 <= a <= max_int /\ start <= b <= len).

Definition rv_ok (len : Z) (rv : list Z) : Prop := Forall (fun x => -1 <= x <= len) rv.

Definition caps_rel (n : Z) (rv : list Z) (m : mcaps) : Prop :=
  forall k, 1 <= k <= n ->
    mget (Z.to_nat k) m = (opt (Znth (2 * k - 2) rv), opt (Znth (2 * k - 1) rv)).

(* ---- the specification ---- *)

Definition vm_match_spec :=
 DECLARE _vm_match
  WITH shc : share, code_p : val, code : list operation, cs : list instr,
       shs : share, strs_p : val, pool : list Z, subj_p : val, subj : list Z,
       start : Z, regs_p : val, nregs : Z, stack_p : val, cap : Z, lim : Z
  PRE [ tptr t_op, tint, tptr tuchar, tint, tptr tuchar, tint, tint, tptr tint, tint,
        tptr t_entry, tint, tint ]
    PROP (readable_share shc; readable_share shs;
          decode pool code = Some cs; Forall op_ok code; Forall (grp_ok (Z.to_nat nregs)) cs;
          Zlength code < max_int; Zlength pool <= max_int; bytes_ok pool; bytes_ok subj;
          0 <= start <= Zlength subj; Zlength subj <= max_int;
          0 <= cap <= max_int; 1 <= lim <= max_int; 0 <= nregs; 2 * nregs <= max_int)
    PARAMS (code_p; Vint (Int.repr (Zlength code)); strs_p; Vint (Int.repr (Zlength pool));
            subj_p; Vint (Int.repr (Zlength subj)); Vint (Int.repr start); regs_p;
            Vint (Int.repr nregs); stack_p; Vint (Int.repr cap); Vint (Int.repr lim))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at_ Ews (tarray tint (2 * nregs)) regs_p;
         data_at_ Ews (tarray t_entry cap) stack_p)
  POST [ tint ]
    EX r : Z, EX rv : list Z,
    PROP (vm_post cs (Z.to_nat nregs) (nat_of subj) (Z.to_nat start)
            (Z.to_nat lim) (Z.to_nat cap) r (read_back (Z.to_nat nregs) rv);
          0 <= r -> regs_norm nregs rv)
    RETURN (Vint (Int.repr r))
    SEP (data_at shc (tarray t_op (Zlength code)) (map op_rep code) code_p;
         data_at shs (tarray tuchar (Zlength pool)) (byte_vals pool) strs_p;
         data_at shs (tarray tuchar (Zlength subj)) (byte_vals subj) subj_p;
         data_at Ews (tarray tint (2 * nregs)) (int_vals rv) regs_p;
         data_at_ Ews (tarray t_entry cap) stack_p).

Definition Gprog : funspecs := [vm_match_spec].

(* ---- lemmas on the representation ---- *)

Lemma Znth_nth_Z : forall (l : list Z) i, 0 <= i -> Znth i l = nth (Z.to_nat i) l 0.
Proof. intros. unfold Znth. destruct (Z_lt_dec i 0); [lia | reflexivity]. Qed.

Lemma bytes_Znth : forall l i, bytes_ok l -> 0 <= i < Zlength l -> 0 <= Znth i l <= 255.
Proof.
  intros. unfold bytes_ok in H. rewrite Forall_forall in H. apply H. apply Znth_In. auto.
Qed.

Lemma rv_Znth : forall len rv i, rv_ok len rv -> 0 <= i < Zlength rv -> -1 <= Znth i rv <= len.
Proof.
  intros. unfold rv_ok in H. rewrite Forall_forall in H. apply H. apply Znth_In. auto.
Qed.

Lemma rv_ok_upd : forall len rv i v,
  rv_ok len rv -> -1 <= v <= len -> 0 <= i < Zlength rv -> rv_ok len (upd_Znth i rv v).
Proof.
  intros. unfold rv_ok in *. rewrite upd_Znth_unfold by auto.
  apply Forall_app. split; [apply Forall_sublist; auto|].
  constructor; auto. apply Forall_sublist; auto.
Qed.

Lemma Znth_upd : forall (l : list Z) i j v, 0 <= i < Zlength l -> 0 <= j < Zlength l ->
  Znth i (upd_Znth j l v) = if Z.eq_dec i j then v else Znth i l.
Proof.
  intros. destruct (Z.eq_dec i j) as [->|N].
  - apply upd_Znth_same. auto.
  - apply upd_Znth_diff; auto.
Qed.

Lemma opt_nonneg : forall x, 0 <= x -> opt x = Some (Z.to_nat x).
Proof. intros. unfold opt. destruct (Z.ltb_spec x 0); [lia|reflexivity]. Qed.

Lemma opt_m1 : opt (-1) = None.
Proof. reflexivity. Qed.

Lemma mget_mset : forall k k' v m,
  mget k' (mset k v m) = if Nat.eqb k' k then v else mget k' m.
Proof. reflexivity. Qed.

(* captures: the general update of group k's two halves *)
Lemma caps_rel_gen : forall n rv rv' m k,
  Zlength rv = 2 * n -> Zlength rv' = 2 * n -> 1 <= k <= n -> caps_rel n rv m ->
  (forall k', 1 <= k' <= n -> k' <> k ->
     Znth (2 * k' - 2) rv' = Znth (2 * k' - 2) rv /\ Znth (2 * k' - 1) rv' = Znth (2 * k' - 1) rv) ->
  caps_rel n rv' (mset (Z.to_nat k) (opt (Znth (2 * k - 2) rv'), opt (Znth (2 * k - 1) rv')) m).
Proof.
  intros n rv rv' m k L1 L2 Hk H Hother k' Hk'. rewrite mget_mset.
  destruct (Z.eq_dec k' k) as [->|N].
  - rewrite Nat.eqb_refl. reflexivity.
  - rewrite (proj2 (Nat.eqb_neq _ _)) by lia.
    rewrite H by auto. destruct (Hother k' Hk' N) as [-> ->]. reflexivity.
Qed.

Lemma caps_memstart : forall n rv m k p,
  Zlength rv = 2 * n -> 1 <= k <= n -> 0 <= p -> caps_rel n rv m ->
  caps_rel n (upd_Znth (2 * k - 2) rv p)
    (mset (Z.to_nat k) (Some (Z.to_nat p), snd (mget (Z.to_nat k) m)) m).
Proof.
  intros. rewrite (H2 k H0). simpl snd.
  replace (Some (Z.to_nat p)) with (opt (Znth (2 * k - 2) (upd_Znth (2 * k - 2) rv p)))
    by (rewrite upd_Znth_same by lia; apply opt_nonneg; auto).
  replace (Znth (2 * k - 1) rv) with (Znth (2 * k - 1) (upd_Znth (2 * k - 2) rv p))
    by (rewrite upd_Znth_diff by lia; reflexivity).
  apply caps_rel_gen with (rv := rv); auto.
  - rewrite Zlength_upd_Znth. auto.
  - intros k' Hk' N. rewrite !upd_Znth_diff by lia. auto.
Qed.

Lemma caps_memend : forall n rv m k p,
  Zlength rv = 2 * n -> 1 <= k <= n -> 0 <= p -> caps_rel n rv m ->
  caps_rel n (upd_Znth (2 * k - 1) rv p)
    (mset (Z.to_nat k) (fst (mget (Z.to_nat k) m), Some (Z.to_nat p)) m).
Proof.
  intros. rewrite (H2 k H0). simpl fst.
  replace (Some (Z.to_nat p)) with (opt (Znth (2 * k - 1) (upd_Znth (2 * k - 1) rv p)))
    by (rewrite upd_Znth_same by lia; apply opt_nonneg; auto).
  replace (Znth (2 * k - 2) rv) with (Znth (2 * k - 2) (upd_Znth (2 * k - 1) rv p))
    by (rewrite upd_Znth_diff by lia; reflexivity).
  apply caps_rel_gen with (rv := rv); auto.
  - rewrite Zlength_upd_Znth. auto.
  - intros k' Hk' N. rewrite !upd_Znth_diff by lia. auto.
Qed.

Lemma caps_set2 : forall n rv m k s e,
  Zlength rv = 2 * n -> 1 <= k <= n -> caps_rel n rv m ->
  caps_rel n (upd_Znth (2 * k - 1) (upd_Znth (2 * k - 2) rv s) e)
    (mset (Z.to_nat k) (opt s, opt e) m).
Proof.
  intros n rv m k s e L Hk H.
  set (rv' := upd_Znth (2 * k - 1) (upd_Znth (2 * k - 2) rv s) e).
  assert (E1 : Znth (2 * k - 2) rv' = s).
  { unfold rv'. rewrite upd_Znth_diff by (rewrite ?Zlength_upd_Znth; lia).
    apply upd_Znth_same. lia. }
  assert (E2 : Znth (2 * k - 1) rv' = e).
  { unfold rv'. apply upd_Znth_same. rewrite Zlength_upd_Znth. lia. }
  pose proof (caps_rel_gen n rv rv' m k L) as G. rewrite E1, E2 in G. apply G; auto.
  - unfold rv'. rewrite !Zlength_upd_Znth. auto.
  - intros k' Hk' N. unfold rv'. rewrite !upd_Znth_diff by (rewrite ?Zlength_upd_Znth; lia). auto.
Qed.

Lemma caps_init : forall n, 0 <= n -> caps_rel n (Zrepeat (-1) (2 * n)) [].
Proof.
  intros n Hn k Hk. simpl.
  rewrite !Znth_Zrepeat by lia. reflexivity.
Qed.

Lemma region_read_back : forall n rv m len,
  0 <= n -> Zlength rv = 2 * n -> rv_ok len rv -> caps_rel n rv m ->
  region (Z.to_nat n) m = read_back (Z.to_nat n) rv.
Proof.
  intros n rv m len Hn L Hok H. unfold region, read_back. apply map_ext_in.
  intros k Hk. apply in_seq in Hk.
  specialize (H (Z.of_nat k) ltac:(lia)). rewrite Nat2Z.id in H. rewrite H. unfold rb, opt.
  pose proof (rv_Znth len rv (2 * Z.of_nat k - 2) Hok ltac:(lia)).
  pose proof (rv_Znth len rv (2 * Z.of_nat k - 1) Hok ltac:(lia)).
  destruct (Z.ltb_spec (Znth (2 * Z.of_nat k - 2) rv) 0),
           (Z.ltb_spec (Znth (2 * Z.of_nat k - 1) rv) 0),
           (Z.leb_spec 0 (Znth (2 * Z.of_nat k - 2) rv)),
           (Z.leb_spec 0 (Znth (2 * Z.of_nat k - 1) rv)); simpl; auto; lia.
Qed.

(* ---- the stack array ---- *)

Lemma Znth_stk : forall {d : Inhabitant (reptype t_entry)} (l : list quad) junk i,
  0 <= i < Zlength l -> Znth i (map entry_rep l ++ junk) = entry_rep (Znth i l).
Proof.
  intros. rewrite app_Znth1 by (rewrite Zlength_map; lia). apply Znth_map. auto.
Qed.

Lemma upd_mid_map : forall {d : Inhabitant (reptype t_entry)} (l : list quad) x junk v,
  upd_Znth (Zlength l) (map entry_rep l ++ x :: junk) v = map entry_rep l ++ v :: junk.
Proof.
  intros. rewrite <- (Zlength_map _ _ entry_rep l).
  rewrite upd_Znth_app2 by (rewrite Zlength_cons; pose proof (Zlength_nonneg junk); lia).
  rewrite Z.sub_diag. rewrite upd_Znth0. reflexivity.
Qed.

Lemma Znth_mid_map : forall {d : Inhabitant (reptype t_entry)} (l : list quad) x junk,
  Znth (Zlength l) (map entry_rep l ++ x :: junk) = x.
Proof.
  intros. rewrite <- (Zlength_map _ _ entry_rep l).
  rewrite app_Znth2 by lia. rewrite Z.sub_diag. apply Znth_0_cons.
Qed.

Lemma Forall_ent_Znth : forall start len n l i,
  Forall (ent_ok start len n) l -> 0 <= i < Zlength l -> ent_ok start len n (Znth i l).
Proof. intros. rewrite Forall_forall in H. apply H. apply Znth_In. auto. Qed.

Lemma sublist_snoc : forall (l : list quad) k, 0 <= k < Zlength l ->
  sublist 0 (k + 1) l = sublist 0 k l ++ [Znth k l].
Proof.
  intros. rewrite (sublist_split 0 k (k + 1)) by lia. rewrite sublist_len_1 by lia. reflexivity.
Qed.
