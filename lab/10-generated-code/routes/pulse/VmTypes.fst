module VmTypes
(* Experiment #10, P4, stack C: the C data of the fixed VM's full design
   (vm/vm_full.h, vm/DESIGN.md sections 2 and 6.1), as F* records over
   32-bit machine integers.  KaRaMeL and the direct C back end extract
   them to structs with the same fields, in the same order. *)
module I32 = FStar.Int32

(* struct vm_op: one bytecode operation *)
type vm_op = { opcode: I32.t; a: I32.t; b: I32.t }

(* struct vm_entry: one backtrack-stack entry above the sentinel;
   tag 0 ALT (a = pc, b = pos), 1 MEM_START (a = group, b, c = the saved
   start and end), 2 EMPTY_START (a = id, b = pos) *)
type vm_entry = { tag: I32.t; a: I32.t; b: I32.t; c: I32.t }
