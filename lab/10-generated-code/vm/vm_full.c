/* Experiment #10, P4: the fixed VM, full design (plans/10-generated-code.md,
   P4; vm/DESIGN.md sections 1-3 and 6).  One match_at call at start
   position `start` (upstream/src/regexec.c:3068) on experiment #9's ten
   operations, with switch dispatch, a caller-provided backtrack stack of
   tagged entries, and the captures kept in `regs`.  Each case follows
   experiment #9's Vm.step (lab/09-representative-proof/rocq/Vm.v).
   Written in the intersection of the subsets VST and RefinedC accept, as
   the pilot slice vm/vm.c: one call or memory access per expression, no
   && or ||, no goto, declarations at the top.  Frozen before the P4
   proofs (sha256 in effort.tsv). */
#include "vm_full.h"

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
  int popping;
  int op;
  int a;
  int b;
  int i;
  int c1;
  int c2;
  int tag;
  int p0;
  int found;
  int s0;
  int e0;
  /* no capture set: (None, None) for every group (#9's empty mcaps) */
  i = 0;
  while (i < nregs) {
    regs[2 * i] = -1;
    regs[2 * i + 1] = -1;
    i = i + 1;
  }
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
        stack[sp].tag = 0;
        stack[sp].a = a;
        stack[sp].b = pos;
        stack[sp].c = 0;
        sp = sp + 1;
        pc = pc + 1;
        break;
      case 2:                       /* JUMP a */
        pc = code[pc].a;
        break;
      case 4:                       /* MEM_START a: start := pos, end kept */
        a = code[pc].a;
        regs[2 * a - 2] = pos;
        pc = pc + 1;
        break;
      case 5:                       /* MEM_START_PUSH a: save (start, end), */
        if (sp >= stack_cap) {      /* then start := pos, end := None */
          return -15;
        }
        a = code[pc].a;
        s0 = regs[2 * a - 2];
        e0 = regs[2 * a - 1];
        stack[sp].tag = 1;
        stack[sp].a = a;
        stack[sp].b = s0;
        stack[sp].c = e0;
        sp = sp + 1;
        regs[2 * a - 2] = pos;
        regs[2 * a - 1] = -1;
        pc = pc + 1;
        break;
      case 6:                       /* MEM_END a: end := pos, start kept */
        a = code[pc].a;
        regs[2 * a - 1] = pos;
        pc = pc + 1;
        break;
      case 7:                       /* EMPTY_START a: iteration start (a, pos) */
        if (sp >= stack_cap) {
          return -15;
        }
        a = code[pc].a;
        stack[sp].tag = 2;
        stack[sp].a = a;
        stack[sp].b = pos;
        stack[sp].c = 0;
        sp = sp + 1;
        pc = pc + 1;
        break;
      case 8:                       /* EMPTY_END a: the innermost EMPTY_START */
        a = code[pc].a;             /* with id a; at the same position, the */
        found = 0;                  /* iteration was empty: skip the next */
        p0 = 0;                     /* operation (the loop's JUMP) */
        i = sp;
        while (i > 0) {
          i = i - 1;
          tag = stack[i].tag;
          if (tag == 2) {
            b = stack[i].a;
            if (b == a) {
              p0 = stack[i].b;
              found = 1;
              break;
            }
          }
        }
        if (found != 0) {
          if (p0 == pos) {
            pc = pc + 2;
          } else {
            pc = pc + 1;
          }
        } else {
          pc = pc + 1;
        }
        break;
      case 9:                       /* END: report groups whose start and */
        i = 0;                      /* end are both set; the match length */
        while (i < nregs) {
          s0 = regs[2 * i];
          e0 = regs[2 * i + 1];
          if (s0 < 0) {
            regs[2 * i + 1] = -1;
          }
          if (e0 < 0) {
            regs[2 * i] = -1;
          }
          i = i + 1;
        }
        return pos - start;
      default:                      /* FAIL (3) */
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
      /* pop to the first alternative, restoring saved captures and
         dropping iteration starts (#9's Vm.pop) */
      popping = 1;
      while (popping != 0) {
        if (sp == 0) {
          return -1;                /* popped the OP_FINISH sentinel */
        }
        sp = sp - 1;
        tag = stack[sp].tag;
        if (tag == 0) {
          pc = stack[sp].a;
          pos = stack[sp].b;
          popping = 0;
        } else {
          if (tag == 1) {
            a = stack[sp].a;
            s0 = stack[sp].b;
            e0 = stack[sp].c;
            regs[2 * a - 2] = s0;
            regs[2 * a - 1] = e0;
          }
        }
      }
    }
  }
}
