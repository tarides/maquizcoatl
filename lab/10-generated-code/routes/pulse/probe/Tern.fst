module Tern
(* KaRaMeL "ETernary in stmt position" reproduction: a loop containing a
   return, followed only by ghost code, inside a branch. *)
#lang-pulse
open Pulse.Lib.Pervasives
module I32 = FStar.Int32

let noop (x: I32.t) : Lemma True = ()

divergent
fn tern (n: I32.t)
  returns r: I32.t
{
  let mut i = n;
  if (I32.gt n 0l) {
    while (I32.gt !i 0l)
      invariant live i
    {
      let v = !i;
      if (v = 7l) { return 7l };
      i := I32.sub v 1l;
    };
    noop n;
  };
  0l
}
