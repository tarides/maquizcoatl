module Brk
#lang-pulse
open Pulse.Lib.Pervasives
module I32 = FStar.Int32

(* plain invariant; after the loop: failed = 0 ==> i = b ? *)
divergent
fn t1 (b: I32.t) (bad: I32.t)
  requires pure (0 <= I32.v b)
  returns r: I32.t
  ensures pure (r == 0l ==> I32.v bad < 0 \/ I32.v bad >= I32.v b)
{
  let mut i = 0l;
  let mut failed = 0l;
  while (I32.lt !i b)
    invariant live i
    invariant live failed
    invariant pure (0 <= I32.v !i /\ I32.v !i <= I32.v b /\
            (!failed == 0l ==> ~(0 <= I32.v bad /\ I32.v bad < I32.v !i)) /\
            (!failed <> 0l ==> 0 <= I32.v bad /\ I32.v bad < I32.v b))
    ensures (!failed == 0l ==> I32.v !i == I32.v b)
  {
    let vi = !i;
    if (vi = bad) { failed := 1l; break };
    i := I32.add vi 1l;
  };
  !failed
}
