(* Experiment #10, P0 (plans/10-generated-code.md, "P0. Fixed VM design"):
   the correctness statement of the C VM, vm/DESIGN.md section 3, over
   experiment #9's VM (lab/09-representative-proof/rocq/Vm.v, imported
   unchanged as library S).  Shared by the stack A routes (VST, RefinedC,
   Bedrock2); vm/fstar/Spec.fst is its F* transcription for Pulse.

   C side: an operation is a triple (opcode, a, b) of C ints, string
   operands live in a byte pool, the subject is a byte array; [decode]
   maps them to experiment #9's [list instr] and [list nat].  [retries]
   counts the failures of #9's run (each one is a STACK_POP followed by
   CHECK_RETRY_LIMIT_IN_MATCH upstream, regexec.c:4674-4677, including
   the pop that reaches the OP_FINISH sentinel); [maxdepth] is the
   largest number of entries above that sentinel in a state of the run. *)

From Stdlib Require Import List Arith ZArith Lia Bool.
Import ListNotations.
From S Require Import Syntax Vm.

Open Scope Z_scope.

(* Largest C int: targets, lengths and positions stay at or below it. *)
Definition max_int : Z := 2147483647.

(* Opcodes of the C bytecode (classify/classify.py, header). *)
Definition op_str := 0.  Definition op_push := 1.  Definition op_jump := 2.
Definition op_fail := 3. Definition op_memstart := 4.
Definition op_memstartpush := 5. Definition op_memend := 6.
Definition op_emptystart := 7. Definition op_emptyend := 8.
Definition op_end := 9.

Definition operation := (Z * Z * Z)%type.

Definition bytes_ok (l : list Z) : Prop := Forall (fun x => 0 <= x <= 255) l.

(* The bytes [a, a+b) of the pool. *)
Definition slice (pool : list Z) (a b : Z) : list Z :=
  firstn (Z.to_nat b) (skipn (Z.to_nat a) pool).

Definition nat_of (l : list Z) : list nat := map Z.to_nat l.

Definition in_range (x : Z) : bool := (0 <=? x) && (x <=? max_int).

Definition decode_op (pool : list Z) (o : operation) : option instr :=
  let '(c, a, b) := o in
  if c =? op_str then
    if in_range a && in_range b && (a + b <=? Zlength pool)
    then Some (IStr (nat_of (slice pool a b))) else None
  else if c =? op_push then (if in_range a then Some (IPush (Z.to_nat a)) else None)
  else if c =? op_jump then (if in_range a then Some (IJump (Z.to_nat a)) else None)
  else if c =? op_fail then Some IFail
  else if c =? op_memstart then (if in_range a then Some (IMemStart (Z.to_nat a)) else None)
  else if c =? op_memstartpush then (if in_range a then Some (IMemStartPush (Z.to_nat a)) else None)
  else if c =? op_memend then (if in_range a then Some (IMemEnd (Z.to_nat a)) else None)
  else if c =? op_emptystart then (if in_range a then Some (IEmptyStart (Z.to_nat a)) else None)
  else if c =? op_emptyend then (if in_range a then Some (IEmptyEnd (Z.to_nat a)) else None)
  else if c =? op_end then Some IEnd
  else None.

Fixpoint decode (pool : list Z) (code : list operation) : option (list instr) :=
  match code with
  | [] => Some []
  | o :: t =>
    match decode_op pool o, decode pool t with
    | Some i, Some rest => Some (i :: rest)
    | _, _ => None
    end
  end.

(* The pilot slice (P2): only these instructions. *)
Definition slice_instr (i : instr) : Prop :=
  match i with IStr _ | IPush _ | IJump _ | IFail | IEnd => True | _ => False end.

(* ---- failures and stack depth along #9's run ---- *)

Local Open Scope nat_scope.

(* Does this step go through Vm.fail? *)
Definition fail_step (code : list instr) (s : list nat) (st : state) : bool :=
  match st with
  | St pc pos m stk =>
    match nth_error code pc with
    | None => true
    | Some (IStr l) => negb (is_prefix l (skipn pos s))
    | Some IFail => true
    | Some _ => false
    end
  end.

(* Entries above the EFinish sentinel. *)
Definition depth (st : state) : nat :=
  match st with St _ _ _ stk => length stk - 1 end.

Fixpoint retries (fuel : nat) (code : list instr) (s : list nat) (st : state) : nat :=
  match fuel with
  | O => 0
  | S f =>
    (if fail_step code s st then 1 else 0) +
    match step code s st with
    | Next st' => retries f code s st'
    | Halt _ => 0
    end
  end.

Fixpoint maxdepth (fuel : nat) (code : list instr) (s : list nat) (st : state) : nat :=
  match fuel with
  | O => depth st
  | S f =>
    match step code s st with
    | Next st' => Nat.max (depth st) (maxdepth f code s st')
    | Halt _ => depth st
    end
  end.

Definition init (p : nat) : state := St 0 p [] [EFinish].

(* ---- the statement (vm/DESIGN.md section 3) ----
   [r] is vm_match's return value, [regs] the region it reports for
   groups 1..n (the C regs array read back as spans), [L] the retry
   limit (at least 1), [K] the stack capacity in entries. *)
Definition vm_post (cs : list instr) (n : nat) (s : list nat) (p : nat)
                   (L K : nat) (r : Z) (regs : list span) : Prop :=
  ((0 <= r)%Z -> exists f, vm f cs n s p = Match (p + Z.to_nat r) regs) /\
  (r = (-1)%Z -> exists f, vm f cs n s p = NoMatch) /\
  (r = (-17)%Z -> exists f, L <= retries f cs s (init p)) /\
  (r = (-15)%Z -> exists f, K < maxdepth f cs s (init p)) /\
  (r = (-1)%Z \/ r = (-15)%Z \/ r = (-17)%Z \/ (0 <= r)%Z).

(* The pilot's statement (P2): code made of slice instructions only;
   the region is then all unset. *)
Definition vm_post_slice (cs : list instr) (n : nat) (s : list nat) (p : nat)
                         (L K : nat) (r : Z) : Prop :=
  vm_post cs n s p L K r (region n []).
