/* Experiment #10, P4: the fixed VM's interface, full design
   (vm/DESIGN.md sections 1, 2 and 6).  Replaces vm/vm.h for the full
   design; vm/vm.h stays the frozen pilot slice's header. */
#ifndef VM_FULL_H
#define VM_FULL_H

/* one bytecode operation, indexed like reg->ops (vm/DESIGN.md 2) */
struct vm_op { int opcode; int a; int b; };

/* one backtrack-stack entry above the OP_FINISH sentinel
   (vm/DESIGN.md 6.1), after experiment #9's Vm.entry:
     tag 0  ALT         a = pc,    b = pos                    (EAlt pc pos)
     tag 1  MEM_START   a = group, b = saved start, c = saved end
                                    (EMemStart k prev; -1 is None)
     tag 2  EMPTY_START a = id,    b = pos                    (EEmptyStart id pos)
   Tags 0 and 2 write c = 0, so every push writes the whole entry. */
struct vm_entry { int tag; int a; int b; int c; };

#define VM_E_ALT          0
#define VM_E_MEM_START    1
#define VM_E_EMPTY_START  2

#define VM_OP_STR             0
#define VM_OP_PUSH            1
#define VM_OP_JUMP            2
#define VM_OP_FAIL            3
#define VM_OP_MEM_START       4
#define VM_OP_MEM_START_PUSH  5
#define VM_OP_MEM_END         6
#define VM_OP_EMPTY_START     7
#define VM_OP_EMPTY_END       8
#define VM_OP_END             9

#define VM_MISMATCH        (-1)    /* ONIG_MISMATCH */
#define VM_STACK_LIMIT     (-15)   /* ONIGERR_MATCH_STACK_LIMIT_OVER */
#define VM_RETRY_LIMIT     (-17)   /* ONIGERR_RETRY_LIMIT_IN_MATCH_OVER */

int vm_match(struct vm_op *code, int ncode, unsigned char *strs, int nstrs,
             unsigned char *subject, int len, int start,
             int *regs, int nregs,
             struct vm_entry *stack, int stack_cap, int retry_limit);

#endif
