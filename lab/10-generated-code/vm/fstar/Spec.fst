module Spec
(* Experiment #10, P0: the correctness statement of the C VM
   (vm/DESIGN.md section 3), transcribed from vm/rocq/Spec.v for the
   stack C route (Pulse).  Built over experiment #9's F* VM
   (lab/09-representative-proof/fstar/Vm.fst, unchanged).  C ints are
   F* ints; [to_nat] is Rocq's Z.to_nat. *)
open Syntax
open Vm

let max_int : int = 2147483647

let op_str = 0
let op_push = 1
let op_jump = 2
let op_fail = 3
let op_memstart = 4
let op_memstartpush = 5
let op_memend = 6
let op_emptystart = 7
let op_emptyend = 8
let op_end = 9

type operation = int & int & int

let to_nat (x:int) : nat = if x < 0 then 0 else x

let rec bytes_ok (l:list int) : bool =
  match l with [] -> true | x :: t -> 0 <= x && x <= 255 && bytes_ok t

let rec firstn (#a:Type) (n:nat) (l:list a) : Tot (list a) (decreases n) =
  if n = 0 then [] else match l with [] -> [] | x :: t -> x :: firstn (n - 1) t

(* the bytes [a, a+b) of the pool *)
let slice (pool:list int) (a b:int) : list int = firstn (to_nat b) (skipn (to_nat a) pool)

let rec nat_of (l:list int) : list nat =
  match l with [] -> [] | x :: t -> to_nat x :: nat_of t

let in_range (x:int) : bool = 0 <= x && x <= max_int

let decode_op (pool:list int) (o:operation) : option instr =
  let (c, a, b) = o in
  if c = op_str then
    (if in_range a && in_range b && a + b <= length pool
     then Some (IStr (nat_of (slice pool a b))) else None)
  else if c = op_push then (if in_range a then Some (IPush (to_nat a)) else None)
  else if c = op_jump then (if in_range a then Some (IJump (to_nat a)) else None)
  else if c = op_fail then Some IFail
  else if c = op_memstart then (if in_range a then Some (IMemStart (to_nat a)) else None)
  else if c = op_memstartpush then (if in_range a then Some (IMemStartPush (to_nat a)) else None)
  else if c = op_memend then (if in_range a then Some (IMemEnd (to_nat a)) else None)
  else if c = op_emptystart then (if in_range a then Some (IEmptyStart (to_nat a)) else None)
  else if c = op_emptyend then (if in_range a then Some (IEmptyEnd (to_nat a)) else None)
  else if c = op_end then Some IEnd
  else None

let rec decode (pool:list int) (code:list operation) : option (list instr) =
  match code with
  | [] -> Some []
  | o :: t ->
    (match decode_op pool o, decode pool t with
     | Some i, Some rest -> Some (i :: rest)
     | _, _ -> None)

(* the pilot slice (P2) *)
let slice_instr (i:instr) : bool =
  match i with IStr _ | IPush _ | IJump _ | IFail | IEnd -> true | _ -> false

(* does this step go through Vm.fail? *)
let fail_step (code:list instr) (s:list nat) (st:state) : bool =
  match st with
  | St pc pos m stk ->
    (match nth code pc with
     | None -> true
     | Some (IStr l) -> not (is_prefix l (skipn pos s))
     | Some IFail -> true
     | Some _ -> false)

(* entries above the EFinish sentinel *)
let depth (st:state) : nat =
  match st with St _ _ _ stk -> if length stk >= 1 then length stk - 1 else 0

let rec retries (fuel:nat) (code:list instr) (s:list nat) (st:state)
  : Tot nat (decreases fuel) =
  if fuel = 0 then 0
  else (if fail_step code s st then 1 else 0) +
       (match step code s st with
        | Next st' -> retries (fuel - 1) code s st'
        | Halt _ -> 0)

let rec maxdepth (fuel:nat) (code:list instr) (s:list nat) (st:state)
  : Tot nat (decreases fuel) =
  if fuel = 0 then depth st
  else match step code s st with
    | Next st' -> max (depth st) (maxdepth (fuel - 1) code s st')
    | Halt _ -> depth st

let init (p:nat) : state = St 0 p [] [EFinish]

(* r: vm_match's return value; regs: the region it reports for groups
   1..n; l: the retry limit (at least 1); k: the stack capacity *)
let vm_post (cs:list instr) (n:nat) (s:list nat) (p:nat) (l k:nat)
            (r:int) (regs:list span) : prop =
  (r >= 0 ==> (exists (f:nat). vm f cs n s p == Match (p + to_nat r) regs)) /\
  (r = -1 ==> (exists (f:nat). vm f cs n s p == NoMatch)) /\
  (r = -17 ==> (exists (f:nat). l <= retries f cs s (init p))) /\
  (r = -15 ==> (exists (f:nat). k < maxdepth f cs s (init p))) /\
  (r = -1 \/ r = -15 \/ r = -17 \/ r >= 0)

(* the pilot's statement: slice instructions only; the region is all unset *)
let vm_post_slice (cs:list instr) (n:nat) (s:list nat) (p:nat) (l k:nat) (r:int) : prop =
  vm_post cs n s p l k r (region n [])
