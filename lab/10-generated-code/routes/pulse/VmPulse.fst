module VmPulse
(* Experiment #10, P4, stack C: the fixed VM's full design (vm/vm_full.c,
   vm/DESIGN.md sections 1-3 and 6) in Pulse, proved against vm_post
   (vm/fstar/Spec.fst) over experiment #9's VM (Vm.fst).  Same interface,
   return codes, bytecode, tagged stack entry and regs layout as
   vm_full.c, with the same loops and the same case per opcode; the
   proof's ghost state is #9's state (gst) and the number of steps taken
   (gj).  The pure lemmas are in VmRel.fst.  Extracted to C through
   KaRaMeL and through F*'s direct C back end (build.sh). *)
#lang-pulse
open Pulse.Lib.Pervasives
open Vm
open Spec
open VmTypes
open VmRel
module A = Pulse.Lib.Array
module GR = Pulse.Lib.GhostReference
module I32 = FStar.Int32
module U8 = FStar.UInt8
module SZ = FStar.SizeT
module Cast = FStar.Int.Cast
module Seq = FStar.Seq

(* an array index: a non-negative int below the array's length, which
   fits in size_t (A.length) *)
inline_for_extraction noextract
let idx (#t: Type) (arr: A.array t) (i: I32.t{0 <= I32.v i /\ I32.v i < A.length arr})
  : r: SZ.t{SZ.v r == I32.v i} =
  SZ.fits_lte (I32.v i) (A.length arr);
  SZ.uint32_to_sizet (Cast.int32_to_uint32 i)

(* vm/DESIGN.md section 1 and 6.3 *)
let pre_ok (codev: Seq.seq vm_op) (ncode: I32.t) (poolv: Seq.seq U8.t) (nstrs: I32.t)
           (sv: Seq.seq U8.t) (len start: I32.t) (rv0: Seq.seq I32.t) (nregs: I32.t)
           (sk0: Seq.seq vm_entry) (stack_cap retry_limit: I32.t) (cs: instrs) : prop =
  Seq.length codev == I32.v ncode /\ I32.v ncode < max_int /\
  Seq.length poolv == I32.v nstrs /\
  Seq.length sv == I32.v len /\ 0 <= I32.v start /\ I32.v start <= I32.v len /\
  0 <= I32.v nregs /\ 2 * I32.v nregs <= max_int /\ Seq.length rv0 == 2 * I32.v nregs /\
  0 <= I32.v stack_cap /\ Seq.length sk0 == I32.v stack_cap /\
  1 <= I32.v retry_limit /\
  decode (pool_of poolv) (ops_of codev) == Some cs /\
  groups_ok codev (I32.v nregs)

(* vm/DESIGN.md sections 3 and 6.4: vm_post, with the region read back
   from regs, every group of a match being (-1, -1) or two positions *)
let post_ok (cs: instrs) (sv: Seq.seq U8.t) (start nregs stack_cap retry_limit r: I32.t)
            (rv: Seq.seq I32.t) : prop =
  Seq.length rv == 2 * I32.v nregs /\
  vm_post cs (to_nat (I32.v nregs)) (subj_of sv) (to_nat (I32.v start))
          (to_nat (I32.v retry_limit)) (to_nat (I32.v stack_cap)) (I32.v r)
          (spans_of rv (to_nat (I32.v nregs))) /\
  (I32.v r >= 0 ==> regs_normal rv (to_nat (I32.v nregs)))

ghost
fn mk_ctx (codev: erased (Seq.seq vm_op)) (poolv sv: erased (Seq.seq U8.t))
          (cs: erased instrs) (nregs start len stack_cap retry_limit: I32.t)
  returns c: erased ctx
  ensures pure (c.codev == reveal codev /\ c.poolv == reveal poolv /\ c.sv == reveal sv /\
                c.cs == reveal cs /\ c.n == to_nat (I32.v nregs) /\
                c.p == to_nat (I32.v start) /\ c.ln == to_nat (I32.v len) /\
                c.cap == to_nat (I32.v stack_cap) /\ c.lim == to_nat (I32.v retry_limit))
{
  hide ({ codev = reveal codev; poolv = reveal poolv; sv = reveal sv; cs = reveal cs;
          n = to_nat (I32.v nregs); p = to_nat (I32.v start); ln = to_nat (I32.v len);
          cap = to_nat (I32.v stack_cap); lim = to_nat (I32.v retry_limit) })
}

(* one step of #9's VM taken *)
ghost
fn advance (gj: GR.ref nat) (gst: GR.ref state) (c: erased ctx) (j: erased nat) (st: erased state)
  requires GR.pts_to gj j ** GR.pts_to gst st
  ensures GR.pts_to gj (j + 1) ** GR.pts_to gst (next_of (step c.cs (s_of c) st))
{
  GR.write gj (j + 1);
  GR.write gst (next_of (step c.cs (s_of c) st));
}

(* the ghost state's initial values *)
ghost
fn alloc_state (c: erased ctx)
  returns r: GR.ref state
  ensures GR.pts_to r (init c.p)
{
  GR.alloc #state (init c.p)
}

ghost
fn alloc_caps (st: erased state)
  returns r: GR.ref mcaps
  ensures GR.pts_to r (St?.m st)
{
  GR.alloc #mcaps (St?.m st)
}

(* a MEM_START entry popped: group k restored *)
ghost
fn restore (gm: GR.ref mcaps) (m: erased mcaps) (k: nat) (s0 e0: I32.t)
  requires GR.pts_to gm m
  ensures GR.pts_to gm (mset k (dec s0, dec e0) m)
{
  GR.write gm (mset k (dec s0, dec e0) m);
}

(* END: report groups whose start and end are both set (vm_full.c's
   last loop); inlined into vm_match *)
inline_for_extraction noextract
divergent
fn normalize (regs: A.array I32.t) (nregs: I32.t) (#rv0: erased (Seq.seq I32.t))
  requires pts_to regs rv0
  requires pure (0 <= I32.v nregs /\ 2 * I32.v nregs <= max_int /\
                 Seq.length rv0 == 2 * I32.v nregs /\ regs_ok rv0)
  ensures exists* rvf. pts_to regs rvf **
    pure (Seq.length rvf == 2 * I32.v nregs /\ regs_ok rvf /\
          (forall (t: nat). 1 <= t /\ t <= I32.v nregs ==> span_at rvf t == span_at rv0 t) /\
          regs_normal rvf (to_nat (I32.v nregs)))
{
  A.pts_to_len regs;
  let mut i = 0l;
  while (I32.lt !i nregs)
    invariant exists* vi rvn. pts_to i vi ** pts_to regs rvn **
      pure (0 <= I32.v vi /\ I32.v vi <= I32.v nregs /\
            Seq.length rvn == 2 * I32.v nregs /\ regs_ok rvn /\
            (forall (t: nat). {:pattern (span_at rvn t)}
               1 <= t /\ t <= I32.v nregs ==> span_at rvn t == span_at rv0 t) /\
            (forall (t: nat). {:pattern (normal_at rvn t)}
               1 <= t /\ t <= I32.v vi ==> normal_at rvn t))
  {
    let vi = !i;
    let k0 = I32.mul 2l vi;
    let k1 = I32.add k0 1l;
    with rvn. assert (pts_to regs rvn);
    norm_step rvn (to_nat (I32.v nregs)) (I32.v vi);
    let s0 = regs.(idx regs k0);
    let e0 = regs.(idx regs k1);
    if (I32.lt s0 0l)
      ensures pts_to regs (norm1 rvn (I32.v vi)) ** pts_to i vi
    {
      regs.(idx regs k1) <- (-1l);
    };
    if (I32.lt e0 0l)
      ensures pts_to regs (norm_rv rvn (I32.v vi)) ** pts_to i vi
    {
      regs.(idx regs k0) <- (-1l);
    };
    i := I32.add vi 1l;
  };
}

#push-options "--z3rlimit 60 --fuel 1 --ifuel 1"
divergent
fn vm_match
  (code: A.array vm_op) (ncode: I32.t) (strs: A.array U8.t) (nstrs: I32.t)
  (subject: A.array U8.t) (len: I32.t) (start: I32.t)
  (regs: A.array I32.t) (nregs: I32.t)
  (stack: A.array vm_entry) (stack_cap: I32.t) (retry_limit: I32.t)
  (#fc #fs #fj: perm)
  (#codev: erased (Seq.seq vm_op)) (#poolv: erased (Seq.seq U8.t)) (#sv: erased (Seq.seq U8.t))
  (#rv0: erased (Seq.seq I32.t)) (#sk0: erased (Seq.seq vm_entry)) (#cs: erased instrs)
  preserves pts_to code #fc codev
  preserves pts_to strs #fs poolv
  preserves pts_to subject #fj sv
  requires pts_to regs rv0
  requires pts_to stack sk0
  requires pure (pre_ok codev ncode poolv nstrs sv len start rv0 nregs sk0 stack_cap retry_limit cs)
  returns r: I32.t
  ensures exists* rv sk. pts_to regs rv ** pts_to stack sk **
    pure (Seq.length sk == I32.v stack_cap /\
          post_ok cs sv start nregs stack_cap retry_limit r rv)
{
  A.pts_to_len code;
  A.pts_to_len strs;
  A.pts_to_len subject;
  A.pts_to_len regs;
  A.pts_to_len stack;
  let c = mk_ctx codev poolv sv cs nregs start len stack_cap retry_limit;
  assert (pure (ctx_ok c));
  (* no capture set: (None, None) for every group (#9's empty mcaps) *)
  let mut i = 0l;
  while (I32.lt !i nregs)
    invariant exists* vi rv. pts_to i vi ** pts_to regs rv **
      pure (0 <= I32.v vi /\ I32.v vi <= I32.v nregs /\ Seq.length rv == 2 * I32.v nregs /\
            (forall (t: nat). t < 2 * I32.v vi ==> rget rv t == (-1l)))
  {
    let vi = !i;
    regs.(idx regs (I32.mul 2l vi)) <- (-1l);
    regs.(idx regs (I32.add (I32.mul 2l vi) 1l)) <- (-1l);
    i := I32.add vi 1l;
  };
  with rv1. assert (pts_to regs rv1);
  with vi0. assert (pts_to i vi0);
  init_inv c rv1 sk0 start;
  let gj = GR.alloc #nat 0;
  let gst = alloc_state c;
  let mut pc = 0l;
  let mut pos = start;
  let mut sp = 0l;
  let mut retries = 0l;
  while (true)
    invariant exists* vpc vpos vsp vrt rv sk (j: nat) (st: state).
      pts_to pc vpc ** pts_to pos vpos ** pts_to sp vsp ** pts_to retries vrt **
      pts_to regs rv ** pts_to stack sk ** GR.pts_to gj j ** GR.pts_to gst st **
      pure (main_inv c vpc vpos vsp vrt rv sk j st)
  {
    let vpc = !pc;
    let vpos = !pos;
    let vsp = !sp;
    let vrt = !retries;
    with rv sk. assert (pts_to regs rv ** pts_to stack sk);
    with j st. assert (GR.pts_to gj j ** GR.pts_to gst st);
    let mut failed = 0l;
    if (I32.lt vpc ncode)
      ensures exists* vpc' vpos' vsp' rv' sk' vf (j': nat) (st': state).
        pts_to code #fc codev ** pts_to strs #fs poolv ** pts_to subject #fj sv **
        pts_to i vi0 ** pts_to retries vrt **
        pts_to pc vpc' ** pts_to pos vpos' ** pts_to sp vsp' ** pts_to failed vf **
        pts_to regs rv' ** pts_to stack sk' ** GR.pts_to gj j' ** GR.pts_to gst st' **
        pure (after_step c vpc' vpos' vsp' vrt rv' sk' j' st' vf)
    {
      let o = code.(idx code vpc);
      fetch c vpc o;
      match o.opcode {
        0l -> {
          (* STR: bytes [a, a+b) of the pool *)
          str_facts c vpc o;
          let a = o.a;
          let b = o.b;
          if (I32.gt b (I32.sub len vpos)) {
            str_short c o vpos;
            fail_str c vpc vpos vsp vrt rv sk j st o;
            failed := 1l;
          } else {
            str_end c o vpos;
            let mut i = 0l;
            while (I32.lt !i b)
              invariant live i
              invariant live failed
              invariant pure (
                0 <= I32.v !i /\ I32.v !i <= I32.v b /\ str_rest c o vpos (I32.v b))
              requires (!failed == 0l /\ str_ok c o vpos == str_rest c o vpos (I32.v !i))
              ensures ((!failed == 0l ==> str_ok c o vpos) /\
                       (!failed <> 0l ==> not (str_ok c o vpos)))
            {
              let vi = !i;
              str_step c o vpos (I32.v vi);
              let c1 = subject.(idx subject (I32.add vpos vi));
              let c2 = strs.(idx strs (I32.add a vi));
              if (c1 <> c2) {
                failed := 1l;
                break
              };
              i := I32.add vi 1l;
            };
            let vf = !failed;
            if (vf = 0l) {
              let pos' = I32.add vpos b;
              let pc' = I32.add vpc 1l;
              step_str c vpc vpos vsp vrt rv sk j st o pc' pos';
              pos := pos';
              pc := pc';
              advance gj gst c j st;
            } else {
              fail_str c vpc vpos vsp vrt rv sk j st o;
            }
          }
        }
        1l -> {
          (* PUSH a: alternative (a, pos) *)
          if (I32.gte vsp stack_cap) {
            post_stack c vpc vpos vsp vrt rv sk j st o rv;
            GR.free gj;
            GR.free gst;
            return (-15l)
          };
          let a = o.a;
          let e = { tag = 0l; a = a; b = vpos; c = 0l };
          stack.(idx stack vsp) <- e;
          let sp' = I32.add vsp 1l;
          let pc' = I32.add vpc 1l;
          step_push c vpc vpos vsp vrt rv sk j st o pc' sp' e;
          sp := sp';
          pc := pc';
          advance gj gst c j st;
        }
        2l -> {
          (* JUMP a *)
          step_jump c vpc vpos vsp vrt rv sk j st o;
          pc := o.a;
          advance gj gst c j st;
        }
        4l -> {
          (* MEM_START a: start := pos, end kept *)
          group_ok c vpc o;
          let a = o.a;
          regs.(idx regs (I32.sub (I32.mul 2l a) 2l)) <- vpos;
          let pc' = I32.add vpc 1l;
          step_memstart c vpc vpos vsp vrt rv sk j st o pc';
          pc := pc';
          advance gj gst c j st;
        }
        5l -> {
          (* MEM_START_PUSH a: save (start, end), then start := pos, end := None *)
          if (I32.gte vsp stack_cap) {
            post_stack c vpc vpos vsp vrt rv sk j st o rv;
            GR.free gj;
            GR.free gst;
            return (-15l)
          };
          group_ok c vpc o;
          let a = o.a;
          let s0 = regs.(idx regs (I32.sub (I32.mul 2l a) 2l));
          let e0 = regs.(idx regs (I32.sub (I32.mul 2l a) 1l));
          let e = { tag = 1l; a = a; b = s0; c = e0 };
          stack.(idx stack vsp) <- e;
          let sp' = I32.add vsp 1l;
          regs.(idx regs (I32.sub (I32.mul 2l a) 2l)) <- vpos;
          regs.(idx regs (I32.sub (I32.mul 2l a) 1l)) <- (-1l);
          let pc' = I32.add vpc 1l;
          step_memstartpush c vpc vpos vsp vrt rv sk j st o pc' sp' e;
          sp := sp';
          pc := pc';
          advance gj gst c j st;
        }
        6l -> {
          (* MEM_END a: end := pos, start kept *)
          group_ok c vpc o;
          let a = o.a;
          regs.(idx regs (I32.sub (I32.mul 2l a) 1l)) <- vpos;
          let pc' = I32.add vpc 1l;
          step_memend c vpc vpos vsp vrt rv sk j st o pc';
          pc := pc';
          advance gj gst c j st;
        }
        7l -> {
          (* EMPTY_START a: iteration start (a, pos) *)
          if (I32.gte vsp stack_cap) {
            post_stack c vpc vpos vsp vrt rv sk j st o rv;
            GR.free gj;
            GR.free gst;
            return (-15l)
          };
          let a = o.a;
          let e = { tag = 2l; a = a; b = vpos; c = 0l };
          stack.(idx stack vsp) <- e;
          let sp' = I32.add vsp 1l;
          let pc' = I32.add vpc 1l;
          step_emptystart c vpc vpos vsp vrt rv sk j st o pc' sp' e;
          sp := sp';
          pc := pc';
          advance gj gst c j st;
        }
        8l -> {
          (* EMPTY_END a: the innermost EMPTY_START with id a; at the same
             position, the iteration was empty: skip the next operation *)
          op_nonneg c vpc o;
          let a = o.a;
          let mut found = 0l;
          let mut p0 = 0l;
          let mut i = vsp;
          scan_zero sk (to_nat (I32.v a));
          while (I32.gt !i 0l)
            invariant live i
            invariant live found
            invariant live p0
            invariant pure (0 <= I32.v !i /\ I32.v !i <= I32.v vsp)
            requires (!found == 0l /\
                      empty_start (to_nat (I32.v a)) (abs_stack sk (I32.v vsp)) ==
                      empty_start (to_nat (I32.v a)) (abs_stack sk (I32.v !i)))
            ensures ((!found == 0l ==>
                        empty_start (to_nat (I32.v a)) (abs_stack sk (I32.v vsp)) == None) /\
                     (!found <> 0l ==>
                        I32.v !p0 >= 0 /\
                        empty_start (to_nat (I32.v a)) (abs_stack sk (I32.v vsp)) ==
                        Some (to_nat (I32.v !p0))))
          {
            let vi = !i;
            let i1 = I32.sub vi 1l;
            i := i1;
            scan_step sk (I32.v vi) (to_nat (I32.v a)) (I32.v vsp) c.n c.p c.ln;
            let ei = stack.(idx stack i1);
            let tag = ei.tag;
            if (tag = 2l) {
              let b = ei.a;
              if (b = a) {
                assert (pure (eget sk (I32.v vi - 1) == ei /\ I32.v ei.a == to_nat (I32.v a)));
                p0 := ei.b;
                found := 1l;
                break
              }
            }
          };
          let vfound = !found;
          let vp0 = !p0;
          if (vfound <> 0l) {
            if (vp0 = vpos) {
              pc := I32.add vpc 2l;
            } else {
              pc := I32.add vpc 1l;
            }
          } else {
            pc := I32.add vpc 1l;
          };
          let pc' = !pc;
          step_emptyend c vpc vpos vsp vrt rv sk j st o (vfound <> 0l) vp0 pc';
          advance gj gst c j st;
        }
        9l -> {
          (* END: report groups whose start and end are both set; the match length *)
          end_match c vpc vpos vsp vrt rv sk j st o;
          normalize regs nregs;
          with rvf. assert (pts_to regs rvf);
          let r = I32.sub vpos start;
          post_match c j vpos r rv rvf;
          GR.free gj;
          GR.free gst;
          return r
        }
        _ -> {
          (* FAIL (3) *)
          fail_op c vpc vpos vsp vrt rv sk j st o;
          failed := 1l;
        }
      }
    } else {
      (* outside the code: as OP_FAIL *)
      fail_oob c vpc vpos vsp vrt rv sk j st;
      failed := 1l;
    };
    let vf = !failed;
    if (vf <> 0l) {
      with vpc1 vpos1 vsp1 rv1 sk1 (j1: nat) (st1: state).
        assert (pts_to pc vpc1 ** pts_to pos vpos1 ** pts_to sp vsp1 **
                pts_to regs rv1 ** pts_to stack sk1 ** GR.pts_to gj j1 ** GR.pts_to gst st1 **
                pure (after_step c vpc1 vpos1 vsp1 vrt rv1 sk1 j1 st1 vf));
      (* STACK_POP, then CHECK_RETRY_LIMIT_IN_MATCH (regexec.c:4674-4677) *)
      fail_count c vpc1 vpos1 vsp1 vrt rv1 sk1 j1 st1;
      let rt1 = I32.add vrt 1l;
      if (I32.gte rt1 retry_limit) {
        post_retry c vpc1 vpos1 vsp1 vrt rv1 sk1 j1 st1 rv1;
        GR.free gj;
        GR.free gst;
        return (-17l)
      };
      (* pop to the first alternative, restoring saved captures and
         dropping iteration starts (#9's Vm.pop) *)
      pop_start c vpc1 vpos1 vsp1 vrt rv1 sk1 j1 st1;
      let gm = alloc_caps st1;
      let mut popping = 1l;
      while (!popping <> 0l)
        invariant exists* vp vsp2 vpc2 vpos2 rv2 (m2: mcaps).
          pts_to popping vp ** pts_to sp vsp2 ** pts_to pc vpc2 ** pts_to pos vpos2 **
          pts_to regs rv2 ** GR.pts_to gm m2 **
          pure (pop_inv c sk1 vsp2 rv2 m2 vp vpc2 vpos2 (pop (St?.stk st1) (St?.m st1)) /\
                I32.v vsp2 <= I32.v vsp1)
      {
        let vsp2 = !sp;
        with m2. assert (GR.pts_to gm m2);
        with rv2. assert (pts_to regs rv2);
        if (vsp2 = 0l) {
          pop_zero sk1 m2;
          post_nomatch c vpc1 vpos1 vsp1 vrt rv1 sk1 j1 st1 rv2;
          GR.free gm;
          GR.free gj;
          GR.free gst;
          return (-1l)            (* popped the OP_FINISH sentinel *)
        };
        let sp3 = I32.sub vsp2 1l;
        sp := sp3;
        pop_unfold sk1 (I32.v vsp2) m2 c.n c.p c.ln;
        let e = stack.(idx stack sp3);
        let tag = e.tag;
        if (tag = 0l) {
          pc := e.a;
          pos := e.b;
          popping := 0l;
        } else {
          if (tag = 1l) {
            let a = e.a;
            let s0 = e.b;
            let e0 = e.c;
            regs.(idx regs (I32.sub (I32.mul 2l a) 2l)) <- s0;
            regs.(idx regs (I32.sub (I32.mul 2l a) 1l)) <- e0;
            caps_restore rv2 c.n m2 (I32.v a) s0 e0;
            restore gm m2 (I32.v a) s0 e0;
          }
        }
      };
      with vsp4 vpc4 vpos4 rv4 (m4: mcaps).
        assert (pts_to sp vsp4 ** pts_to pc vpc4 ** pts_to pos vpos4 ** pts_to regs rv4 **
                GR.pts_to gm m4);
      (* vm_full.c stores retries before the pop; it is stored here, after
         it, because KaRaMeL 3384ecaf rejects a loop containing a return
         followed only by ghost code ("ETernary in stmt position",
         probe/Tern.fst).  The pop loop does not read retries. *)
      retries := rt1;
      fail_done c vpc1 vpos1 vsp1 vrt rv1 sk1 j1 st1 vpc4 vpos4 vsp4 rt1 rv4 m4;
      GR.free gm;
      advance gj gst c j1 st1;
    }
  };
  unreachable ()
}
#pop-options
