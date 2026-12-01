/* Experiment #10, P1: RefinedC probe.  The same switch as probe.c, with
   a specification that mentions experiment #9's Vm.vm (library S, built
   in the project as a theory of its own). */
#include <refinedc.h>
//@rc::require S
//@rc::import Syntax from S
//@rc::import Vm from S

//@rc::inlined_prelude
//@Definition end_of (x : Z) : Z :=
//@  match Vm.vm 1 [IEnd] 0 [] (Z.to_nat x) with Match e _ => Z.of_nat e | _ => -1 end.
//@Lemma end_of_eq x : 0 <= x -> end_of x = x.
//@Proof. intros. unfold end_of. simpl. rewrite Z2Nat.id; lia. Qed.
//@Definition probe_result (op x : Z) : Z :=
//@  if bool_decide (op = 0) then end_of x else if bool_decide (op = 9) then 9 else 2.
//@rc::end

[[rc::parameters("op : Z", "x : Z")]]
[[rc::args("op @ int<i32>", "x @ int<i32>")]]
[[rc::requires("{0 ≤ x}")]]
[[rc::returns("{probe_result op x} @ int<i32>")]]
[[rc::tactics("all: unfold probe_result; repeat case_bool_decide; try rewrite end_of_eq; lia.")]]
int probe(int op, int x) {
  int r;
  r = 0;
  switch (op) {
  case 0:
    r = x;
    break;
  case 9:
    return 9;
  default:
    r = 2;
    break;
  }
  return r;
}
