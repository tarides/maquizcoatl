(* Experiment #10, P1: VST probe.  forward_if on a switch (VST 2.17), and
   a funspec that mentions experiment #9's Vm.vm through library S. *)
Require Import VST.floyd.proofauto.
From S Require Import Syntax Vm.
Require Import probe.
#[export] Instance CompSpecs : compspecs. make_compspecs prog. Defined.
Definition Vprog : varspecs. mk_varspecs prog. Defined.
Local Open Scope Z.

(* the match end of #9's VM on code [IEnd] at start x: x itself *)
Definition end_of (x : Z) : Z :=
  match Vm.vm 1 [IEnd] 0 [] (Z.to_nat x) with Match e _ => Z.of_nat e | _ => -1 end.

Definition probe_result (op x : Z) : Z :=
  if op =? 0 then end_of x else if op =? 9 then 9 else 2.

Definition probe_spec :=
 DECLARE _probe
  WITH op : Z, x : Z
  PRE [ tint, tint ]
    PROP (Int.min_signed <= op <= Int.max_signed; 0 <= x <= Int.max_signed)
    PARAMS (Vint (Int.repr op); Vint (Int.repr x)) SEP ()
  POST [ tint ]
    PROP () RETURN (Vint (Int.repr (probe_result op x))) SEP ().

Definition Gprog : funspecs := [probe_spec].

Lemma end_of_eq : forall x, 0 <= x -> end_of x = x.
Proof. intros. unfold end_of. simpl. rewrite Z2Nat.id; lia. Qed.

Lemma body_probe : semax_body Vprog Gprog f_probe probe_spec.
Proof.
  start_function.
  forward.
  forward_if (PROP (op <> 9) LOCAL (temp _r (Vint (Int.repr (probe_result op x)))) SEP ()).
  - forward. forward. entailer!. unfold probe_result; simpl. rewrite end_of_eq by lia. reflexivity.
  - forward.
  - forward. forward. entailer!.
    assert (op <> 0) by (intro; subst; contradiction).
    assert (op <> 9) by (intro; subst; contradiction).
    unfold probe_result. rewrite (proj2 (Z.eqb_neq _ _) H1), (proj2 (Z.eqb_neq _ _) H2). reflexivity.
  - forward.
Qed.

Print Assumptions body_probe.
