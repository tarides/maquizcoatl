module Probe2
#lang-pulse
open Pulse.Lib.Pervasives
module A = Pulse.Lib.Array
module I32 = FStar.Int32
module U8 = FStar.UInt8
module SZ = FStar.SizeT
module Cast = FStar.Int.Cast

type vm_op = { opcode: I32.t; a: I32.t; b: I32.t }
type vm_entry = { tag: I32.t; a: I32.t; b: I32.t; c: I32.t }

inline_for_extraction noextract
let idx (#t: Type) (arr: A.array t) (i: I32.t{0 <= I32.v i /\ I32.v i < A.length arr})
  : r:SZ.t{SZ.v r == I32.v i} =
  SZ.fits_lte (I32.v i) (A.length arr);
  SZ.uint32_to_sizet (Cast.int32_to_uint32 i)

divergent
fn probe (code: A.array vm_op) (ncode: I32.t) (stack: A.array vm_entry)
  (#p: perm) (#cv: Ghost.erased (Seq.seq vm_op)) (#sk: Ghost.erased (Seq.seq vm_entry))
  requires pts_to code #p cv ** pts_to stack sk
  requires pure (Seq.length cv == I32.v ncode /\ Seq.length sk == 4 /\ I32.v ncode > 0)
  returns r: I32.t
  ensures pts_to code #p cv ** (exists* sk'. pts_to stack sk')
{
  A.pts_to_len code; A.pts_to_len stack;
  let mut pc = 0l;
  let mut sp = 0l;
  while (true)
    invariant exists* vpc vsp sk'. pts_to pc vpc ** pts_to sp vsp ** pts_to stack sk' **
      pure (0 <= I32.v vpc /\ I32.v vpc <= I32.v ncode /\ 0 <= I32.v vsp /\ I32.v vsp <= 4 /\ Seq.length sk' == 4 /\ A.length stack == 4 /\ A.length code == I32.v ncode)
  {
    let vpc = !pc;
    if (I32.lt vpc ncode) {
      let o : vm_op = code.(idx code vpc);
      match o.opcode {
        0l -> {
          let vsp = !sp;
          if (I32.gte vsp 4l) { return (-15l) };
          stack.(idx stack vsp) <- { tag = 0l; a = o.a; b = 0l; c = 0l };
          sp := I32.add vsp 1l;
          pc := I32.add vpc 1l;
        }
        1l -> {
          return 7l;
        }
        _ -> {
          pc := I32.add vpc 1l;
        }
      }
    } else {
      return (-1l)
    }
  };
  unreachable ()
}
