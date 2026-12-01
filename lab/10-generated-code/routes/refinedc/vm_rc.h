/* Experiment #10, P0: the fixed VM's interface (vm/DESIGN.md). */
#ifndef VM_H
#define VM_H
#include <refinedc.h>
//@rc::require S
//@rc::import Syntax from S
//@rc::import Vm from S
//@rc::import Spec from S
//@rc::import VmFacts from S
//@rc::import RcFacts from S

/* one bytecode operation, indexed like reg->ops (vm/DESIGN.md 2) */
struct [[rc::refined_by("c : Z", "a : Z", "b : Z")]] vm_op {
  [[rc::field("c @ int<i32>")]] int opcode;
  [[rc::field("a @ int<i32>")]] int a;
  [[rc::field("b @ int<i32>")]] int b; };

/* one backtrack-stack entry above the OP_FINISH sentinel: an
   alternative (pilot slice: the only kind) */
struct [[rc::refined_by("epc : Z", "epos : Z")]] vm_entry {
  [[rc::field("epc @ int<i32>")]] int pc;
  [[rc::field("epos @ int<i32>")]] int pos; };

#define VM_OP_STR   0
#define VM_OP_PUSH  1
#define VM_OP_JUMP  2
#define VM_OP_FAIL  3
#define VM_OP_END   9

#define VM_MISMATCH        (-1)    /* ONIG_MISMATCH */
#define VM_STACK_LIMIT     (-15)   /* ONIGERR_MATCH_STACK_LIMIT_OVER */
#define VM_RETRY_LIMIT     (-17)   /* ONIGERR_RETRY_LIMIT_IN_MATCH_OVER */

int vm_match(struct vm_op *code, int ncode, unsigned char *strs, int nstrs,
             unsigned char *subject, int len, int start,
             int *regs, int nregs,
             struct vm_entry *stack, int stack_cap, int retry_limit);

#endif
