/* Experiment #10, P0: the fixed VM, pilot slice (plans/10-generated-code.md,
   P0 and P2; vm/DESIGN.md).  One match_at call at start position `start`
   (upstream/src/regexec.c:3068) on the slice's opcodes STR, PUSH, JUMP,
   FAIL and END, with switch dispatch and a caller-provided backtrack
   stack.  Written in the intersection of the subsets VST and RefinedC
   accept: one call or memory access per expression, no && or ||, no
   goto, declarations at the top.  Frozen before P2 (sha256 in
   effort.tsv); the pilots prove this file. */
#include "vm.h"

int vm_match(struct vm_op *code, int ncode, unsigned char *strs, int nstrs,
             unsigned char *subject, int len, int start,
             int *regs, int nregs,
             struct vm_entry *stack, int stack_cap, int retry_limit)
{
  int pc;
  int pos;
  int sp;
  int retries;
  int failed;
  int op;
  int a;
  int b;
  int i;
  int c1;
  int c2;
  pc = 0;
  pos = start;
  sp = 0;
  retries = 0;
  while (1) {
    failed = 0;
    if (pc < ncode) {
      op = code[pc].opcode;
      switch (op) {
      case 0:                       /* STR: bytes [a, a+b) of the pool */
        a = code[pc].a;
        b = code[pc].b;
        if (b > len - pos) {
          failed = 1;
        } else {
          i = 0;
          while (i < b) {
            c1 = subject[pos + i];
            c2 = strs[a + i];
            if (c1 != c2) {
              failed = 1;
              break;
            }
            i = i + 1;
          }
          if (failed == 0) {
            pos = pos + b;
            pc = pc + 1;
          }
        }
        break;
      case 1:                       /* PUSH a: alternative (a, pos) */
        if (sp >= stack_cap) {
          return -15;
        }
        a = code[pc].a;
        stack[sp].pc = a;
        stack[sp].pos = pos;
        sp = sp + 1;
        pc = pc + 1;
        break;
      case 2:                       /* JUMP a */
        pc = code[pc].a;
        break;
      case 9:                       /* END: the match length */
        return pos - start;
      default:                      /* FAIL (3); no other opcode in the slice */
        failed = 1;
        break;
      }
    } else {
      failed = 1;                   /* outside the code: as OP_FAIL */
    }
    if (failed != 0) {
      /* STACK_POP, then CHECK_RETRY_LIMIT_IN_MATCH (regexec.c:4674-4677) */
      retries = retries + 1;
      if (retries >= retry_limit) {
        return -17;
      }
      if (sp == 0) {
        return -1;                  /* popped the OP_FINISH sentinel */
      }
      sp = sp - 1;
      pc = stack[sp].pc;
      pos = stack[sp].pos;
    }
  }
}
