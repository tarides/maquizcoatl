module Join
#lang-pulse
open Pulse.Lib.Pervasives
module I32 = FStar.Int32

let p1 (v: I32.t) (f: I32.t) : prop = (f == 0l ==> I32.v v >= 1) /\ (f <> 0l ==> I32.v v == 0)

fn t1 (x: ref I32.t) (b: bool)
  requires pts_to x 0l
  ensures exists* v. pts_to x v ** pure (I32.v v >= 0)
{
  if b { x := 1l } else { x := 2l };
  let v = !x;
  assert pure (I32.v v >= 1);
}

fn t2 (x: ref I32.t) (b: bool)
  requires pts_to x 0l
  ensures exists* v. pts_to x v ** pure (I32.v v >= 0)
{
  let mut f = 0l;
  if b
    ensures exists* v vf. pts_to x v ** pts_to f vf ** pure (p1 v vf)
  { x := 1l } else { f := 1l };
  let v = !x;
  let vf = !f;
  if (vf = 0l) { assert pure (I32.v v >= 1) } else { assert pure (I32.v v == 0) };
}
