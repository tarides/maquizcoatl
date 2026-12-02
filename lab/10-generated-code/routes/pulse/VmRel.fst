module VmRel
(* Experiment #10, P4, stack C: the pure layer of the Pulse VM
   (VmPulse.fst).  It relates the C data (VmTypes) to experiment #9's
   lists (lab/09-representative-proof/fstar/Syntax.fst, Vm.fst) and to
   the statement vm_post (vm/fstar/Spec.fst), and proves one lemma per
   case of vm/vm_full.c.  Nothing here is extracted. *)
open Syntax
open Vm
open Spec
open VmTypes
module I32 = FStar.Int32
module U8 = FStar.UInt8
module Seq = FStar.Seq

#set-options "--fuel 1 --ifuel 1 --z3rlimit 20"

(* ------------------------------------------------------------------
   Views of the C arrays as #9's lists *)

let rec bytes_from (v: Seq.seq U8.t) (i: nat{i <= Seq.length v})
  : Tot (list int) (decreases (Seq.length v - i)) =
  if i = Seq.length v then [] else U8.v (Seq.index v i) :: bytes_from v (i + 1)

(* the pool, as decode reads it *)
let pool_of (v: Seq.seq U8.t) : list int = bytes_from v 0

(* the subject, as #9's VM reads it *)
let subj_of (v: Seq.seq U8.t) : list nat = nat_of (pool_of v)

let op_t (o: vm_op) : operation = (I32.v o.opcode, I32.v o.a, I32.v o.b)

let rec ops_from (v: Seq.seq vm_op) (i: nat{i <= Seq.length v})
  : Tot (list operation) (decreases (Seq.length v - i)) =
  if i = Seq.length v then [] else op_t (Seq.index v i) :: ops_from v (i + 1)

let ops_of (v: Seq.seq vm_op) : list operation = ops_from v 0

(* total reads (out of range: -1, or a dummy entry) *)
let rget (rv: Seq.seq I32.t) (i: int) : I32.t =
  if 0 <= i && i < Seq.length rv then Seq.index rv i else (-1l)

let dummy : vm_entry = { tag = 0l; a = 0l; b = 0l; c = 0l }

let eget (sk: Seq.seq vm_entry) (i: int) : vm_entry =
  if 0 <= i && i < Seq.length sk then Seq.index sk i else dummy

(* a capture half: -1 (any negative) is None *)
let dec (x: I32.t) : option nat = if I32.v x < 0 then None else Some (I32.v x)

(* regs represents #9's captures for groups 1..n *)
let caps_rel (rv: Seq.seq I32.t) (n: nat) (m: mcaps) : prop =
  Seq.length rv == 2 * n /\
  (forall (k: nat). {:pattern (mget k m)}
     1 <= k /\ k <= n ==>
     mget k m == (dec (rget rv (2 * k - 2)), dec (rget rv (2 * k - 1))))

(* every regs cell is -1 or a position *)
let regs_ok (rv: Seq.seq I32.t) : prop =
  forall (i: nat). {:pattern (rget rv i)} i < Seq.length rv ==> I32.v (rget rv i) >= -1

let abs_entry (e: vm_entry) : entry =
  if e.tag = 0l then EAlt (to_nat (I32.v e.a)) (to_nat (I32.v e.b))
  else if e.tag = 1l then EMemStart (to_nat (I32.v e.a)) (dec e.b, dec e.c)
  else EEmptyStart (to_nat (I32.v e.a)) (to_nat (I32.v e.b))

(* entries 0..n-1 of the array, top first, on the EFinish sentinel *)
let rec abs_stack (sk: Seq.seq vm_entry) (n: int)
  : Tot (list entry) (decreases (if n < 0 then 0 else n)) =
  if n <= 0 then [EFinish] else abs_entry (eget sk (n - 1)) :: abs_stack sk (n - 1)

let wf_entry (e: vm_entry) (n p ln: int) : prop =
  (e.tag == 0l /\ 0 <= I32.v e.a /\ p <= I32.v e.b /\ I32.v e.b <= ln) \/
  (e.tag == 1l /\ 1 <= I32.v e.a /\ I32.v e.a <= n /\ I32.v e.b >= -1 /\ I32.v e.c >= -1) \/
  (e.tag == 2l /\ 0 <= I32.v e.a /\ p <= I32.v e.b /\ I32.v e.b <= ln)

let wf_stack (sk: Seq.seq vm_entry) (sp: int) (n p ln: int) : prop =
  sp <= Seq.length sk /\
  (forall (i: nat). {:pattern (eget sk i)} i < sp ==> wf_entry (eget sk i) n p ln)

(* ------------------------------------------------------------------
   The call's context and the main loop invariant *)

noeq type ctx = {
  codev: Seq.seq vm_op;
  poolv: Seq.seq U8.t;
  sv: Seq.seq U8.t;
  cs: list instr;
  n: nat;       (* nregs *)
  p: nat;       (* start *)
  ln: nat;      (* len *)
  cap: nat;     (* stack_cap *)
  lim: nat;     (* retry_limit *)
}

let s_of (c: ctx) : list nat = subj_of c.sv

(* group operands of MEM_START, MEM_START_PUSH, MEM_END are in 1..n
   (vm/DESIGN.md 6.3) *)
let groups_ok (v: Seq.seq vm_op) (n: int) : prop =
  forall (i: nat). {:pattern (Seq.index v i)}
    i < Seq.length v ==>
    ((Seq.index v i).opcode == 4l \/ (Seq.index v i).opcode == 5l \/
     (Seq.index v i).opcode == 6l) ==>
    1 <= I32.v (Seq.index v i).a /\ I32.v (Seq.index v i).a <= n

let ctx_ok (c: ctx) : prop =
  decode (pool_of c.poolv) (ops_of c.codev) == Some c.cs /\
  Seq.length c.codev < max_int /\
  Seq.length c.poolv <= max_int /\
  Seq.length c.sv == c.ln /\ c.ln <= max_int /\ c.p <= c.ln /\
  2 * c.n <= max_int /\ c.cap <= max_int /\ 1 <= c.lim /\ c.lim <= max_int /\
  groups_ok c.codev c.n

(* the C state represents #9's state st *)
let rel (c: ctx) (pc pos sp: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
        (st: state) : prop =
  St?.pc st == I32.v pc /\ St?.pos st == I32.v pos /\
  St?.stk st == abs_stack sk (I32.v sp) /\ caps_rel rv c.n (St?.m st)

let rec exec (j: nat) (cs: list instr) (s: list nat) (st: state)
  : Tot (option state) (decreases j) =
  if j = 0 then Some st
  else match step cs s st with
       | Next st' -> exec (j - 1) cs s st'
       | Halt _ -> None

let main_inv (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
             (j: nat) (st: state) : prop =
  ctx_ok c /\
  0 <= I32.v pc /\ c.p <= I32.v pos /\ I32.v pos <= c.ln /\
  0 <= I32.v sp /\ I32.v sp <= c.cap /\ 0 <= I32.v rt /\ I32.v rt < c.lim /\
  Seq.length sk == c.cap /\ Seq.length rv == 2 * c.n /\ regs_ok rv /\
  wf_stack sk (I32.v sp) c.n c.p c.ln /\
  exec j c.cs (s_of c) (init c.p) == Some st /\
  rel c pc pos sp rv sk st /\
  I32.v rt == retries j c.cs (s_of c) (init c.p)

let next_of (o: outcome) : state = match o with Next st -> st | Halt _ -> init 0

(* the fetched operation *)
let fetched (c: ctx) (pc: I32.t) (o: vm_op) : prop =
  0 <= I32.v pc /\ I32.v pc < Seq.length c.codev /\ Seq.index c.codev (I32.v pc) == o

(* ------------------------------------------------------------------
   List facts *)

let rec length_bytes_from (v: Seq.seq U8.t) (i: nat{i <= Seq.length v})
  : Lemma (ensures length (bytes_from v i) == Seq.length v - i)
          (decreases (Seq.length v - i)) =
  if i = Seq.length v then () else length_bytes_from v (i + 1)

let rec nth_bytes_from (v: Seq.seq U8.t) (i: nat{i <= Seq.length v}) (k: nat)
  : Lemma (ensures nth (bytes_from v i) k ==
                   (if i + k < Seq.length v then Some (U8.v (Seq.index v (i + k))) else None))
          (decreases (Seq.length v - i)) =
  if i = Seq.length v then ()
  else if k = 0 then ()
  else nth_bytes_from v (i + 1) (k - 1)

let rec length_ops_from (v: Seq.seq vm_op) (i: nat{i <= Seq.length v})
  : Lemma (ensures length (ops_from v i) == Seq.length v - i)
          (decreases (Seq.length v - i)) =
  if i = Seq.length v then () else length_ops_from v (i + 1)

let rec nth_ops_from (v: Seq.seq vm_op) (i: nat{i <= Seq.length v}) (k: nat)
  : Lemma (ensures nth (ops_from v i) k ==
                   (if i + k < Seq.length v then Some (op_t (Seq.index v (i + k))) else None))
          (decreases (Seq.length v - i)) =
  if i = Seq.length v then ()
  else if k = 0 then ()
  else nth_ops_from v (i + 1) (k - 1)

let rec nth_skipn (#a: Type) (n: nat) (l: list a) (k: nat)
  : Lemma (ensures nth (skipn n l) k == nth l (n + k)) (decreases n) =
  if n = 0 then ()
  else match l with
       | [] -> ()
       | _ :: t -> nth_skipn (n - 1) t k

let rec length_skipn (#a: Type) (n: nat) (l: list a)
  : Lemma (ensures length (skipn n l) == (if n <= length l then length l - n else 0))
          (decreases n) =
  if n = 0 then ()
  else match l with
       | [] -> ()
       | _ :: t -> length_skipn (n - 1) t

let rec nth_firstn (#a: Type) (n: nat) (l: list a) (k: nat)
  : Lemma (ensures nth (firstn n l) k == (if k < n then nth l k else None)) (decreases n) =
  if n = 0 then ()
  else match l with
       | [] -> ()
       | _ :: t -> if k = 0 then () else nth_firstn (n - 1) t (k - 1)

let rec length_firstn (#a: Type) (n: nat) (l: list a)
  : Lemma (ensures length (firstn n l) == (if n <= length l then n else length l))
          (decreases n) =
  if n = 0 then ()
  else match l with
       | [] -> ()
       | _ :: t -> length_firstn (n - 1) t

let rec nth_nat_of (l: list int) (k: nat)
  : Lemma (ensures nth (nat_of l) k ==
                   (match nth l k with Some x -> Some (to_nat x) | None -> None)) =
  match l with
  | [] -> ()
  | _ :: t -> if k = 0 then () else nth_nat_of t (k - 1)

let rec length_nat_of (l: list int)
  : Lemma (ensures length (nat_of l) == length l) =
  match l with [] -> () | _ :: t -> length_nat_of t

#push-options "--fuel 2"
let rec skipn_cons (#a: Type) (l: list a) (i: nat)
  : Lemma (requires i < length l)
          (ensures Some? (nth l i) /\ skipn i l == Some?.v (nth l i) :: skipn (i + 1) l)
          (decreases i) =
  match l with
  | _ :: t -> if i = 0 then () else skipn_cons t (i - 1)
#pop-options

let rec skipn_all (#a: Type) (l: list a)
  : Lemma (ensures skipn (length l) l == []) =
  match l with [] -> () | _ :: t -> skipn_all t

let rec nth_ge (#a: Type) (l: list a) (k: nat)
  : Lemma (requires k >= length l) (ensures nth l k == None) =
  match l with [] -> () | _ :: t -> nth_ge t (k - 1)

let rec is_prefix_length (l s: list nat)
  : Lemma (requires is_prefix l s) (ensures length l <= length s) =
  match l, s with
  | [], _ -> ()
  | _ :: l', _ :: s' -> is_prefix_length l' s'

let rec decode_nth (pool: list int) (ops: list operation) (cs: list instr) (k: nat)
  : Lemma (requires decode pool ops == Some cs)
          (ensures length cs == length ops /\
                   (k < length ops ==>
                      Some? (nth ops k) /\
                      nth cs k == decode_op pool (Some?.v (nth ops k)) /\
                      Some? (nth cs k)))
          (decreases ops) =
  match ops with
  | [] -> ()
  | o :: t ->
    (match decode_op pool o, decode pool t with
     | Some i, Some rest -> decode_nth pool t rest (if k = 0 then 0 else k - 1)
     | _, _ -> ())

(* ------------------------------------------------------------------
   #9's run, one step at a time *)

#push-options "--fuel 2"
let rec exec_snoc (j: nat) (cs: list instr) (s: list nat) (st0 st st': state)
  : Lemma (requires exec j cs s st0 == Some st /\ step cs s st == Next st')
          (ensures exec (j + 1) cs s st0 == Some st') (decreases j) =
  if j = 0 then ()
  else match step cs s st0 with
       | Next st1 -> exec_snoc (j - 1) cs s st1 st st'

let rec run_snoc (j: nat) (cs: list instr) (s: list nat) (st0 st: state) (r: option (nat & mcaps))
  : Lemma (requires exec j cs s st0 == Some st /\ step cs s st == Halt r)
          (ensures run (j + 1) cs s st0 == Some r) (decreases j) =
  if j = 0 then ()
  else match step cs s st0 with
       | Next st1 -> run_snoc (j - 1) cs s st1 st r

let rec retries_snoc (j: nat) (cs: list instr) (s: list nat) (st0 st: state)
  : Lemma (requires exec j cs s st0 == Some st)
          (ensures retries (j + 1) cs s st0 ==
                   retries j cs s st0 + (if fail_step cs s st then 1 else 0))
          (decreases j) =
  if j = 0 then ()
  else match step cs s st0 with
       | Next st1 -> retries_snoc (j - 1) cs s st1 st

let rec maxdepth_ge (j: nat) (cs: list instr) (s: list nat) (st0 st: state)
  : Lemma (requires exec j cs s st0 == Some st)
          (ensures depth st <= maxdepth j cs s st0) (decreases j) =
  if j = 0 then ()
  else match step cs s st0 with
       | Next st1 -> maxdepth_ge (j - 1) cs s st1 st
#pop-options

(* ------------------------------------------------------------------
   Stack facts *)

#push-options "--fuel 2"
let rec abs_stack_length (sk: Seq.seq vm_entry) (n: nat)
  : Lemma (ensures length (abs_stack sk n) == n + 1) (decreases n) =
  if n = 0 then () else abs_stack_length sk (n - 1)
#pop-options

let rec abs_stack_upd (sk: Seq.seq vm_entry) (n: nat) (i: nat) (e: vm_entry)
  : Lemma (requires n <= i /\ i < Seq.length sk)
          (ensures abs_stack (Seq.upd sk i e) n == abs_stack sk n) (decreases n) =
  if n = 0 then () else abs_stack_upd sk (n - 1) i e

let push_stack (sk: Seq.seq vm_entry) (sp: nat) (e: vm_entry)
  : Lemma (requires sp < Seq.length sk)
          (ensures abs_stack (Seq.upd sk sp e) (sp + 1) == abs_entry e :: abs_stack sk sp /\
                   (forall (i: nat). i < sp ==> eget (Seq.upd sk sp e) i == eget sk i) /\
                   eget (Seq.upd sk sp e) sp == e) =
  abs_stack_upd sk sp sp e

let wf_push (sk: Seq.seq vm_entry) (sp: nat) (e: vm_entry) (n p ln: int)
  : Lemma (requires sp < Seq.length sk /\ wf_stack sk sp n p ln /\ wf_entry e n p ln)
          (ensures wf_stack (Seq.upd sk sp e) (sp + 1) n p ln) =
  push_stack sk sp e

(* ------------------------------------------------------------------
   Capture facts *)

let rget_upd (rv: Seq.seq I32.t) (i: nat) (x: I32.t) (t: int)
  : Lemma (requires i < Seq.length rv)
          (ensures rget (Seq.upd rv i x) t == (if t = i then x else rget rv t))
          [SMTPat (rget (Seq.upd rv i x) t)] = ()

let mget_mset (k k': nat) (v: option nat & option nat) (m: mcaps)
  : Lemma (ensures mget k' (mset k v m) == (if k' = k then v else mget k' m))
          [SMTPat (mget k' (mset k v m))] = ()

(* group k gets (s0, e0) *)
let caps_set (rv: Seq.seq I32.t) (n: nat) (m: mcaps) (k: nat) (s0 e0: I32.t)
  : Lemma (requires caps_rel rv n m /\ 1 <= k /\ k <= n)
          (ensures caps_rel (Seq.upd (Seq.upd rv (2 * k - 2) s0) (2 * k - 1) e0) n
                            (mset k (dec s0, dec e0) m)) =
  let rv' = Seq.upd (Seq.upd rv (2 * k - 2) s0) (2 * k - 1) e0 in
  let m' = mset k (dec s0, dec e0) m in
  introduce forall (k': nat). 1 <= k' /\ k' <= n ==>
      mget k' m' == (dec (rget rv' (2 * k' - 2)), dec (rget rv' (2 * k' - 1)))
  with introduce _ ==> _
  with (if k' = k then () else assert (mget k' m == (dec (rget rv (2 * k' - 2)), dec (rget rv (2 * k' - 1)))))

(* only the start of group k changes *)
let caps_set_start (rv: Seq.seq I32.t) (n: nat) (m: mcaps) (k: nat) (s0: I32.t)
  : Lemma (requires caps_rel rv n m /\ 1 <= k /\ k <= n)
          (ensures caps_rel (Seq.upd rv (2 * k - 2) s0) n
                            (mset k (dec s0, snd (mget k m)) m)) =
  let e0 = rget rv (2 * k - 1) in
  caps_set rv n m k s0 e0;
  assert (Seq.equal (Seq.upd (Seq.upd rv (2 * k - 2) s0) (2 * k - 1) e0) (Seq.upd rv (2 * k - 2) s0))

(* only the end of group k changes *)
let caps_set_end (rv: Seq.seq I32.t) (n: nat) (m: mcaps) (k: nat) (e0: I32.t)
  : Lemma (requires caps_rel rv n m /\ 1 <= k /\ k <= n)
          (ensures caps_rel (Seq.upd rv (2 * k - 1) e0) n
                            (mset k (fst (mget k m), dec e0) m)) =
  let s0 = rget rv (2 * k - 2) in
  caps_set rv n m k s0 e0;
  assert (Seq.equal (Seq.upd (Seq.upd rv (2 * k - 2) s0) (2 * k - 1) e0) (Seq.upd rv (2 * k - 1) e0))

(* ------------------------------------------------------------------
   Fetch and the string comparison *)

let fetch (c: ctx) (pc: I32.t) (o: vm_op)
  : Lemma (requires ctx_ok c /\ fetched c pc o)
          (ensures length c.cs == Seq.length c.codev /\
                   Some? (decode_op (pool_of c.poolv) (op_t o)) /\
                   nth c.cs (I32.v pc) == decode_op (pool_of c.poolv) (op_t o)) =
  decode_nth (pool_of c.poolv) (ops_of c.codev) c.cs (I32.v pc);
  length_ops_from c.codev 0;
  nth_ops_from c.codev 0 (I32.v pc)

let decode_len (c: ctx)
  : Lemma (requires ctx_ok c) (ensures length c.cs == Seq.length c.codev) =
  decode_nth (pool_of c.poolv) (ops_of c.codev) c.cs 0;
  length_ops_from c.codev 0

(* the string of a STR operation, and the subject from pos *)
let str_of (c: ctx) (o: vm_op) : list nat = nat_of (slice (pool_of c.poolv) (I32.v o.a) (I32.v o.b))
let txt_of (c: ctx) (pos: I32.t) : list nat = skipn (to_nat (I32.v pos)) (s_of c)

(* names for VmPulse, where `Syntax` is shadowed by F*'s own namespace *)
let instrs = list instr

(* the comparison loop: the whole string matches, and the rest from i matches *)
let str_ok (c: ctx) (o: vm_op) (pos: I32.t) : bool = is_prefix (str_of c o) (txt_of c pos)

let str_rest (c: ctx) (o: vm_op) (pos: I32.t) (i: int) : bool =
  is_prefix (skipn (to_nat i) (str_of c o)) (skipn (to_nat i) (txt_of c pos))

let str_facts (c: ctx) (pc: I32.t) (o: vm_op)
  : Lemma (requires ctx_ok c /\ fetched c pc o /\ o.opcode == 0l)
          (ensures 0 <= I32.v o.a /\ 0 <= I32.v o.b /\
                   I32.v o.a + I32.v o.b <= Seq.length c.poolv /\
                   length (str_of c o) == I32.v o.b /\
                   nth c.cs (I32.v pc) == Some (IStr (str_of c o))) =
  fetch c pc o;
  let pool = pool_of c.poolv in
  length_bytes_from c.poolv 0;
  let a = to_nat (I32.v o.a) in
  let b = to_nat (I32.v o.b) in
  length_skipn a pool;
  length_firstn b (skipn a pool);
  length_nat_of (firstn b (skipn a pool))

let str_nth (c: ctx) (o: vm_op) (k: nat)
  : Lemma (requires 0 <= I32.v o.a /\ 0 <= I32.v o.b /\
                    I32.v o.a + I32.v o.b <= Seq.length c.poolv /\ k < I32.v o.b)
          (ensures nth (str_of c o) k == Some (U8.v (Seq.index c.poolv (I32.v o.a + k)))) =
  let pool = pool_of c.poolv in
  let a = to_nat (I32.v o.a) in
  let b = to_nat (I32.v o.b) in
  nth_nat_of (firstn b (skipn a pool)) k;
  nth_firstn b (skipn a pool) k;
  nth_skipn a pool k;
  nth_bytes_from c.poolv 0 (a + k)

let txt_facts (c: ctx) (pos: I32.t) (k: nat)
  : Lemma (requires Seq.length c.sv == c.ln /\ 0 <= I32.v pos /\ I32.v pos <= c.ln)
          (ensures length (txt_of c pos) == c.ln - I32.v pos /\
                   (I32.v pos + k < c.ln ==>
                      nth (txt_of c pos) k == Some (U8.v (Seq.index c.sv (I32.v pos + k))))) =
  let l = pool_of c.sv in
  length_bytes_from c.sv 0;
  length_nat_of l;
  length_skipn (I32.v pos) (nat_of l);
  nth_skipn (I32.v pos) (nat_of l) k;
  nth_nat_of l (I32.v pos + k);
  nth_bytes_from c.sv 0 (I32.v pos + k)

(* one byte of the comparison loop *)
let str_step (c: ctx) (o: vm_op) (pos: I32.t) (i: nat)
  : Lemma (requires Seq.length c.sv == c.ln /\ 0 <= I32.v pos /\
                    0 <= I32.v o.a /\ 0 <= I32.v o.b /\
                    I32.v o.a + I32.v o.b <= Seq.length c.poolv /\
                    length (str_of c o) == I32.v o.b /\
                    I32.v o.b <= c.ln - I32.v pos /\ i < I32.v o.b)
          (ensures is_prefix (skipn i (str_of c o)) (skipn i (txt_of c pos)) ==
                   (Seq.index c.sv (I32.v pos + i) = Seq.index c.poolv (I32.v o.a + i) &&
                    is_prefix (skipn (i + 1) (str_of c o)) (skipn (i + 1) (txt_of c pos)))) =
  let x = Seq.index c.poolv (I32.v o.a + i) in
  let y = Seq.index c.sv (I32.v pos + i) in
  str_nth c o i;
  txt_facts c pos i;
  skipn_cons (str_of c o) i;
  skipn_cons (txt_of c pos) i;
  if U8.v x = U8.v y then U8.v_inj x y

let str_end (c: ctx) (o: vm_op) (pos: I32.t)
  : Lemma (requires length (str_of c o) == I32.v o.b)
          (ensures is_prefix (skipn (I32.v o.b) (str_of c o)) (skipn (I32.v o.b) (txt_of c pos))) =
  skipn_all (str_of c o)

let str_short (c: ctx) (o: vm_op) (pos: I32.t)
  : Lemma (requires Seq.length c.sv == c.ln /\ 0 <= I32.v pos /\ I32.v pos <= c.ln /\
                    length (str_of c o) == I32.v o.b /\ I32.v o.b > c.ln - I32.v pos)
          (ensures not (is_prefix (str_of c o) (txt_of c pos))) =
  txt_facts c pos 0;
  if is_prefix (str_of c o) (txt_of c pos) then is_prefix_length (str_of c o) (txt_of c pos)

(* ------------------------------------------------------------------
   Initial state *)

let init_inv (c: ctx) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry) (start: I32.t)
  : Lemma (requires ctx_ok c /\ I32.v start == c.p /\
                    Seq.length rv == 2 * c.n /\ Seq.length sk == c.cap /\
                    (forall (t: nat). t < 2 * c.n ==> rget rv t == (-1l)))
          (ensures main_inv c 0l start 0l 0l rv sk 0 (init c.p)) =
  assert (forall (t: nat). {:pattern (rget rv t)} t < Seq.length rv ==> rget rv t == (-1l))

(* ------------------------------------------------------------------
   Successful steps: one lemma per case of vm_full.c *)

let next_inv (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
             (j: nat) (st st': state)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\
                    step c.cs (s_of c) st == Next st' /\
                    not (fail_step c.cs (s_of c) st))
          (ensures exec (j + 1) c.cs (s_of c) (init c.p) == Some st' /\
                   retries (j + 1) c.cs (s_of c) (init c.p) == I32.v rt /\
                   next_of (step c.cs (s_of c) st) == st') =
  exec_snoc j c.cs (s_of c) (init c.p) st st';
  retries_snoc j c.cs (s_of c) (init c.p) st

let step_str (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
             (j: nat) (st: state) (o: vm_op) (pc' pos': I32.t)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 0l /\
                    is_prefix (str_of c o) (txt_of c pos) /\
                    I32.v pc' == I32.v pc + 1 /\ I32.v pos' == I32.v pos + I32.v o.b)
          (ensures main_inv c pc' pos' sp rt rv sk (j + 1) (next_of (step c.cs (s_of c) st))) =
  str_facts c pc o;
  txt_facts c pos 0;
  is_prefix_length (str_of c o) (txt_of c pos);
  let St _ _ m stk = st in
  let st' = St (I32.v pc + 1) (I32.v pos + I32.v o.b) m stk in
  next_inv c pc pos sp rt rv sk j st st'

let step_push (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
              (j: nat) (st: state) (o: vm_op) (pc' sp': I32.t) (e: vm_entry)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 1l /\
                    I32.v sp < c.cap /\ e == { tag = 0l; a = o.a; b = pos; c = 0l } /\
                    I32.v pc' == I32.v pc + 1 /\ I32.v sp' == I32.v sp + 1)
          (ensures main_inv c pc' pos sp' rt rv (Seq.upd sk (I32.v sp) e) (j + 1)
                            (next_of (step c.cs (s_of c) st))) =
  fetch c pc o;
  push_stack sk (I32.v sp) e;
  wf_push sk (I32.v sp) e c.n c.p c.ln;
  let St _ _ m stk = st in
  let st' = St (I32.v pc + 1) (I32.v pos) m (EAlt (I32.v o.a) (I32.v pos) :: stk) in
  next_inv c pc pos sp rt rv sk j st st'

let step_jump (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
              (j: nat) (st: state) (o: vm_op)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 2l)
          (ensures main_inv c o.a pos sp rt rv sk (j + 1) (next_of (step c.cs (s_of c) st))) =
  fetch c pc o;
  let St _ _ m stk = st in
  let st' = St (I32.v o.a) (I32.v pos) m stk in
  next_inv c pc pos sp rt rv sk j st st'

let group_ok (c: ctx) (pc: I32.t) (o: vm_op)
  : Lemma (requires ctx_ok c /\ fetched c pc o /\
                    (o.opcode == 4l \/ o.opcode == 5l \/ o.opcode == 6l))
          (ensures 1 <= I32.v o.a /\ I32.v o.a <= c.n) = ()

let step_memstart (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
                  (j: nat) (st: state) (o: vm_op) (pc': I32.t)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 4l /\
                    1 <= I32.v o.a /\ I32.v o.a <= c.n /\ I32.v pc' == I32.v pc + 1)
          (ensures main_inv c pc' pos sp rt (Seq.upd rv (2 * I32.v o.a - 2) pos) sk (j + 1)
                            (next_of (step c.cs (s_of c) st))) =
  fetch c pc o;
  let k = I32.v o.a in
  let St _ _ m stk = st in
  let (_, e) = mget k m in
  caps_set_start rv c.n m k pos;
  let st' = St (I32.v pc + 1) (I32.v pos) (mset k (Some (I32.v pos), e) m) stk in
  next_inv c pc pos sp rt rv sk j st st'

let step_memstartpush (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
                      (j: nat) (st: state) (o: vm_op) (pc' sp': I32.t) (e: vm_entry)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 5l /\
                    1 <= I32.v o.a /\ I32.v o.a <= c.n /\ I32.v sp < c.cap /\
                    e == { tag = 1l; a = o.a; b = rget rv (2 * I32.v o.a - 2);
                           c = rget rv (2 * I32.v o.a - 1) } /\
                    I32.v pc' == I32.v pc + 1 /\ I32.v sp' == I32.v sp + 1)
          (ensures main_inv c pc' pos sp' rt
                     (Seq.upd (Seq.upd rv (2 * I32.v o.a - 2) pos) (2 * I32.v o.a - 1) (-1l))
                     (Seq.upd sk (I32.v sp) e) (j + 1) (next_of (step c.cs (s_of c) st))) =
  fetch c pc o;
  push_stack sk (I32.v sp) e;
  wf_push sk (I32.v sp) e c.n c.p c.ln;
  let k = I32.v o.a in
  let St _ _ m stk = st in
  caps_set rv c.n m k pos (-1l);
  let st' = St (I32.v pc + 1) (I32.v pos) (mset k (Some (I32.v pos), None) m)
               (EMemStart k (mget k m) :: stk) in
  next_inv c pc pos sp rt rv sk j st st'

let step_memend (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
                (j: nat) (st: state) (o: vm_op) (pc': I32.t)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 6l /\
                    1 <= I32.v o.a /\ I32.v o.a <= c.n /\ I32.v pc' == I32.v pc + 1)
          (ensures main_inv c pc' pos sp rt (Seq.upd rv (2 * I32.v o.a - 1) pos) sk (j + 1)
                            (next_of (step c.cs (s_of c) st))) =
  fetch c pc o;
  let k = I32.v o.a in
  let St _ _ m stk = st in
  let (b, _) = mget k m in
  caps_set_end rv c.n m k pos;
  let st' = St (I32.v pc + 1) (I32.v pos) (mset k (b, Some (I32.v pos)) m) stk in
  next_inv c pc pos sp rt rv sk j st st'

let step_emptystart (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
                    (j: nat) (st: state) (o: vm_op) (pc' sp': I32.t) (e: vm_entry)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 7l /\
                    I32.v sp < c.cap /\ e == { tag = 2l; a = o.a; b = pos; c = 0l } /\
                    I32.v pc' == I32.v pc + 1 /\ I32.v sp' == I32.v sp + 1)
          (ensures main_inv c pc' pos sp' rt rv (Seq.upd sk (I32.v sp) e) (j + 1)
                            (next_of (step c.cs (s_of c) st))) =
  fetch c pc o;
  push_stack sk (I32.v sp) e;
  wf_push sk (I32.v sp) e c.n c.p c.ln;
  let St _ _ m stk = st in
  let st' = St (I32.v pc + 1) (I32.v pos) m (EEmptyStart (I32.v o.a) (I32.v pos) :: stk) in
  next_inv c pc pos sp rt rv sk j st st'

(* the operand of PUSH, JUMP, EMPTY_START, EMPTY_END is non-negative *)
let op_nonneg (c: ctx) (pc: I32.t) (o: vm_op)
  : Lemma (requires ctx_ok c /\ fetched c pc o /\
                    (o.opcode == 1l \/ o.opcode == 2l \/ o.opcode == 7l \/ o.opcode == 8l))
          (ensures 0 <= I32.v o.a) =
  fetch c pc o

(* EMPTY_END's scan from the top of the stack *)
let scan_step (sk: Seq.seq vm_entry) (i: nat) (id: nat) (sp: int) (n: int) (p: nat) (ln: int)
  : Lemma (requires 0 < i /\ i <= sp /\ wf_stack sk sp n p ln)
          (ensures ((eget sk (i - 1)).tag = 2l ==> I32.v (eget sk (i - 1)).b >= 0) /\
                   empty_start id (abs_stack sk i) ==
                   (if (eget sk (i - 1)).tag = 2l && I32.v (eget sk (i - 1)).a = id
                    then Some (to_nat (I32.v (eget sk (i - 1)).b))
                    else empty_start id (abs_stack sk (i - 1)))) =
  assert (wf_entry (eget sk (i - 1)) n p ln)

#push-options "--fuel 2"
let scan_zero (sk: Seq.seq vm_entry) (id: nat)
  : Lemma (ensures empty_start id (abs_stack sk 0) == None) = ()
#pop-options

let step_emptyend (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
                  (j: nat) (st: state) (o: vm_op) (found: bool) (p0: I32.t) (pc': I32.t)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 8l /\
                    (found ==> I32.v p0 >= 0) /\
                    empty_start (to_nat (I32.v o.a)) (abs_stack sk (I32.v sp)) ==
                      (if found then Some (to_nat (I32.v p0)) else None) /\
                    I32.v pc' == (if found && p0 = pos then I32.v pc + 2 else I32.v pc + 1))
          (ensures main_inv c pc' pos sp rt rv sk (j + 1) (next_of (step c.cs (s_of c) st))) =
  fetch c pc o;
  let St _ _ m stk = st in
  let st' = St (I32.v pc') (I32.v pos) m stk in
  next_inv c pc pos sp rt rv sk j st st'

(* ------------------------------------------------------------------
   Failing steps *)

let fail_oob (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
             (j: nat) (st: state)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ I32.v pc >= Seq.length c.codev)
          (ensures fail_step c.cs (s_of c) st) =
  decode_len c;
  nth_ge c.cs (I32.v pc)

let fail_str (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
             (j: nat) (st: state) (o: vm_op)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 0l /\
                    not (is_prefix (str_of c o) (txt_of c pos)))
          (ensures fail_step c.cs (s_of c) st) =
  str_facts c pc o

let fail_op (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
            (j: nat) (st: state) (o: vm_op)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\
                    o.opcode <> 0l /\ o.opcode <> 1l /\ o.opcode <> 2l /\ o.opcode <> 4l /\
                    o.opcode <> 5l /\ o.opcode <> 6l /\ o.opcode <> 7l /\ o.opcode <> 8l /\
                    o.opcode <> 9l)
          (ensures fail_step c.cs (s_of c) st) =
  fetch c pc o

(* a failing step: one more retry, and #9's fail *)
let fail_count (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
               (j: nat) (st: state)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fail_step c.cs (s_of c) st)
          (ensures retries (j + 1) c.cs (s_of c) (init c.p) == I32.v rt + 1 /\
                   step c.cs (s_of c) st == fail (St?.stk st) (St?.m st)) =
  retries_snoc j c.cs (s_of c) (init c.p) st

(* one entry of the pop loop (#9's Vm.pop) *)
let pop_unfold (sk: Seq.seq vm_entry) (sp: nat) (m: mcaps) (n p ln: int)
  : Lemma (requires 0 < sp /\ wf_stack sk sp n p ln)
          (ensures (let e = eget sk (sp - 1) in
                    wf_entry e n p ln /\
                    pop (abs_stack sk sp) m ==
                      (if e.tag = 0l then Some (St (to_nat (I32.v e.a)) (to_nat (I32.v e.b)) m (abs_stack sk (sp - 1)))
                       else if e.tag = 1l then pop (abs_stack sk (sp - 1)) (mset (to_nat (I32.v e.a)) (dec e.b, dec e.c) m)
                       else pop (abs_stack sk (sp - 1)) m))) =
  assert (wf_entry (eget sk (sp - 1)) n p ln)

let pop_zero (sk: Seq.seq vm_entry) (m: mcaps)
  : Lemma (ensures pop (abs_stack sk 0) m == None) = ()

let caps_restore (rv: Seq.seq I32.t) (n: nat) (m: mcaps) (k: nat) (s0 e0: I32.t)
  : Lemma (requires caps_rel rv n m /\ regs_ok rv /\ 1 <= k /\ k <= n /\
                    I32.v s0 >= -1 /\ I32.v e0 >= -1)
          (ensures (let rv' = Seq.upd (Seq.upd rv (2 * k - 2) s0) (2 * k - 1) e0 in
                    caps_rel rv' n (mset k (dec s0, dec e0) m) /\ regs_ok rv' /\
                    Seq.length rv' == 2 * n)) =
  caps_set rv n m k s0 e0

(* the pop loop's state *)
let pop_inv (c: ctx) (sk: Seq.seq vm_entry) (sp: I32.t) (rv: Seq.seq I32.t) (m: mcaps)
            (popping pc pos: I32.t) (target: option state) : prop =
  0 <= I32.v sp /\ wf_stack sk (I32.v sp) c.n c.p c.ln /\
  Seq.length rv == 2 * c.n /\ regs_ok rv /\ caps_rel rv c.n m /\
  (popping <> 0l ==> pop (abs_stack sk (I32.v sp)) m == target) /\
  (popping == 0l ==> 0 <= I32.v pc /\ c.p <= I32.v pos /\ I32.v pos <= c.ln /\
                     target == Some (St (to_nat (I32.v pc)) (to_nat (I32.v pos)) m
                                       (abs_stack sk (I32.v sp))))

let pop_start (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
              (j: nat) (st: state)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st)
          (ensures pop_inv c sk sp rv (St?.m st) 1l pc pos (pop (St?.stk st) (St?.m st))) = ()

(* the pop reached an alternative: the next state *)
let fail_done (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
              (j: nat) (st: state)
              (pc' pos' sp' rt': I32.t) (rv': Seq.seq I32.t) (m': mcaps)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fail_step c.cs (s_of c) st /\
                    pop_inv c sk sp' rv' m' 0l pc' pos' (pop (St?.stk st) (St?.m st)) /\
                    I32.v sp' <= I32.v sp /\
                    I32.v rt' == I32.v rt + 1 /\ I32.v rt' < c.lim)
          (ensures main_inv c pc' pos' sp' rt' rv' sk (j + 1) (next_of (step c.cs (s_of c) st))) =
  fail_count c pc pos sp rt rv sk j st;
  let st' = St (to_nat (I32.v pc')) (to_nat (I32.v pos')) m' (abs_stack sk (I32.v sp')) in
  exec_snoc j c.cs (s_of c) (init c.p) st st'

(* ------------------------------------------------------------------
   Results *)

(* group k is unset (-1, -1) or set (two positions) *)
let normal_at (rv: Seq.seq I32.t) (k: nat) : prop =
  (rget rv (2 * k - 2) == (-1l) /\ rget rv (2 * k - 1) == (-1l)) \/
  (I32.v (rget rv (2 * k - 2)) >= 0 /\ I32.v (rget rv (2 * k - 1)) >= 0)

let regs_normal (rv: Seq.seq I32.t) (n: nat) : prop =
  forall (k: nat). 1 <= k /\ k <= n ==> normal_at rv k

(* group k read back from regs: unset unless both halves are set *)
let span_at (rv: Seq.seq I32.t) (k: nat) : span =
  match dec (rget rv (2 * k - 2)), dec (rget rv (2 * k - 1)) with
  | Some a, Some b -> Some (a, b)
  | _, _ -> None

let rec spans_from (rv: Seq.seq I32.t) (k n: nat) : Tot (list span) (decreases n) =
  if n = 0 then [] else span_at rv k :: spans_from rv (k + 1) (n - 1)

(* the region vm_match reports for groups 1..n *)
let spans_of (rv: Seq.seq I32.t) (n: nat) : list span = spans_from rv 1 n

let rec region_spans (rv: Seq.seq I32.t) (nn: nat) (m: mcaps) (k n: nat)
  : Lemma (requires caps_rel rv nn m /\ 1 <= k /\ k + n <= nn + 1)
          (ensures region_from k n m == spans_from rv k n) (decreases n) =
  if n = 0 then () else region_spans rv nn m (k + 1) (n - 1)

let rec spans_ext (rv rv': Seq.seq I32.t) (k n: nat)
  : Lemma (requires forall (t: nat). k <= t /\ t < k + n ==> span_at rv' t == span_at rv t)
          (ensures spans_from rv' k n == spans_from rv k n) (decreases n) =
  if n = 0 then () else spans_ext rv rv' (k + 1) (n - 1)

(* END: the match, and its region *)
let end_match (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
              (j: nat) (st: state) (o: vm_op)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\ o.opcode == 9l)
          (ensures vm (j + 1) c.cs c.n (s_of c) c.p == Match (to_nat (I32.v pos)) (spans_of rv c.n)) =
  fetch c pc o;
  let St _ _ m _ = st in
  run_snoc j c.cs (s_of c) (init c.p) st (Some (I32.v pos, m));
  region_spans rv c.n m 1 c.n

let post_match (c: ctx) (j: nat) (pos r: I32.t) (rv rv': Seq.seq I32.t)
  : Lemma (requires vm (j + 1) c.cs c.n (s_of c) c.p == Match (to_nat (I32.v pos)) (spans_of rv c.n) /\
                    c.p <= I32.v pos /\ I32.v r == I32.v pos - c.p /\
                    (forall (t: nat). 1 <= t /\ t <= c.n ==> span_at rv' t == span_at rv t))
          (ensures vm_post c.cs c.n (s_of c) c.p c.lim c.cap (I32.v r) (spans_of rv' c.n)) =
  spans_ext rv rv' 1 c.n

let post_nomatch (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
                 (j: nat) (st: state) (rv': Seq.seq I32.t)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fail_step c.cs (s_of c) st /\
                    pop (St?.stk st) (St?.m st) == None)
          (ensures vm_post c.cs c.n (s_of c) c.p c.lim c.cap (-1) (spans_of rv' c.n)) =
  fail_count c pc pos sp rt rv sk j st;
  run_snoc j c.cs (s_of c) (init c.p) st None

let post_retry (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
               (j: nat) (st: state) (rv': Seq.seq I32.t)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fail_step c.cs (s_of c) st /\
                    I32.v rt + 1 >= c.lim)
          (ensures vm_post c.cs c.n (s_of c) c.p c.lim c.cap (-17) (spans_of rv' c.n)) =
  fail_count c pc pos sp rt rv sk j st

(* PUSH, MEM_START_PUSH, EMPTY_START on a full stack *)
let post_stack (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
               (j: nat) (st: state) (o: vm_op) (rv': Seq.seq I32.t)
  : Lemma (requires main_inv c pc pos sp rt rv sk j st /\ fetched c pc o /\
                    (o.opcode == 1l \/ o.opcode == 5l \/ o.opcode == 7l) /\
                    I32.v sp >= c.cap)
          (ensures vm_post c.cs c.n (s_of c) c.p c.lim c.cap (-15) (spans_of rv' c.n)) =
  fetch c pc o;
  abs_stack_length sk (I32.v sp);
  let St pc0 pos0 m stk = st in
  let st' : state =
    if o.opcode = 1l then St (pc0 + 1) pos0 m (EAlt (I32.v o.a) pos0 :: stk)
    else if o.opcode = 5l then
      St (pc0 + 1) pos0 (mset (I32.v o.a) (Some pos0, None) m) (EMemStart (I32.v o.a) (mget (I32.v o.a) m) :: stk)
    else St (pc0 + 1) pos0 m (EEmptyStart (I32.v o.a) pos0 :: stk) in
  assert (step c.cs (s_of c) st == Next st');
  exec_snoc j c.cs (s_of c) (init c.p) st st';
  maxdepth_ge (j + 1) c.cs (s_of c) (init c.p) st'

(* ------------------------------------------------------------------
   END's normalisation of group i + 1 (vm_full.c: a negative start unsets
   the end, then a negative end unsets the start) *)

let norm1 (rv: Seq.seq I32.t) (i: nat) : Seq.seq I32.t =
  if I32.v (rget rv (2 * i)) < 0 && 2 * i + 1 < Seq.length rv
  then Seq.upd rv (2 * i + 1) (-1l) else rv

let norm_rv (rv: Seq.seq I32.t) (i: nat) : Seq.seq I32.t =
  let rv1 = norm1 rv i in
  if I32.v (rget rv (2 * i + 1)) < 0 && 2 * i < Seq.length rv1
  then Seq.upd rv1 (2 * i) (-1l) else rv1

let norm_step (rv: Seq.seq I32.t) (n: nat) (i: nat)
  : Lemma (requires Seq.length rv == 2 * n /\ i < n /\ regs_ok rv)
          (ensures (let rv' = norm_rv rv i in
                    Seq.length rv' == 2 * n /\ regs_ok rv' /\ normal_at rv' (i + 1) /\
                    (forall (t: nat). {:pattern (span_at rv' t)} span_at rv' t == span_at rv t) /\
                    (forall (t: nat). {:pattern (normal_at rv' t)}
                       t <> i + 1 ==> (normal_at rv' t <==> normal_at rv t)))) =
  let rv' = norm_rv rv i in
  let same (u: int) : Lemma (u <> 2 * i /\ u <> 2 * i + 1 ==> rget rv' u == rget rv u) = () in
  introduce forall (t: nat). span_at rv' t == span_at rv t
  with (same (2 * t - 2); same (2 * t - 1));
  introduce forall (t: nat). t <> i + 1 ==> (normal_at rv' t <==> normal_at rv t)
  with (same (2 * t - 2); same (2 * t - 1))

(* after the dispatch of one operation: either the step was taken, or it
   fails and the state is unchanged *)
let after_step (c: ctx) (pc pos sp rt: I32.t) (rv: Seq.seq I32.t) (sk: Seq.seq vm_entry)
               (j: nat) (st: state) (vf: I32.t) : prop =
  main_inv c pc pos sp rt rv sk j st /\ (vf <> 0l ==> fail_step c.cs (s_of c) st)
